//
//  AppDelegate.swift
//  VBoard
//
//  Lightweight application coordinator for VBoard (Telex + Unicode, arm64 macOS)
//

import Cocoa
import ApplicationServices
import VBoardCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var preferences = PreferencesStore.shared.load()
    private let keyboardHandler = KeyboardEventHandler()
    private let eventTapManager = EventTapManager()
    private lazy var statusBarManager = StatusBarManager(preferences: preferences)

    private var hotkeyWindowController: HotkeyRecorderWindowController?
    private var excludedAppsWindowController: ExcludedAppsWindowController?
    private var permissionTimer: Timer?
    private var mouseClickMonitor: Any?
    private var workspaceObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Single-instance guard
        if let bundleId = Bundle.main.bundleIdentifier {
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId)
                .filter { $0 != NSRunningApplication.current }
            if !others.isEmpty {
                AppLog.general.info("Another VBoard instance is already running, exiting.")
                NSApp.terminate(nil)
                return
            }
        }

        // Prevent a hung third-party app from stalling AX calls and triggering tap timeout
        AXHelper.setGlobalMessagingTimeout(0.25)

        wireComponents()
        applyPreferences(preferences, persist: false)
        statusBarManager.setup()
        setupWorkspaceObservers()
        startEventTapOrPromptPermission()
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        if let m = mouseClickMonitor {
            NSEvent.removeMonitor(m)
            mouseClickMonitor = nil
        }
        if let obs = workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
            workspaceObserver = nil
        }
        eventTapManager.stop()
    }

    // MARK: - Wiring

    private func wireComponents() {
        eventTapManager.delegate = keyboardHandler
        eventTapManager.onToggleVietnamese = { [weak self] in
            self?.toggleVietnamese()
        }
        eventTapManager.onPermissionLost = { [weak self] in
            self?.updatePermissionState()
            self?.startPermissionPolling()
        }

        statusBarManager.onToggleVietnamese = { [weak self] in
            self?.toggleVietnamese()
        }
        statusBarManager.onPreferencesChanged = { [weak self] updated in
            self?.applyPreferences(updated, persist: true)
        }
        statusBarManager.onOpenHotkeyRecorder = { [weak self] in
            self?.openHotkeyRecorder()
        }
        statusBarManager.onOpenExcludedApps = { [weak self] in
            self?.openExcludedApps()
        }
        statusBarManager.onRequestAccessibility = { [weak self] in
            self?.requestAccessibilityPermission(openSettings: true)
        }
        statusBarManager.onToggleExcludeFrontmostApp = { [weak self] in
            self?.toggleExcludeFrontmostApp()
        }
        statusBarManager.onQuit = {
            NSApp.terminate(nil)
        }

        OverlayAppDetector.shared.onOverlayVisibilityChanged = { [weak self] isVisible, _ in
            self?.keyboardHandler.reset(cursorMoved: true)
            if isVisible {
                AppBehaviorDetector.shared.armMethodReprobe()
            } else {
                AppBehaviorDetector.shared.clearConfirmedInjectionMethod()
            }
        }
    }

    private func setupWorkspaceObservers() {
        updateFrontmostAppInfo(NSWorkspace.shared.frontmostApplication)

        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.updateFrontmostAppInfo(app)
            self?.keyboardHandler.reset(cursorMoved: true)
        }

        mouseClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            self?.keyboardHandler.resetOnMouseClick()
            OverlayAppDetector.shared.armProbe()
        }
    }

    private func updateFrontmostAppInfo(_ app: NSRunningApplication?) {
        let bundleId = app?.bundleIdentifier
        keyboardHandler.noteFrontmostApp(bundleId: bundleId)
        if let bundleId,
           bundleId.lowercased() != Bundle.main.bundleIdentifier?.lowercased() {
            let name = app?.localizedName ?? bundleId
            statusBarManager.currentFrontmostApp = (bundleId, name, app?.bundleURL?.path)
        }
    }

    // MARK: - Preferences & Actions

    private func applyPreferences(_ updated: Preferences, persist: Bool) {
        preferences = updated
        if persist {
            PreferencesStore.shared.save(updated)
        }
        keyboardHandler.applyPreferences(updated)
        eventTapManager.toggleHotkey = updated.toggleHotkey
        eventTapManager.undoTypingEnabled = updated.undoTypingEnabled
        statusBarManager.update(
            preferences: updated,
            hasAccessibilityPermission: EventTapManager.hasAccessibilityPermission()
        )
    }

    private func toggleVietnamese() {
        var updated = preferences
        updated.vietnameseEnabled.toggle()
        applyPreferences(updated, persist: true)
    }

    private func toggleExcludeFrontmostApp() {
        guard let app = statusBarManager.currentFrontmostApp else { return }
        var updated = preferences
        if let idx = updated.excludedApps.firstIndex(where: {
            $0.bundleIdentifier.caseInsensitiveCompare(app.bundleId) == .orderedSame
        }) {
            updated.excludedApps.remove(at: idx)
        } else {
            updated.excludedApps.append(
                ExcludedApp(bundleIdentifier: app.bundleId, appName: app.name, appPath: app.path)
            )
            updated.excludedApps.sort {
                $0.appName.localizedCaseInsensitiveCompare($1.appName) == .orderedAscending
            }
        }
        applyPreferences(updated, persist: true)
    }

    private func openHotkeyRecorder() {
        if hotkeyWindowController == nil {
            hotkeyWindowController = HotkeyRecorderWindowController(hotkey: preferences.toggleHotkey) { [weak self] newHotkey in
                guard let self else { return }
                var updated = self.preferences
                updated.toggleHotkey = newHotkey
                self.applyPreferences(updated, persist: true)
            }
        }
        hotkeyWindowController?.present(with: preferences.toggleHotkey)
    }

    private func openExcludedApps() {
        if excludedAppsWindowController == nil {
            excludedAppsWindowController = ExcludedAppsWindowController(preferences: preferences) { [weak self] updated in
                self?.applyPreferences(updated, persist: true)
            }
        }
        excludedAppsWindowController?.present(with: preferences)
    }

    // MARK: - Accessibility Permission & Tap Lifecycle

    private func startEventTapOrPromptPermission() {
        if EventTapManager.hasAccessibilityPermission() {
            startEventTap()
        } else {
            requestAccessibilityPermission(openSettings: false)
            startPermissionPolling()
        }
        updatePermissionState()
    }

    private func startEventTap() {
        guard !eventTapManager.isRunning else { return }
        do {
            try eventTapManager.start()
            permissionTimer?.invalidate()
            permissionTimer = nil
        } catch {
            AppLog.tap.error("Failed to start CGEventTap: \(String(describing: error), privacy: .public)")
            startPermissionPolling()
        }
        updatePermissionState()
    }

    private func updatePermissionState() {
        statusBarManager.update(
            preferences: preferences,
            hasAccessibilityPermission: EventTapManager.hasAccessibilityPermission()
        )
    }

    private func requestAccessibilityPermission(openSettings: Bool) {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if openSettings,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    private func startPermissionPolling() {
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            if EventTapManager.hasAccessibilityPermission() {
                self.startEventTap()
            } else {
                self.updatePermissionState()
            }
        }
    }
}
