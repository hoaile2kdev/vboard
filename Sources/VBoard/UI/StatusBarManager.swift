//
//  StatusBarManager.swift
//  VBoard
//
//  Pure AppKit Menu Bar icon & NSMenu controller
//

import Cocoa
import VBoardCore

final class StatusBarManager: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let menu = NSMenu()

    var preferences: Preferences
    var hasAccessibilityPermission: Bool = true
    var currentFrontmostApp: (bundleId: String, name: String, path: String?)?

    var onToggleVietnamese: (() -> Void)?
    var onPreferencesChanged: ((Preferences) -> Void)?
    var onOpenHotkeyRecorder: (() -> Void)?
    var onOpenExcludedApps: (() -> Void)?
    var onRequestAccessibility: (() -> Void)?
    var onToggleExcludeFrontmostApp: (() -> Void)?
    var onQuit: (() -> Void)?

    init(preferences: Preferences) {
        self.preferences = preferences
        super.init()
        menu.delegate = self
    }

    func setup() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item

        if let button = item.button {
            button.target = self
            button.action = #selector(statusBarButtonClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        updateIcon()
    }

    func update(preferences: Preferences, hasAccessibilityPermission: Bool) {
        self.preferences = preferences
        self.hasAccessibilityPermission = hasAccessibilityPermission
        updateIcon()
    }

    func updateIcon() {
        guard let button = statusItem?.button else { return }
        let isVN = preferences.vietnameseEnabled
        button.image = Self.makeBadgeIcon(letter: isVN ? "V" : "E", filled: isVN)
        button.imagePosition = .imageOnly
        button.toolTip = isVN
            ? "VBoard: Tiếng Việt (\(preferences.inputMethod.displayName) · Unicode) — \(preferences.toggleHotkey.displayString)"
            : "VBoard: Tiếng Anh — \(preferences.toggleHotkey.displayString)"
    }

    @objc private func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            showMenu()
            return
        }

        let isRightClick = event.type == .rightMouseUp
            || (event.type == .leftMouseUp && event.modifierFlags.contains(.control))

        if preferences.statusBarClickToToggle && !isRightClick {
            onToggleVietnamese?()
        } else {
            showMenu()
        }
    }

    private func showMenu() {
        guard let statusItem else { return }
        rebuildMenu()
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    func menuWillOpen(_ menu: NSMenu) {
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        // Accessibility warning if missing
        if !hasAccessibilityPermission {
            let warn = NSMenuItem(
                title: "⚠️ Cấp quyền Accessibility để gõ...",
                action: #selector(requestAccessibilityAction),
                keyEquivalent: ""
            )
            warn.target = self
            menu.addItem(warn)
            menu.addItem(.separator())
        }

        // Toggle Vietnamese
        let hotkeyText = preferences.toggleHotkey.isUnset ? "" : "  (\(preferences.toggleHotkey.displayString))"
        let toggleItem = NSMenuItem(
            title: "Gõ Tiếng Việt — \(preferences.inputMethod.displayName) · Unicode\(hotkeyText)",
            action: #selector(toggleVietnameseAction),
            keyEquivalent: ""
        )
        toggleItem.target = self
        toggleItem.state = preferences.vietnameseEnabled ? .on : .off
        menu.addItem(toggleItem)

        menu.addItem(.separator())

        // Input method selection (Telex / VNI)
        let telexItem = NSMenuItem(
            title: "Kiểu gõ: Telex",
            action: #selector(selectTelexAction),
            keyEquivalent: ""
        )
        telexItem.target = self
        telexItem.state = preferences.inputMethod == .telex ? .on : .off
        menu.addItem(telexItem)

        let vniItem = NSMenuItem(
            title: "Kiểu gõ: VNI",
            action: #selector(selectVniAction),
            keyEquivalent: ""
        )
        vniItem.target = self
        vniItem.state = preferences.inputMethod == .vni ? .on : .off
        menu.addItem(vniItem)

        menu.addItem(.separator())

        // Quick exclude frontmost app
        if let app = currentFrontmostApp,
           app.bundleId.lowercased() != Bundle.main.bundleIdentifier?.lowercased() {
            let isExcluded = preferences.excludedApps.contains {
                $0.bundleIdentifier.caseInsensitiveCompare(app.bundleId) == .orderedSame
            }
            let quickExclude = NSMenuItem(
                title: "Loại trừ \"\(app.name)\"",
                action: #selector(toggleExcludeCurrentAppAction),
                keyEquivalent: ""
            )
            quickExclude.target = self
            quickExclude.state = isExcluded ? .on : .off
            menu.addItem(quickExclude)
        }

        // Excluded apps manager
        let countSuffix = preferences.excludedApps.isEmpty ? "" : " (\(preferences.excludedApps.count))"
        let excludedItem = NSMenuItem(
            title: "Quản lý ứng dụng loại trừ...\(countSuffix)",
            action: #selector(openExcludedAppsAction),
            keyEquivalent: ""
        )
        excludedItem.target = self
        menu.addItem(excludedItem)

        // Hotkey recorder
        let hotkeyLabel = preferences.toggleHotkey.isUnset ? "Chưa đặt" : preferences.toggleHotkey.displayString
        let hotkeyItem = NSMenuItem(
            title: "Đổi phím tắt Việt/Anh... (\(hotkeyLabel))",
            action: #selector(openHotkeyRecorderAction),
            keyEquivalent: ""
        )
        hotkeyItem.target = self
        menu.addItem(hotkeyItem)

        menu.addItem(.separator())

        // Core typing options
        let modernItem = NSMenuItem(
            title: "Bỏ dấu kiểu mới (oà, uý)",
            action: #selector(toggleModernStyleAction),
            keyEquivalent: ""
        )
        modernItem.target = self
        modernItem.state = preferences.modernStyle ? .on : .off
        menu.addItem(modernItem)

        let restoreItem = NSMenuItem(
            title: "Tự khôi phục từ tiếng Anh",
            action: #selector(toggleRestoreSpellingAction),
            keyEquivalent: ""
        )
        restoreItem.target = self
        restoreItem.state = preferences.restoreIfWrongSpelling ? .on : .off
        menu.addItem(restoreItem)

        let undoItem = NSMenuItem(
            title: "Hoàn tác bỏ dấu bằng Esc",
            action: #selector(toggleUndoAction),
            keyEquivalent: ""
        )
        undoItem.target = self
        undoItem.state = preferences.undoTypingEnabled ? .on : .off
        menu.addItem(undoItem)

        let clickToggleItem = NSMenuItem(
            title: "Nhấp trái icon để bật/tắt nhanh",
            action: #selector(toggleClickToToggleAction),
            keyEquivalent: ""
        )
        clickToggleItem.target = self
        clickToggleItem.state = preferences.statusBarClickToToggle ? .on : .off
        menu.addItem(clickToggleItem)

        let loginItem = NSMenuItem(
            title: "Khởi động cùng macOS",
            action: #selector(toggleLaunchAtLoginAction),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state = LaunchAtLogin.isEnabled ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Thoát VBoard",
            action: #selector(quitAction),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Actions

    @objc private func requestAccessibilityAction() { onRequestAccessibility?() }
    @objc private func toggleVietnameseAction() { onToggleVietnamese?() }
    @objc private func selectTelexAction() {
        preferences.inputMethod = .telex
        onPreferencesChanged?(preferences)
    }
    @objc private func selectVniAction() {
        preferences.inputMethod = .vni
        onPreferencesChanged?(preferences)
    }
    @objc private func toggleExcludeCurrentAppAction() { onToggleExcludeFrontmostApp?() }
    @objc private func openExcludedAppsAction() { onOpenExcludedApps?() }
    @objc private func openHotkeyRecorderAction() { onOpenHotkeyRecorder?() }
    @objc private func quitAction() { onQuit?() }

    @objc private func toggleModernStyleAction() {
        preferences.modernStyle.toggle()
        onPreferencesChanged?(preferences)
    }

    @objc private func toggleRestoreSpellingAction() {
        preferences.restoreIfWrongSpelling.toggle()
        onPreferencesChanged?(preferences)
    }

    @objc private func toggleUndoAction() {
        preferences.undoTypingEnabled.toggle()
        onPreferencesChanged?(preferences)
    }

    @objc private func toggleClickToToggleAction() {
        preferences.statusBarClickToToggle.toggle()
        onPreferencesChanged?(preferences)
    }

    @objc private func toggleLaunchAtLoginAction() {
        LaunchAtLogin.setEnabled(!LaunchAtLogin.isEnabled)
    }

    // MARK: - Native Menu Bar Icon Rendering

    private static func makeBadgeIcon(letter: String, filled: Bool) -> NSImage {
        let size = NSSize(width: 22, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let box = NSRect(x: 2, y: 1, width: 18, height: 16)
            let path = NSBezierPath(roundedRect: box, xRadius: 4, yRadius: 4)

            if filled {
                NSColor.black.setFill()
                path.fill()
            } else {
                NSColor.black.setStroke()
                path.lineWidth = 1.4
                path.stroke()
            }

            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 11.5, weight: .bold),
                .foregroundColor: NSColor.black
            ]
            let attrStr = NSAttributedString(string: letter, attributes: attrs)
            let textSize = attrStr.size()
            let textRect = NSRect(
                x: box.midX - textSize.width / 2,
                y: box.midY - textSize.height / 2 - 0.5,
                width: textSize.width,
                height: textSize.height
            )

            if filled {
                NSGraphicsContext.current?.compositingOperation = .destinationOut
                attrStr.draw(in: textRect)
                NSGraphicsContext.current?.compositingOperation = .sourceOver
            } else {
                attrStr.draw(in: textRect)
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
