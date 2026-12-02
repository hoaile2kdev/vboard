//
//  AppBehaviorDetector.swift
//  VBoard
//
//  Static compatibility profiles for macOS apps (browsers, terminals, overlays, IDEs, Google Docs)
//

import Cocoa
import ApplicationServices

enum InjectionMethod: String, CaseIterable {
    case fast
    case slow
    case selection
    case autocomplete
    case axDirect
    case passthrough

    var displayName: String {
        switch self {
        case .fast: return "Fast"
        case .slow: return "Slow"
        case .selection: return "Selection"
        case .autocomplete: return "Autocomplete"
        case .axDirect: return "AX Direct"
        case .passthrough: return "Passthrough"
        }
    }

    var defaultDelays: (backspace: UInt32, wait: UInt32, text: UInt32) {
        switch self {
        case .fast:         return (1000, 3000, 1500)
        case .slow:         return (3000, 6000, 3000)
        case .selection:    return (1000, 3000, 2000)
        case .autocomplete: return (1000, 3000, 1000)
        case .axDirect:     return (1000, 3000, 2000)
        case .passthrough:  return (0, 0, 0)
        }
    }
}

typealias InjectionDelays = (backspace: UInt32, wait: UInt32, text: UInt32)

enum TextSendingMethod: String {
    case chunked
    case oneByOne
    case paste
}

struct PasteConfig {
    var prePasteDelay: UInt32 = 3000
    var postPasteDelay: UInt32 = 20000
    var useDirectPost: Bool = true
    var skipSettleTime: Bool = true
    var pasteKeyCode: UInt16 = 0x09
    var pasteModifierRawValue: UInt64 = CGEventFlags.maskCommand.rawValue

    var pasteModifiers: CGEventFlags {
        CGEventFlags(rawValue: pasteModifierRawValue)
    }
}

struct InjectionMethodInfo {
    let method: InjectionMethod
    let delays: InjectionDelays
    let textSendingMethod: TextSendingMethod
    let description: String
    let needsEmptyCharPrefix: Bool
    let pasteConfig: PasteConfig
    let isOverlay: Bool

    init(
        method: InjectionMethod,
        delays: InjectionDelays,
        textSendingMethod: TextSendingMethod,
        description: String,
        needsEmptyCharPrefix: Bool = false,
        pasteConfig: PasteConfig = PasteConfig(),
        isOverlay: Bool = false
    ) {
        self.method = method
        self.delays = delays
        self.textSendingMethod = textSendingMethod
        self.description = description
        self.needsEmptyCharPrefix = needsEmptyCharPrefix
        self.pasteConfig = pasteConfig
        self.isOverlay = isOverlay
    }

    static let defaultFast = InjectionMethodInfo(
        method: .fast,
        delays: InjectionMethod.fast.defaultDelays,
        textSendingMethod: .chunked,
        description: "Default (fast)"
    )
}

final class AppBehaviorDetector {
    static let shared = AppBehaviorDetector()

    private let stateLock = NSLock()
    private var _confirmedInjectionMethod: InjectionMethodInfo?
    private var _needsMethodReprobe = false

    private var cachedAddressBarInjection: InjectionMethodInfo?
    private var cachedAddressBarBundleId: String?
    private var recentWebTextInputBundleId: String?
    private var recentWebTextInputTime: CFAbsoluteTime = 0

    var overlayAppNameProvider: (() -> String?)? = {
        OverlayAppDetector.shared.getVisibleOverlayAppName()
    }

    private init() {}

    // MARK: - Static App Lists

    static let terminalApps: Set<String> = [
        "com.apple.Terminal",
        "io.alacritty",
        "com.mitchellh.ghostty",
        "net.kovidgoyal.kitty",
        "com.github.wez.wezterm",
        "com.raphaelamorim.rio",
        "com.googlecode.iterm2",
        "dev.warp.Warp-Stable",
        "co.zeit.hyper",
        "org.tabby",
        "com.termius-dmg.mac",
        "com.cmuxterm.app"
    ]

    static let terminalDelays: InjectionDelays = (8000, 25000, 8000)

    static let browserApps: Set<String> = [
        "com.google.Chrome",
        "com.google.Chrome.canary",
        "com.google.Chrome.beta",
        "org.chromium.Chromium",
        "com.brave.Browser",
        "com.brave.Browser.beta",
        "com.brave.Browser.nightly",
        "com.microsoft.edgemac",
        "com.microsoft.edgemac.Beta",
        "com.microsoft.edgemac.Dev",
        "com.microsoft.edgemac.Canary",
        "com.vivaldi.Vivaldi",
        "com.vivaldi.Vivaldi.snapshot",
        "ru.yandex.desktop.yandex-browser",
        "com.opera.Opera",
        "com.operasoftware.Opera",
        "com.operasoftware.OperaGX",
        "com.operasoftware.OperaAir",
        "com.opera.OperaNext",
        "com.apple.Safari",
        "com.apple.SafariTechnologyPreview",
        "com.kagi.kagimacOS",
        "company.thebrowser.Browser",
        "company.thebrowser.Arc",
        "company.thebrowser.dia",
        "com.sigmaos.sigmaos.macos",
        "com.pushplaylabs.sidekick",
        "com.firstversionist.polypane",
        "ai.perplexity.comet",
        "com.duckduckgo.macos.browser",
        "com.openai.atlas",
        "net.imput.helium"
    ]

    static let firefoxBasedBrowsers: Set<String> = [
        "org.mozilla.firefox",
        "org.mozilla.firefoxdeveloperedition",
        "org.mozilla.nightly",
        "org.waterfoxproject.waterfox",
        "io.gitlab.librewolf-community.librewolf",
        "one.ablaze.floorp",
        "org.torproject.torbrowser",
        "net.mullvad.mullvadbrowser"
    ]

    static let axAttributeDetectForBrowsers: Set<String> = [
        "app.zen-browser.zen"
    ]

    static let microsoftOfficeApps: Set<String> = [
        "com.microsoft.Excel",
        "com.microsoft.Word",
        "com.microsoft.Powerpoint"
    ]

    static let fastOneByOneApps: Set<String> = [
        "texstudio"
    ]

    static let webTextInputRoles: Set<String> = [
        "AXTextArea",
        "AXWebArea",
        "AXTextField",
        "AXComboBox",
        "AXSearchField"
    ]

    // MARK: - Focused Element Snapshot

    struct FocusedElementInfo {
        let role: String?
        let subrole: String?
        let identifier: String?
        let description: String?
        let domIdentifier: String?
        let domClasses: [String]?
        let title: String?

        static let empty = FocusedElementInfo(
            role: nil, subrole: nil, identifier: nil,
            description: nil, domIdentifier: nil, domClasses: nil, title: nil
        )
    }

    func getFocusedElementInfo() -> FocusedElementInfo {
        guard let focused = AXHelper.getFocusedElement() else {
            return .empty
        }
        return FocusedElementInfo(
            role: AXHelper.getString(focused, attribute: kAXRoleAttribute),
            subrole: AXHelper.getString(focused, attribute: kAXSubroleAttribute),
            identifier: AXHelper.getString(focused, attribute: kAXIdentifierAttribute),
            description: AXHelper.getString(focused, attribute: kAXDescriptionAttribute),
            domIdentifier: AXHelper.getString(focused, attribute: "AXDOMIdentifier"),
            domClasses: AXHelper.getStringArray(focused, attribute: "AXDOMClassList"),
            title: AXHelper.getString(focused, attribute: kAXTitleAttribute)
        )
    }

    // MARK: - Confirmed Method Cache

    func confirmInjectionMethod(_ method: InjectionMethodInfo) {
        stateLock.lock()
        _confirmedInjectionMethod = method
        _needsMethodReprobe = false
        stateLock.unlock()
    }

    func armMethodReprobe() {
        stateLock.lock()
        _needsMethodReprobe = true
        stateLock.unlock()
    }

    func clearConfirmedInjectionMethod() {
        stateLock.lock()
        _confirmedInjectionMethod = nil
        _needsMethodReprobe = false
        stateLock.unlock()
    }

    func clearCache() {
        clearAddressBarCache()
    }

    func clearAddressBarCache() {
        stateLock.lock()
        cachedAddressBarInjection = nil
        cachedAddressBarBundleId = nil
        stateLock.unlock()
    }

    func getConfirmedInjectionMethod() -> InjectionMethodInfo {
        stateLock.lock()
        let cached = _confirmedInjectionMethod
        let shouldReprobe = _needsMethodReprobe
        if shouldReprobe {
            _needsMethodReprobe = false
        }
        stateLock.unlock()

        if let cached, !shouldReprobe {
            return cached
        }
        let detected = detectInjectionMethod()
        confirmInjectionMethod(detected)
        return detected
    }

    var needsForwardDeleteWithAXCheck: Bool {
        guard let bundleId = getCurrentBundleId() else { return false }
        if Self.microsoftOfficeApps.contains(bundleId) {
            return true
        }
        if getConfirmedInjectionMethod().description.contains("Google Sheets") {
            return true
        }
        return false
    }

    func getCurrentBundleId() -> String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    // MARK: - Detection

    func detectInjectionMethod(
        focusedInfo: FocusedElementInfo? = nil,
        resolvedOverlayName: String?? = .none
    ) -> InjectionMethodInfo {
        guard let bundleId = getCurrentBundleId() else {
            return .defaultFast
        }

        let info = focusedInfo ?? getFocusedElementInfo()
        let currentRole = info.role

        // 1. VS Code / Cursor integrated terminal panel
        if isInTerminalPanel(info: info) {
            return InjectionMethodInfo(
                method: .slow,
                delays: Self.terminalDelays,
                textSendingMethod: .chunked,
                description: "Terminal (IDE panel)"
            )
        }

        // 2. Notion code block or unknown role
        if bundleId == "notion.id" {
            if isNotionCodeBlock(info: info) {
                return InjectionMethodInfo(
                    method: .slow,
                    delays: (12000, 25000, 12000),
                    textSendingMethod: .chunked,
                    description: "Notion Code Block"
                )
            }
            if currentRole == "AXUnknown" || currentRole == nil {
                return InjectionMethodInfo(
                    method: .slow,
                    delays: (20000, 50000, 15000),
                    textSendingMethod: .oneByOne,
                    description: "Notion Fallback"
                )
            }
        }

        // 3. Overlay launchers (Spotlight, Raycast, Alfred)
        if let overlayName = resolvedOverlayName ?? overlayAppNameProvider?() {
            return InjectionMethodInfo(
                method: .axDirect,
                delays: InjectionMethod.axDirect.defaultDelays,
                textSendingMethod: .chunked,
                description: "\(overlayName) (Overlay)",
                isOverlay: true
            )
        }

        // 4. Browsers (address bar autocomplete + Google Workspace)
        let isBrowser = Self.browserApps.contains(bundleId)
            || Self.firefoxBasedBrowsers.contains(bundleId)
            || Self.axAttributeDetectForBrowsers.contains(bundleId)

        if isBrowser {
            if bundleId == "com.apple.Safari" || bundleId == "com.apple.SafariTechnologyPreview" {
                let isExplicit = isSafariAddressBar(info: info)
                let isDegraded = currentRole == nil || currentRole == "AXWindow" || currentRole == "AXList" || currentRole == "AXCollectionList"
                if isExplicit || (isDegraded && !hasRecentWebTextInput(bundleId: bundleId)) {
                    return makeAddressBarInjection(browserType: "Safari", bundleId: bundleId)
                }
            }

            if isChromiumAddressBar(info: info) {
                return makeAddressBarInjection(browserType: "Chromium", bundleId: bundleId)
            }

            if isArcOrDiaAddressBar(info: info, bundleId: bundleId) {
                if bundleId == "company.thebrowser.dia" {
                    return InjectionMethodInfo(
                        method: .axDirect,
                        delays: InjectionMethod.axDirect.defaultDelays,
                        textSendingMethod: .chunked,
                        description: "Dia Address Bar"
                    )
                }
                return makeAddressBarInjection(browserType: "Arc", bundleId: bundleId)
            }

            if Self.firefoxBasedBrowsers.contains(bundleId) && isFirefoxStyleAddressBar(info: info) {
                return makeAddressBarInjection(browserType: "Firefox", bundleId: bundleId)
            }

            let isTextInput = currentRole.map(Self.webTextInputRoles.contains) ?? false
            if isTextInput {
                noteWebTextInputFocus(bundleId: bundleId)
            }

            stateLock.lock()
            let cachedAB = cachedAddressBarInjection
            let cachedABBundle = cachedAddressBarBundleId
            stateLock.unlock()

            if let cachedAB, cachedABBundle == bundleId {
                if !isTextInput && !hasRecentWebTextInput(bundleId: bundleId) {
                    return cachedAB
                } else {
                    clearAddressBarCache()
                }
            }

            // Built-in Google Docs / Sheets / Slides compatibility
            if let windowTitle = getFrontmostWindowTitle() {
                if windowTitle.contains("Google Sheets") || windowTitle.contains("Google Trang tính") {
                    return InjectionMethodInfo(
                        method: .slow,
                        delays: (5000, 12000, 5000),
                        textSendingMethod: .oneByOne,
                        description: "Google Sheets"
                    )
                }
                if windowTitle.contains("Google Docs") || windowTitle.contains("Google Tài liệu")
                    || windowTitle.contains("Google Slides") || windowTitle.contains("Google Trang trình bày") {
                    return InjectionMethodInfo(
                        method: .slow,
                        delays: (4000, 10000, 4000),
                        textSendingMethod: .oneByOne,
                        description: "Google Docs/Slides"
                    )
                }
            }
        } else {
            clearAddressBarCache()
        }

        // 5. Fallback by role & bundle ID
        if currentRole == "AXComboBox" || currentRole == "AXSearchField" {
            return InjectionMethodInfo(
                method: .selection,
                delays: InjectionMethod.selection.defaultDelays,
                textSendingMethod: .chunked,
                description: "ComboBox/SearchField"
            )
        }

        if Self.axAttributeDetectForBrowsers.contains(bundleId) {
            if isFirefoxStyleAddressBar(info: info) {
                return InjectionMethodInfo(
                    method: .axDirect,
                    delays: InjectionMethod.axDirect.defaultDelays,
                    textSendingMethod: .chunked,
                    description: "Zen Address Bar"
                )
            }
            return .defaultFast
        }

        if Self.browserApps.contains(bundleId) || Self.firefoxBasedBrowsers.contains(bundleId) {
            let isDegradedAX = currentRole == nil || currentRole == "Unknown" || currentRole == "AXUnknown" || currentRole == "AXWindow"
            if isDegradedAX {
                return InjectionMethodInfo(
                    method: .fast,
                    delays: InjectionMethod.fast.defaultDelays,
                    textSendingMethod: .chunked,
                    description: "Browser (AX fallback)",
                    needsEmptyCharPrefix: true
                )
            }
        }

        if bundleId.hasPrefix("com.jetbrains") {
            if currentRole == "AXTextField" {
                return InjectionMethodInfo(
                    method: .selection,
                    delays: InjectionMethod.selection.defaultDelays,
                    textSendingMethod: .chunked,
                    description: "JetBrains TextField"
                )
            }
            return InjectionMethodInfo(
                method: .slow,
                delays: (12000, 30000, 12000),
                textSendingMethod: .chunked,
                description: "JetBrains IDE"
            )
        }

        if Self.microsoftOfficeApps.contains(bundleId) {
            if currentRole == "AXTextArea" || currentRole == "AXLayoutArea" || currentRole == "AXTextField" {
                return InjectionMethodInfo(
                    method: .fast,
                    delays: (2000, 5000, 2000),
                    textSendingMethod: .chunked,
                    description: "Microsoft Office"
                )
            }
            return InjectionMethodInfo(
                method: .selection,
                delays: InjectionMethod.selection.defaultDelays,
                textSendingMethod: .chunked,
                description: "Microsoft Office (Selection)"
            )
        }

        if Self.terminalApps.contains(bundleId) {
            return InjectionMethodInfo(
                method: .slow,
                delays: Self.terminalDelays,
                textSendingMethod: .chunked,
                description: "Terminal"
            )
        }

        if Self.fastOneByOneApps.contains(bundleId) {
            return InjectionMethodInfo(
                method: .fast,
                delays: InjectionMethod.fast.defaultDelays,
                textSendingMethod: .oneByOne,
                description: "Fast + OneByOne"
            )
        }

        return .defaultFast
    }

    // MARK: - Helpers

    private func makeAddressBarInjection(browserType: String, bundleId: String) -> InjectionMethodInfo {
        let info = InjectionMethodInfo(
            method: .fast,
            delays: InjectionMethod.fast.defaultDelays,
            textSendingMethod: .chunked,
            description: "\(browserType) Address Bar",
            needsEmptyCharPrefix: true
        )
        stateLock.lock()
        cachedAddressBarInjection = info
        cachedAddressBarBundleId = bundleId
        stateLock.unlock()
        return info
    }

    private func noteWebTextInputFocus(bundleId: String) {
        stateLock.lock()
        recentWebTextInputBundleId = bundleId
        recentWebTextInputTime = CFAbsoluteTimeGetCurrent()
        stateLock.unlock()
    }

    private func hasRecentWebTextInput(bundleId: String) -> Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard recentWebTextInputBundleId == bundleId else { return false }
        return (CFAbsoluteTimeGetCurrent() - recentWebTextInputTime) < 1.5
    }

    private func getFrontmostWindowTitle() -> String? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return nil }
        return AXHelper.getWindowTitle(for: AXUIElementCreateApplication(pid))
    }

    private func isSafariAddressBar(info: FocusedElementInfo) -> Bool {
        if info.identifier == "WEB_BROWSER_ADDRESS_AND_SEARCH_FIELD" {
            return true
        }
        if info.role == "AXTextField",
           let desc = info.description?.lowercased(),
           desc.contains("address") || desc.contains("địa chỉ") || desc.contains("search") {
            return true
        }
        return false
    }

    private func isChromiumAddressBar(info: FocusedElementInfo) -> Bool {
        guard info.role == "AXTextField" else { return false }
        if let desc = info.description?.lowercased() {
            if desc.contains("address") || desc.contains("omnibox") || desc.contains("địa chỉ") || desc.contains("url") {
                return true
            }
        }
        if let id = info.identifier?.lowercased(), id.contains("omnibox") || id.contains("location") {
            return true
        }
        return false
    }

    private func isArcOrDiaAddressBar(info: FocusedElementInfo, bundleId: String) -> Bool {
        guard bundleId == "company.thebrowser.Browser"
                || bundleId == "company.thebrowser.Arc"
                || bundleId == "company.thebrowser.dia" else {
            return false
        }
        return info.identifier == "commandBarTextField" || info.role == "AXTextField"
    }

    private func isFirefoxStyleAddressBar(info: FocusedElementInfo) -> Bool {
        if info.domIdentifier == "urlbar-input" {
            return true
        }
        if let desc = info.description?.lowercased(),
           (desc.contains("search with") && desc.contains("address")) || desc.contains("enter address") {
            return true
        }
        return info.role == "AXTextField" && info.subrole == nil && info.domIdentifier == nil
    }

    private func isInTerminalPanel(info: FocusedElementInfo) -> Bool {
        guard let desc = info.description?.lowercased() else { return false }
        return desc.contains("terminal") && (info.role == "AXTextArea" || info.role == "AXWebArea")
    }

    private func isNotionCodeBlock(info: FocusedElementInfo) -> Bool {
        if let classes = info.domClasses, classes.contains("notranslate") {
            return true
        }
        return false
    }
}
