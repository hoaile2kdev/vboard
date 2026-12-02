//
//  KeyboardEventHandler.swift
//  VBoard
//
//  Coordinates VNEngine (Telex + Unicode) and CharacterInjector
//

import Cocoa
import Carbon
import VBoardCore

final class KeyboardEventHandler: EventTapDelegate {
    let engine = VNEngine()
    private let injector = CharacterInjector()

    private(set) var isVietnameseEnabled: Bool = true
    private var inputMethod: InputMethod = .telex
    private var exclusionRulesEnabled: Bool = true
    private var excludedBundleIds: Set<String> = []
    private var cachedFrontmostBundleId: String?

    private static let alwaysPassthroughApps: Set<String> = [
        "com.apple.iphonesimulator"
    ]

    init() {
        cachedFrontmostBundleId = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    // MARK: - Configuration

    func applyPreferences(_ prefs: Preferences) {
        let methodChanged = inputMethod != prefs.inputMethod
        inputMethod = prefs.inputMethod
        isVietnameseEnabled = prefs.vietnameseEnabled
        engine.vLanguage = prefs.vietnameseEnabled ? 1 : 0
        engine.updateSettings(VNEngine.EngineSettings(
            inputMethod: prefs.inputMethod,
            modernStyle: prefs.modernStyle,
            restoreIfWrongSpelling: prefs.restoreIfWrongSpelling
        ))
        if methodChanged {
            engine.reset()
        }
        exclusionRulesEnabled = prefs.exclusionRulesEnabled
        excludedBundleIds = Set(prefs.excludedApps.map { $0.bundleIdentifier.lowercased() })
    }

    func setVietnameseEnabled(_ enabled: Bool) {
        isVietnameseEnabled = enabled
        engine.vLanguage = enabled ? 1 : 0
        engine.reset()
    }

    func noteFrontmostApp(bundleId: String?) {
        cachedFrontmostBundleId = bundleId
    }

    func reset(cursorMoved: Bool = true) {
        if cursorMoved {
            engine.resetWithCursorMoved()
        } else {
            engine.reset()
        }
        injector.markNewSession(cursorMoved: cursorMoved, preserveMidSentence: false)
        injector.clearMethodCache()
    }

    func resetOnMouseClick() {
        engine.resetWithCursorMoved()
        injector.markNewSession(cursorMoved: true, preserveMidSentence: false)
        injector.clearMethodCache()
    }

    func isAppExcluded(bundleIdentifier: String) -> Bool {
        let lower = bundleIdentifier.lowercased()
        if Self.alwaysPassthroughApps.contains(lower) {
            return true
        }
        guard exclusionRulesEnabled, !excludedBundleIds.isEmpty else {
            return false
        }
        return excludedBundleIds.contains(lower)
    }

    private func isCurrentAppExcluded() -> Bool {
        // Spotlight / Raycast / Alfred overlays are never excluded
        if OverlayAppDetector.shared.lastKnownOverlayVisible {
            return false
        }
        guard let bundleId = cachedFrontmostBundleId
                ?? NSWorkspace.shared.frontmostApplication?.bundleIdentifier else {
            return false
        }
        return isAppExcluded(bundleIdentifier: bundleId)
    }

    // MARK: - EventTapDelegate

    func waitForPendingInjection() {
        injector.waitForInjectionComplete()
    }

    func sessionDidBecomeActive() {
        reset(cursorMoved: true)
    }

    func shouldProcessEvent(_ event: CGEvent, type: CGEventType) -> Bool {
        guard type == .keyDown else { return false }
        guard isVietnameseEnabled else { return false }
        if IsSecureEventInputEnabled() { return false }
        if isCurrentAppExcluded() { return false }

        let confirmed = AppBehaviorDetector.shared.getConfirmedInjectionMethod()
        if confirmed.method == .passthrough { return false }
        return true
    }

    func handleUndoTyping(proxy: CGEventTapProxy) -> Bool {
        guard isVietnameseEnabled, !IsSecureEventInputEnabled(), !isCurrentAppExcluded() else {
            return false
        }
        guard engine.canUndoTyping() else { return false }
        let result = engine.undoTyping()
        guard result.shouldConsume else { return false }
        injector.inject(
            backspaceCount: result.backspaceCount,
            characters: result.newCharacters,
            proxy: proxy
        )
        injector.markNewSession(cursorMoved: false, preserveMidSentence: true)
        return true
    }

    func processKeyEvent(_ event: CGEvent, type: CGEventType, proxy: CGEventTapProxy) -> CGEvent? {
        guard type == .keyDown else { return event }

        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let flags = event.flags

        // Command or Control shortcut -> reset buffer and pass through
        if flags.contains(.maskCommand) || flags.contains(.maskControl) {
            engine.reset()
            return event
        }

        // Option key -> reset buffer and pass through
        if flags.contains(.maskAlternate) {
            engine.reset()
            return event
        }

        // Cursor movement keys -> hard reset (cursor moved)
        if VietnameseData.cursorMovementKeys.contains(keyCode) {
            engine.resetWithCursorMoved()
            injector.markNewSession(cursorMoved: true, preserveMidSentence: false)
            return event
        }

        // Escape / Forward Delete / Tab
        if keyCode == VietnameseData.KEY_ESC || keyCode == VietnameseData.KEY_FORWARD_DELETE || keyCode == VietnameseData.KEY_TAB {
            engine.reset()
            injector.markNewSession(cursorMoved: false, preserveMidSentence: false)
            return event
        }

        // Backspace -> keep engine buffer & history synced
        if keyCode == VietnameseData.KEY_DELETE {
            _ = engine.processKey(character: "\u{08}", keyCode: keyCode, isUppercase: false)
            return event
        }

        // Return / Enter
        if keyCode == VietnameseData.KEY_RETURN || keyCode == VietnameseData.KEY_ENTER {
            let result = engine.processWordBreak(character: "\n")
            if result.shouldConsume {
                injector.inject(backspaceCount: result.backspaceCount, characters: result.newCharacters, proxy: proxy)
                injector.markNewSession(cursorMoved: true, preserveMidSentence: false)
                return nil
            }
            injector.markNewSession(cursorMoved: true, preserveMidSentence: false)
            return event
        }

        // Determine Shift / CapsLock state for uppercase letters
        let hasShift = flags.contains(.maskShift)
        let hasCapsLock = flags.contains(.maskAlphaShift)

        guard let rawChar = KeyCodeToCharacter.qwertyCharacter(keyCode: keyCode, withShift: hasShift) else {
            engine.reset()
            return event
        }

        let isLetter = rawChar.isLetter
        let isUppercase = isLetter ? (hasShift != hasCapsLock) : hasShift
        let character: Character = isLetter
            ? (isUppercase ? Character(String(rawChar).uppercased()) : Character(String(rawChar).lowercased()))
            : rawChar

        // Space or word break punctuation
        if VNEngine.isWordBreak(character: character) {
            let result = engine.processWordBreak(character: character)
            if result.shouldConsume {
                injector.inject(
                    backspaceCount: result.backspaceCount,
                    characters: result.newCharacters,
                    proxy: proxy
                )
                return nil
            }
            return event
        }

        // Vietnamese input special keys (letters + [ ] for Telex, or letters + 0-9 for VNI)
        if VNEngine.isVietnameseSpecialKey(character: character, inputMethod: inputMethod) {
            let result = engine.processKey(
                character: character,
                keyCode: keyCode,
                isUppercase: isUppercase
            )
            if result.shouldConsume {
                injector.inject(
                    backspaceCount: result.backspaceCount,
                    characters: result.newCharacters,
                    proxy: proxy
                )
                return nil
            }
            return event
        }

        // Digits or other non-Vietnamese printable characters -> reset current word
        engine.reset()
        return event
    }
}
