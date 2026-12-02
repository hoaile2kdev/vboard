//
//  Preferences.swift
//  VBoardCore
//
//  Minimal user preferences for VBoard (Telex + Unicode, macOS arm64)
//

import Foundation
import CoreGraphics

public struct ExcludedApp: Codable, Identifiable, Equatable, Sendable {
    public var id: String { bundleIdentifier }
    public let bundleIdentifier: String
    public let appName: String
    public let appPath: String?

    public init(bundleIdentifier: String, appName: String, appPath: String? = nil) {
        self.bundleIdentifier = bundleIdentifier
        self.appName = appName
        self.appPath = appPath
    }
}

public struct ModifierFlags: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: UInt

    public static let control = ModifierFlags(rawValue: 1 << 0)
    public static let option = ModifierFlags(rawValue: 1 << 1)
    public static let shift = ModifierFlags(rawValue: 1 << 2)
    public static let command = ModifierFlags(rawValue: 1 << 3)
    public static let function = ModifierFlags(rawValue: 1 << 4)

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public init(cgFlags: CGEventFlags) {
        var flags: ModifierFlags = []
        if cgFlags.contains(.maskControl) { flags.insert(.control) }
        if cgFlags.contains(.maskAlternate) { flags.insert(.option) }
        if cgFlags.contains(.maskShift) { flags.insert(.shift) }
        if cgFlags.contains(.maskCommand) { flags.insert(.command) }
        if cgFlags.contains(.maskSecondaryFn) { flags.insert(.function) }
        self = flags
    }
}

public struct Hotkey: Codable, Equatable, Hashable, Sendable {
    public var keyCode: UInt16
    public var modifiers: ModifierFlags
    public var isModifierOnly: Bool

    public static let defaultToggle = Hotkey(keyCode: 0x09, modifiers: [.command, .shift], isModifierOnly: false) // Cmd+Shift+V
    public static let defaultUndo = Hotkey(keyCode: 0x35, modifiers: [], isModifierOnly: false) // Esc

    public init(keyCode: UInt16, modifiers: ModifierFlags, isModifierOnly: Bool = false) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.isModifierOnly = isModifierOnly
    }

    public var isUnset: Bool {
        keyCode == 0 && modifiers.isEmpty
    }

    public var displayString: String {
        var parts: [String] = []
        if modifiers.contains(.function) { parts.append("Fn") }
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }

        if isModifierOnly {
            return parts.joined()
        }

        if let label = Self.keyCodeLabel(keyCode) {
            parts.append(label)
        } else if keyCode != 0 {
            parts.append("#\(keyCode)")
        }
        return parts.joined()
    }

    public static func keyCodeLabel(_ keyCode: UInt16) -> String? {
        let map: [UInt16: String] = [
            0x00: "A", 0x0B: "B", 0x08: "C", 0x02: "D", 0x0E: "E",
            0x03: "F", 0x05: "G", 0x04: "H", 0x22: "I", 0x26: "J",
            0x28: "K", 0x25: "L", 0x2E: "M", 0x2D: "N", 0x1F: "O",
            0x23: "P", 0x0C: "Q", 0x0F: "R", 0x01: "S", 0x11: "T",
            0x20: "U", 0x09: "V", 0x0D: "W", 0x07: "X", 0x10: "Y",
            0x06: "Z",
            0x12: "1", 0x13: "2", 0x14: "3", 0x15: "4", 0x17: "5",
            0x16: "6", 0x1A: "7", 0x1C: "8", 0x19: "9", 0x1D: "0",
            0x31: "Space", 0x24: "Return", 0x35: "Esc", 0x30: "Tab",
            0x32: "`", 0x1B: "-", 0x18: "=", 0x21: "[", 0x1E: "]",
            0x2A: "\\", 0x29: ";", 0x27: "'", 0x2B: ",", 0x2F: ".", 0x2C: "/"
        ]
        return map[keyCode]
    }
}

public enum InputMethod: String, Codable, CaseIterable, Sendable {
    case telex
    case vni

    public var displayName: String {
        switch self {
        case .telex: return "Telex"
        case .vni: return "VNI"
        }
    }
}

public struct Preferences: Codable, Equatable, Sendable {
    public var vietnameseEnabled: Bool = true
    public var inputMethod: InputMethod = .telex
    public var toggleHotkey: Hotkey = .defaultToggle
    public var modernStyle: Bool = true               // oà/uý vs òa/úy
    public var restoreIfWrongSpelling: Bool = true    // Auto-restore English / invalid Vietnamese words
    public var undoTypingEnabled: Bool = true         // Esc to undo diacritics on current word
    public var statusBarClickToToggle: Bool = false   // Left-click menu bar icon toggles V/E directly
    public var exclusionRulesEnabled: Bool = true
    public var excludedApps: [ExcludedApp] = []

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        vietnameseEnabled = try c.decodeIfPresent(Bool.self, forKey: .vietnameseEnabled) ?? true
        inputMethod = try c.decodeIfPresent(InputMethod.self, forKey: .inputMethod) ?? .telex
        toggleHotkey = try c.decodeIfPresent(Hotkey.self, forKey: .toggleHotkey) ?? .defaultToggle
        modernStyle = try c.decodeIfPresent(Bool.self, forKey: .modernStyle) ?? true
        restoreIfWrongSpelling = try c.decodeIfPresent(Bool.self, forKey: .restoreIfWrongSpelling) ?? true
        undoTypingEnabled = try c.decodeIfPresent(Bool.self, forKey: .undoTypingEnabled) ?? true
        statusBarClickToToggle = try c.decodeIfPresent(Bool.self, forKey: .statusBarClickToToggle) ?? false
        exclusionRulesEnabled = try c.decodeIfPresent(Bool.self, forKey: .exclusionRulesEnabled) ?? true
        excludedApps = try c.decodeIfPresent([ExcludedApp].self, forKey: .excludedApps) ?? []
    }
}

public final class PreferencesStore {
    public static let shared = PreferencesStore()

    private let defaults: UserDefaults
    private let key = "VBoard.preferences.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> Preferences {
        guard let data = defaults.data(forKey: key),
              let prefs = try? JSONDecoder().decode(Preferences.self, from: data) else {
            return Preferences()
        }
        return prefs
    }

    public func save(_ preferences: Preferences) {
        guard let data = try? JSONEncoder().encode(preferences) else { return }
        defaults.set(data, forKey: key)
    }
}
