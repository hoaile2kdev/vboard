//
//  EventTapManager.swift
//  VBoard
//
//  Global CGEventTap manager (arm64 macOS, single-process CGEvent mode)
//

import Cocoa
import Carbon
import VBoardCore

protocol EventTapDelegate: AnyObject {
    func waitForPendingInjection()
    func shouldProcessEvent(_ event: CGEvent, type: CGEventType) -> Bool
    func processKeyEvent(_ event: CGEvent, type: CGEventType, proxy: CGEventTapProxy) -> CGEvent?
    func handleUndoTyping(proxy: CGEventTapProxy) -> Bool
    func sessionDidBecomeActive()
}

/// Resolves modifier-only toggle hotkeys (e.g., Ctrl+Shift, Fn, Cmd+Option) on release
/// only if no regular key or mouse click interrupted while modifiers were held.
private struct ModifierOnlyHotkeyResolver {
    private var armed = false
    private var cancelled = false

    mutating func cancel() {
        if armed {
            armed = false
            cancelled = true
        }
    }

    mutating func update(modifiers: ModifierFlags, target: Hotkey?) -> Bool {
        guard let target, target.isModifierOnly, !target.modifiers.isEmpty else {
            armed = false
            cancelled = false
            return false
        }

        if modifiers == target.modifiers {
            if !cancelled {
                armed = true
            }
            return false
        }

        if modifiers.isEmpty {
            let shouldFire = armed && !cancelled
            armed = false
            cancelled = false
            return shouldFire
        }

        // Another modifier pressed beyond target -> cancel
        if !modifiers.isSubset(of: target.modifiers) {
            armed = false
            cancelled = true
        }
        return false
    }
}

final class EventTapManager {
    enum EventTapError: Error {
        case accessibilityPermissionDenied
        case creationFailed
        case alreadyRunning
    }

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isEnabled = false
    private var isHotkeyRecording = false
    private var isSessionOnConsole = true
    private var sessionObservers: [Any] = []
    private var hotkeyRecordingObserver: NSObjectProtocol?
    private var modifierOnlyCancelMonitor: Any?
    private var modifierOnlyResolver = ModifierOnlyHotkeyResolver()

    weak var delegate: EventTapDelegate?
    var toggleHotkey: Hotkey = .defaultToggle
    var undoTypingEnabled: Bool = true
    var onToggleVietnamese: (() -> Void)?
    var onPermissionLost: (() -> Void)?

    private static let focusMovingChordKeyCodes: Set<Int64> = [0x25, 0x11, 0x2D, 0x03, 0x28] // L, T, N, F, K

    init() {
        hotkeyRecordingObserver = NotificationCenter.default.addObserver(
            forName: .hotkeyRecordingStateChanged,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let recording = notification.userInfo?["isRecording"] as? Bool {
                self?.isHotkeyRecording = recording
                if recording {
                    self?.modifierOnlyResolver.cancel()
                }
            }
        }
        setupSessionMonitoring()
    }

    deinit {
        removeSessionMonitoring()
        if let obs = hotkeyRecordingObserver {
            NotificationCenter.default.removeObserver(obs)
        }
        stop()
    }

    var isRunning: Bool { isEnabled }

    static func hasAccessibilityPermission() -> Bool {
        AXIsProcessTrusted()
    }

    func start() throws {
        guard !isEnabled else { throw EventTapError.alreadyRunning }
        guard Self.hasAccessibilityPermission() else { throw EventTapError.accessibilityPermissionDenied }

        let eventMask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue)

        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let manager = Unmanaged<EventTapManager>.fromOpaque(refcon).takeUnretainedValue()
            return manager.eventCallback(proxy: proxy, type: type, event: event)
        }

        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        var tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: callback,
            userInfo: userInfo
        )
        if tap == nil {
            tap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: eventMask,
                callback: callback,
                userInfo: userInfo
            )
        }

        guard let tap else { throw EventTapError.creationFailed }
        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            throw EventTapError.creationFailed
        }

        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        modifierOnlyCancelMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .systemDefined]
        ) { [weak self] _ in
            self?.modifierOnlyResolver.cancel()
        }

        isEnabled = true
        AppLog.tap.info("CGEventTap started")
    }

    func stop() {
        guard isEnabled else { return }

        if let monitor = modifierOnlyCancelMonitor {
            NSEvent.removeMonitor(monitor)
            modifierOnlyCancelMonitor = nil
        }

        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
            eventTap = nil
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
            runLoopSource = nil
        }

        isEnabled = false
        AppLog.tap.info("CGEventTap stopped")
    }

    // MARK: - Tap Callback

    private func eventCallback(
        proxy: CGEventTapProxy,
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if Self.hasAccessibilityPermission(), let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            } else {
                if let tap = eventTap {
                    CGEvent.tapEnable(tap: tap, enable: false)
                }
                DispatchQueue.main.async { [weak self] in
                    self?.stop()
                    self?.onPermissionLost?()
                }
            }
            return Unmanaged.passUnretained(event)
        }

        if !isSessionOnConsole {
            return Unmanaged.passUnretained(event)
        }

        // Ignore events injected by VBoard itself
        if event.getIntegerValueField(.eventSourceUserData) == kVBoardEventMarker {
            return Unmanaged.passUnretained(event)
        }

        // Pass keyUp immediately with zero delay
        if type == .keyUp {
            return Unmanaged.passUnretained(event)
        }

        delegate?.waitForPendingInjection()

        // Pass key repeat immediately (except Backspace which must keep buffer in sync)
        if type == .keyDown && event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            if keyCode != VietnameseData.KEY_DELETE {
                return Unmanaged.passUnretained(event)
            }
        }

        // Suspend all processing while user is recording a new hotkey
        if isHotkeyRecording {
            return Unmanaged.passUnretained(event)
        }

        // Modifier-only toggle hotkey
        if type == .flagsChanged {
            let mods = ModifierFlags(cgFlags: event.flags)
            if modifierOnlyResolver.update(modifiers: mods, target: toggleHotkey) {
                DispatchQueue.main.async { [weak self] in
                    self?.onToggleVietnamese?()
                }
            }
        } else if type == .keyDown {
            modifierOnlyResolver.cancel()
        }

        // Regular key + modifier toggle hotkey
        if type == .keyDown, !toggleHotkey.isModifierOnly, !toggleHotkey.isUnset {
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            let mods = ModifierFlags(cgFlags: event.flags)
            if keyCode == toggleHotkey.keyCode && mods == toggleHotkey.modifiers {
                DispatchQueue.main.async { [weak self] in
                    self?.onToggleVietnamese?()
                }
                return nil
            }
        }

        // Esc undo typing
        if type == .keyDown && undoTypingEnabled {
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            let mods = ModifierFlags(cgFlags: event.flags).intersection([.control, .shift, .option, .command])
            if keyCode == VietnameseData.KEY_ESC && mods.isEmpty {
                if delegate?.handleUndoTyping(proxy: proxy) == true {
                    return nil
                }
            }
        }

        // Arm overlay & focus-reprobe monitors
        if type == .flagsChanged {
            let flags = event.flags
            if flags.contains(.maskCommand) || flags.contains(.maskControl) ||
               flags.contains(.maskAlternate) || flags.contains(.maskSecondaryFn) {
                OverlayAppDetector.shared.armProbe()
            }
        } else if type == .keyDown {
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            if keyCode == 0x35 || keyCode == 0x24 || keyCode == 0x4C {
                OverlayAppDetector.shared.armProbeDeferred()
            } else if event.flags.contains(.maskCommand) {
                OverlayAppDetector.shared.armProbe()
                if Self.focusMovingChordKeyCodes.contains(keyCode) {
                    AppBehaviorDetector.shared.armMethodReprobe()
                }
            }
        }

        guard let delegate, delegate.shouldProcessEvent(event, type: type) else {
            return Unmanaged.passUnretained(event)
        }

        if let result = delegate.processKeyEvent(event, type: type, proxy: proxy) {
            return Unmanaged.passUnretained(result)
        }
        return nil
    }

    // MARK: - Fast User Switching Session Monitoring

    private func setupSessionMonitoring() {
        let nc = NSWorkspace.shared.notificationCenter
        let resign = nc.addObserver(
            forName: NSWorkspace.sessionDidResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.isSessionOnConsole = false
        }
        let become = nc.addObserver(
            forName: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.isSessionOnConsole = true
            self?.delegate?.sessionDidBecomeActive()
        }
        sessionObservers = [resign, become]
    }

    private func removeSessionMonitoring() {
        let nc = NSWorkspace.shared.notificationCenter
        for obs in sessionObservers {
            nc.removeObserver(obs)
        }
        sessionObservers.removeAll()
    }
}
