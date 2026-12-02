//
//  ExcludedAppsWindowController.swift
//  VBoard
//
//  Pure AppKit manager window for Excluded Apps
//

import Cocoa
import UniformTypeIdentifiers
import VBoardCore

final class ExcludedAppsWindowController: NSWindowController, NSTableViewDataSource, NSTableViewDelegate {
    private var preferences: Preferences
    private var onPreferencesChanged: (Preferences) -> Void

    private let enableCheckbox = NSButton(checkboxWithTitle: "Bật loại trừ ứng dụng", target: nil, action: nil)
    private let tableView = NSTableView()
    private let removeButton = NSButton(title: "Xoá đã chọn", target: nil, action: nil)
    private let runningAppsButton = NSButton(title: "+ Từ app đang chạy ▾", target: nil, action: nil)

    init(preferences: Preferences, onPreferencesChanged: @escaping (Preferences) -> Void) {
        self.preferences = preferences
        self.onPreferencesChanged = onPreferencesChanged

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 380),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Ứng dụng loại trừ — VBoard"
        window.minSize = NSSize(width: 440, height: 300)
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)
        buildUI()
        syncUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(with preferences: Preferences) {
        self.preferences = preferences
        syncUI()
        window?.center()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        enableCheckbox.target = self
        enableCheckbox.action = #selector(toggleMasterSwitch)
        enableCheckbox.font = .systemFont(ofSize: 13, weight: .medium)
        enableCheckbox.translatesAutoresizingMaskIntoConstraints = false

        let subtitle = NSTextField(wrappingLabelWithString: "Tự động tắt gõ tiếng Việt khi dùng các ứng dụng dưới đây (Spotlight / Raycast vẫn gõ bình thường).")
        subtitle.font = .systemFont(ofSize: 11)
        subtitle.textColor = .secondaryLabelColor
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("AppColumn"))
        col.title = "Ứng dụng"
        col.resizingMask = .autoresizingMask
        tableView.addTableColumn(col)
        tableView.headerView = nil
        tableView.rowHeight = 40
        tableView.usesAlternatingRowBackgroundColors = true
        tableView.allowsMultipleSelection = true
        tableView.dataSource = self
        tableView.delegate = self
        scrollView.documentView = tableView

        runningAppsButton.target = self
        runningAppsButton.action = #selector(showRunningAppsMenu(_:))
        runningAppsButton.bezelStyle = .rounded
        runningAppsButton.translatesAutoresizingMaskIntoConstraints = false

        let browseButton = NSButton(title: "+ Chọn .app...", target: self, action: #selector(browseApp))
        browseButton.bezelStyle = .rounded
        browseButton.translatesAutoresizingMaskIntoConstraints = false

        removeButton.target = self
        removeButton.action = #selector(removeSelected)
        removeButton.bezelStyle = .rounded
        removeButton.translatesAutoresizingMaskIntoConstraints = false

        let doneButton = NSButton(title: "Xong", target: self, action: #selector(closeClicked))
        doneButton.bezelStyle = .rounded
        doneButton.keyEquivalent = "\r"
        doneButton.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(enableCheckbox)
        contentView.addSubview(subtitle)
        contentView.addSubview(scrollView)
        contentView.addSubview(runningAppsButton)
        contentView.addSubview(browseButton)
        contentView.addSubview(removeButton)
        contentView.addSubview(doneButton)

        NSLayoutConstraint.activate([
            enableCheckbox.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            enableCheckbox.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),

            subtitle.topAnchor.constraint(equalTo: enableCheckbox.bottomAnchor, constant: 4),
            subtitle.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            subtitle.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),

            scrollView.topAnchor.constraint(equalTo: subtitle.bottomAnchor, constant: 12),
            scrollView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            scrollView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),
            scrollView.bottomAnchor.constraint(equalTo: runningAppsButton.topAnchor, constant: -14),

            runningAppsButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            runningAppsButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -14),

            browseButton.leadingAnchor.constraint(equalTo: runningAppsButton.trailingAnchor, constant: 8),
            browseButton.centerYAnchor.constraint(equalTo: runningAppsButton.centerYAnchor),

            removeButton.leadingAnchor.constraint(equalTo: browseButton.trailingAnchor, constant: 8),
            removeButton.centerYAnchor.constraint(equalTo: runningAppsButton.centerYAnchor),

            doneButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),
            doneButton.centerYAnchor.constraint(equalTo: runningAppsButton.centerYAnchor)
        ])
    }

    private func syncUI() {
        enableCheckbox.state = preferences.exclusionRulesEnabled ? .on : .off
        tableView.reloadData()
        removeButton.isEnabled = !tableView.selectedRowIndexes.isEmpty
    }

    private func commitChanges() {
        onPreferencesChanged(preferences)
        syncUI()
    }

    private func addExcludedApp(_ app: ExcludedApp) {
        let alreadyExists = preferences.excludedApps.contains {
            $0.bundleIdentifier.caseInsensitiveCompare(app.bundleIdentifier) == .orderedSame
        }
        guard !alreadyExists else { return }
        preferences.excludedApps.append(app)
        preferences.excludedApps.sort { $0.appName.localizedCaseInsensitiveCompare($1.appName) == .orderedAscending }
        commitChanges()
    }

    // MARK: - Actions

    @objc private func toggleMasterSwitch() {
        preferences.exclusionRulesEnabled = (enableCheckbox.state == .on)
        commitChanges()
    }

    @objc private func showRunningAppsMenu(_ sender: NSButton) {
        let menu = NSMenu()
        let selfId = Bundle.main.bundleIdentifier?.lowercased()
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> ExcludedApp? in
                guard let id = app.bundleIdentifier, id.lowercased() != selfId else { return nil }
                let name = app.localizedName ?? id
                return ExcludedApp(bundleIdentifier: id, appName: name, appPath: app.bundleURL?.path)
            }
            .sorted { $0.appName.localizedCaseInsensitiveCompare($1.appName) == .orderedAscending }

        var seen = Set<String>()
        for app in running {
            let key = app.bundleIdentifier.lowercased()
            guard seen.insert(key).inserted else { continue }
            let alreadyAdded = preferences.excludedApps.contains { $0.bundleIdentifier.lowercased() == key }
            let item = NSMenuItem(title: app.appName, action: #selector(pickRunningApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = app
            item.isEnabled = !alreadyAdded
            if let path = app.appPath {
                let icon = NSWorkspace.shared.icon(forFile: path)
                icon.size = NSSize(width: 16, height: 16)
                item.image = icon
            }
            menu.addItem(item)
        }

        if menu.items.isEmpty {
            let empty = NSMenuItem(title: "Không có ứng dụng nào đang chạy", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        }

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 4), in: sender)
    }

    @objc private func pickRunningApp(_ sender: NSMenuItem) {
        guard let app = sender.representedObject as? ExcludedApp else { return }
        addExcludedApp(app)
    }

    @objc private func browseApp() {
        let panel = NSOpenPanel()
        panel.title = "Chọn ứng dụng cần loại trừ"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        guard let window else { return }
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let self else { return }
            for url in panel.urls {
                guard let bundle = Bundle(url: url),
                      let bundleId = bundle.bundleIdentifier else { continue }
                let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent
                self.addExcludedApp(ExcludedApp(bundleIdentifier: bundleId, appName: name, appPath: url.path))
            }
        }
    }

    @objc private func removeSelected() {
        let rows = tableView.selectedRowIndexes
        guard !rows.isEmpty else { return }
        for idx in rows.sorted(by: >) {
            if idx >= 0 && idx < preferences.excludedApps.count {
                preferences.excludedApps.remove(at: idx)
            }
        }
        commitChanges()
    }

    @objc private func closeClicked() {
        close()
    }

    // MARK: - NSTableViewDataSource & Delegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        preferences.excludedApps.count
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        removeButton.isEnabled = !tableView.selectedRowIndexes.isEmpty
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row >= 0 && row < preferences.excludedApps.count else { return nil }
        let app = preferences.excludedApps[row]

        let id = NSUserInterfaceItemIdentifier("ExcludedAppCell")
        let cell = (tableView.makeView(withIdentifier: id, owner: self) as? NSTableCellView) ?? {
            let v = NSTableCellView()
            v.identifier = id

            let iconView = NSImageView()
            iconView.translatesAutoresizingMaskIntoConstraints = false
            iconView.imageScaling = .scaleProportionallyUpOrDown

            let nameField = NSTextField(labelWithString: "")
            nameField.font = .systemFont(ofSize: 13, weight: .medium)
            nameField.lineBreakMode = .byTruncatingTail
            nameField.translatesAutoresizingMaskIntoConstraints = false

            let bundleField = NSTextField(labelWithString: "")
            bundleField.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
            bundleField.textColor = .secondaryLabelColor
            bundleField.lineBreakMode = .byTruncatingTail
            bundleField.translatesAutoresizingMaskIntoConstraints = false
            bundleField.tag = 2

            v.imageView = iconView
            v.textField = nameField
            v.addSubview(iconView)
            v.addSubview(nameField)
            v.addSubview(bundleField)

            NSLayoutConstraint.activate([
                iconView.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 8),
                iconView.centerYAnchor.constraint(equalTo: v.centerYAnchor),
                iconView.widthAnchor.constraint(equalToConstant: 26),
                iconView.heightAnchor.constraint(equalToConstant: 26),

                nameField.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
                nameField.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -8),
                nameField.topAnchor.constraint(equalTo: v.topAnchor, constant: 4),

                bundleField.leadingAnchor.constraint(equalTo: nameField.leadingAnchor),
                bundleField.trailingAnchor.constraint(equalTo: nameField.trailingAnchor),
                bundleField.topAnchor.constraint(equalTo: nameField.bottomAnchor, constant: 1)
            ])
            return v
        }()

        cell.textField?.stringValue = app.appName
        (cell.viewWithTag(2) as? NSTextField)?.stringValue = app.bundleIdentifier

        if let path = app.appPath ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier)?.path {
            cell.imageView?.image = NSWorkspace.shared.icon(forFile: path)
        } else {
            cell.imageView?.image = NSImage(systemSymbolName: "app", accessibilityDescription: nil)
        }
        return cell
    }
}
