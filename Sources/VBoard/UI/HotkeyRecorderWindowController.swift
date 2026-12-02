//
//  HotkeyRecorderWindowController.swift
//  VBoard
//
//  Pure AppKit window for changing the Vietnamese/English toggle hotkey
//

import Cocoa
import VBoardCore

final class HotkeyRecorderWindowController: NSWindowController, NSWindowDelegate {
    private var currentHotkey: Hotkey
    private var onHotkeyChanged: (Hotkey) -> Void

    private var isRecording = false
    private var keyMonitor: Any?
    private var flagsMonitor: Any?
    private var pendingModifiers: ModifierFlags = []

    private let recordButton = NSButton(title: "", target: nil, action: nil)
    private let hintLabel = NSTextField(wrappingLabelWithString: "")

    init(hotkey: Hotkey, onHotkeyChanged: @escaping (Hotkey) -> Void) {
        self.currentHotkey = hotkey
        self.onHotkeyChanged = onHotkeyChanged

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 235),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Đổi phím tắt chuyển Việt/Anh"
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.center()

        super.init(window: window)
        window.delegate = self
        buildUI()
        refreshDisplay()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopRecording()
    }

    func present(with hotkey: Hotkey) {
        currentHotkey = hotkey
        stopRecording()
        refreshDisplay()
        window?.center()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        stopRecording()
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 12
        root.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(root)

        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 18),
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            root.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -16)
        ])

        let titleLabel = NSTextField(labelWithString: "Nhấn nút bên dưới rồi bấm tổ hợp phím mới:")
        titleLabel.font = .systemFont(ofSize: 13, weight: .medium)
        root.addArrangedSubview(titleLabel)

        recordButton.target = self
        recordButton.action = #selector(toggleRecording)
        recordButton.bezelStyle = .rounded
        recordButton.font = .monospacedSystemFont(ofSize: 15, weight: .semibold)
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        recordButton.widthAnchor.constraint(equalToConstant: 340).isActive = true
        recordButton.heightAnchor.constraint(equalToConstant: 38).isActive = true
        root.addArrangedSubview(recordButton)

        // Presets row
        let presetTitle = NSTextField(labelWithString: "Hoặc chọn nhanh:")
        presetTitle.font = .systemFont(ofSize: 11)
        presetTitle.textColor = .secondaryLabelColor
        root.addArrangedSubview(presetTitle)

        let presetsRow = NSStackView()
        presetsRow.orientation = .horizontal
        presetsRow.spacing = 6

        let presets: [(String, Hotkey)] = [
            ("⌘⇧V", Hotkey(keyCode: 0x09, modifiers: [.command, .shift])),
            ("⌃Space", Hotkey(keyCode: 0x31, modifiers: [.control])),
            ("⌥Z", Hotkey(keyCode: 0x06, modifiers: [.option])),
            ("⌃⇧", Hotkey(keyCode: 0, modifiers: [.control, .shift], isModifierOnly: true)),
            ("Fn", Hotkey(keyCode: 0, modifiers: [.function], isModifierOnly: true))
        ]
        for (idx, item) in presets.enumerated() {
            let btn = NSButton(title: item.0, target: self, action: #selector(presetClicked(_:)))
            btn.bezelStyle = .rounded
            btn.controlSize = .small
            btn.tag = idx
            presetsRow.addArrangedSubview(btn)
        }
        root.addArrangedSubview(presetsRow)

        hintLabel.font = .systemFont(ofSize: 11)
        hintLabel.textColor = .secondaryLabelColor
        hintLabel.maximumNumberOfLines = 3
        hintLabel.preferredMaxLayoutWidth = 340
        root.addArrangedSubview(hintLabel)

        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.translatesAutoresizingMaskIntoConstraints = false

        let resetBtn = NSButton(title: "Mặc định (⌘⇧V)", target: self, action: #selector(resetDefault))
        resetBtn.bezelStyle = .rounded

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let doneBtn = NSButton(title: "Xong", target: self, action: #selector(closeClicked))
        doneBtn.bezelStyle = .rounded
        doneBtn.keyEquivalent = "\r"

        footer.addArrangedSubview(resetBtn)
        footer.addArrangedSubview(spacer)
        footer.addArrangedSubview(doneBtn)
        footer.widthAnchor.constraint(equalToConstant: 340).isActive = true
        root.addArrangedSubview(footer)
    }

    private func refreshDisplay() {
        if isRecording {
            recordButton.title = pendingModifiers.isEmpty
                ? "Đang ghi... nhấn tổ hợp phím (Esc để huỷ)"
                : "\(Hotkey(keyCode: 0, modifiers: pendingModifiers, isModifierOnly: true).displayString)..."
        } else {
            recordButton.title = currentHotkey.isUnset ? "Chưa đặt — Nhấn để ghi" : currentHotkey.displayString
        }

        if currentHotkey.modifiers.contains(.function) {
            hintLabel.stringValue = "Lưu ý: Với phím Fn, đặt \"Press 🌐 key to → Do Nothing\" trong System Settings → Keyboard để tránh trùng."
        } else if currentHotkey.modifiers == [.control] && currentHotkey.keyCode == 0x31 && !currentHotkey.isModifierOnly {
            hintLabel.stringValue = "Lưu ý: Tắt phím tắt Input Sources trong System Settings → Keyboard Shortcuts nếu ⌃Space bị trùng."
        } else {
            hintLabel.stringValue = "Hỗ trợ tổ hợp phím thường (⌘⇧V, ⌥Z, ⌃Space) và phím modifier (⌃⇧, Fn)."
        }
    }

    @objc private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    @objc private func presetClicked(_ sender: NSButton) {
        stopRecording()
        let presets: [Hotkey] = [
            Hotkey(keyCode: 0x09, modifiers: [.command, .shift]),
            Hotkey(keyCode: 0x31, modifiers: [.control]),
            Hotkey(keyCode: 0x06, modifiers: [.option]),
            Hotkey(keyCode: 0, modifiers: [.control, .shift], isModifierOnly: true),
            Hotkey(keyCode: 0, modifiers: [.function], isModifierOnly: true)
        ]
        guard sender.tag >= 0 && sender.tag < presets.count else { return }
        applyHotkey(presets[sender.tag])
    }

    @objc private func resetDefault() {
        stopRecording()
        applyHotkey(.defaultToggle)
    }

    @objc private func closeClicked() {
        stopRecording()
        close()
    }

    private func applyHotkey(_ hotkey: Hotkey) {
        currentHotkey = hotkey
        onHotkeyChanged(hotkey)
        refreshDisplay()
    }

    private func startRecording() {
        isRecording = true
        pendingModifiers = []
        NotificationCenter.default.post(
            name: .hotkeyRecordingStateChanged,
            object: nil,
            userInfo: ["isRecording": true]
        )
        refreshDisplay()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.isRecording else { return event }
            let mods = self.modifierFlags(from: event.modifierFlags)
            if event.keyCode == 0x35 && mods.isEmpty {
                // Esc cancels recording
                self.stopRecording()
                return nil
            }
            guard !mods.isEmpty else {
                NSSound.beep()
                return nil
            }
            let captured = Hotkey(keyCode: event.keyCode, modifiers: mods, isModifierOnly: false)
            self.stopRecording()
            self.applyHotkey(captured)
            return nil
        }

        flagsMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self, self.isRecording else { return event }
            let mods = self.modifierFlags(from: event.modifierFlags)
            if !mods.isEmpty {
                if mods.rawValue.nonzeroBitCount >= self.pendingModifiers.rawValue.nonzeroBitCount {
                    self.pendingModifiers = mods
                }
                self.refreshDisplay()
            } else if !self.pendingModifiers.isEmpty {
                // Accept Fn alone, or 2+ modifiers together (e.g., Ctrl+Shift, Cmd+Option)
                let count = self.pendingModifiers.rawValue.nonzeroBitCount
                if self.pendingModifiers == [.function] || count >= 2 {
                    let captured = Hotkey(keyCode: 0, modifiers: self.pendingModifiers, isModifierOnly: true)
                    self.stopRecording()
                    self.applyHotkey(captured)
                } else {
                    self.pendingModifiers = []
                    self.refreshDisplay()
                }
            }
            return event
        }
    }

    private func stopRecording() {
        guard isRecording else { return }
        isRecording = false
        pendingModifiers = []
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
        if let m = flagsMonitor { NSEvent.removeMonitor(m); flagsMonitor = nil }
        NotificationCenter.default.post(
            name: .hotkeyRecordingStateChanged,
            object: nil,
            userInfo: ["isRecording": false]
        )
        refreshDisplay()
    }

    private func modifierFlags(from flags: NSEvent.ModifierFlags) -> ModifierFlags {
        var result: ModifierFlags = []
        if flags.contains(.control) { result.insert(.control) }
        if flags.contains(.option) { result.insert(.option) }
        if flags.contains(.shift) { result.insert(.shift) }
        if flags.contains(.command) { result.insert(.command) }
        if flags.contains(.function) { result.insert(.function) }
        return result
    }
}
