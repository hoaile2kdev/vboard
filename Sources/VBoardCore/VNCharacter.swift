//
//  VNCharacter.swift
//  VBoardCore
//
//  Vietnamese character definitions and Unicode (NFC) mappings
//

import Foundation

// MARK: - Vietnamese Tones

public enum VNTone: Int, CaseIterable, Codable, Sendable {
    case none = 0      // Không dấu
    case acute = 1     // Sắc (á)
    case grave = 2     // Huyền (à)
    case hookAbove = 3 // Hỏi (ả)
    case tilde = 4     // Ngã (ã)
    case dotBelow = 5  // Nặng (ạ)
}

// MARK: - Vietnamese Vowels

public enum VNVowel: String, CaseIterable, Sendable {
    // Basic vowels
    case a, e, i, o, u, y

    // Vowels with circumflex (^)
    case aCircumflex = "â"
    case eCircumflex = "ê"
    case oCircumflex = "ô"

    // Vowels with breve (˘)
    case aBreve = "ă"

    // Vowels with horn (+)
    case oHorn = "ơ"
    case uHorn = "ư"

    public var baseCharacter: Character {
        switch self {
        case .a, .aCircumflex, .aBreve: return "a"
        case .e, .eCircumflex: return "e"
        case .i: return "i"
        case .o, .oCircumflex, .oHorn: return "o"
        case .u, .uHorn: return "u"
        case .y: return "y"
        }
    }

    public var hasCircumflex: Bool {
        switch self {
        case .aCircumflex, .eCircumflex, .oCircumflex: return true
        default: return false
        }
    }

    public var hasBreve: Bool {
        self == .aBreve
    }

    public var hasHorn: Bool {
        self == .oHorn || self == .uHorn
    }
}

// MARK: - Vietnamese Consonants

public enum VNConsonant: String, CaseIterable, Sendable {
    case b, c, d, g, h, k, l, m, n, p, q, r, s, t, v, x
    case dd = "đ"
    case ch, gh, gi, kh, ng, ngh, nh, ph, qu, th, tr
}

// MARK: - Vowel Sequences

public enum VowelSequence: Equatable, Hashable, Sendable {
    case single(VNVowel)
    case double(VNVowel, VNVowel)
    case triple(VNVowel, VNVowel, VNVowel)

    public var vowels: [VNVowel] {
        switch self {
        case .single(let v): return [v]
        case .double(let v1, let v2): return [v1, v2]
        case .triple(let v1, let v2, let v3): return [v1, v2, v3]
        }
    }
}

// MARK: - Vietnamese Character (Unicode NFC only)

public struct VNCharacter: Equatable, Hashable, Sendable {
    public let vowel: VNVowel?
    public let consonant: VNConsonant?
    public let tone: VNTone
    public let isUppercase: Bool
    public let plainCharacter: Character?

    public init(vowel: VNVowel, tone: VNTone = .none, isUppercase: Bool = false) {
        self.vowel = vowel
        self.consonant = nil
        self.tone = tone
        self.isUppercase = isUppercase
        self.plainCharacter = nil
    }

    public init(consonant: VNConsonant, isUppercase: Bool = false) {
        self.vowel = nil
        self.consonant = consonant
        self.tone = .none
        self.isUppercase = isUppercase
        self.plainCharacter = nil
    }

    public init(character: Character) {
        self.vowel = nil
        self.consonant = nil
        self.tone = .none
        self.isUppercase = character.isUppercase
        self.plainCharacter = character
    }

    /// Precomposed Unicode (NFC) representation.
    public var unicode: String {
        if let plain = plainCharacter {
            return String(plain)
        }
        if let consonant = consonant {
            let base = consonant.rawValue
            if isUppercase {
                return base.prefix(1).uppercased() + base.dropFirst()
            }
            return base
        }
        if let vowel = vowel {
            return Self.unicodeString(vowel: vowel, tone: tone, isUppercase: isUppercase)
        }
        return ""
    }

    private static let unicodeMap: [VNVowel: [VNTone: (lowercase: UInt32, uppercase: UInt32)]] = [
        .a: [
            .none: (0x0061, 0x0041), .acute: (0x00E1, 0x00C1), .grave: (0x00E0, 0x00C0),
            .hookAbove: (0x1EA3, 0x1EA2), .tilde: (0x00E3, 0x00C3), .dotBelow: (0x1EA1, 0x1EA0)
        ],
        .aCircumflex: [
            .none: (0x00E2, 0x00C2), .acute: (0x1EA5, 0x1EA4), .grave: (0x1EA7, 0x1EA6),
            .hookAbove: (0x1EA9, 0x1EA8), .tilde: (0x1EAB, 0x1EAA), .dotBelow: (0x1EAD, 0x1EAC)
        ],
        .aBreve: [
            .none: (0x0103, 0x0102), .acute: (0x1EAF, 0x1EAE), .grave: (0x1EB1, 0x1EB0),
            .hookAbove: (0x1EB3, 0x1EB2), .tilde: (0x1EB5, 0x1EB4), .dotBelow: (0x1EB7, 0x1EB6)
        ],
        .e: [
            .none: (0x0065, 0x0045), .acute: (0x00E9, 0x00C9), .grave: (0x00E8, 0x00C8),
            .hookAbove: (0x1EBB, 0x1EBA), .tilde: (0x1EBD, 0x1EBC), .dotBelow: (0x1EB9, 0x1EB8)
        ],
        .eCircumflex: [
            .none: (0x00EA, 0x00CA), .acute: (0x1EBF, 0x1EBE), .grave: (0x1EC1, 0x1EC0),
            .hookAbove: (0x1EC3, 0x1EC2), .tilde: (0x1EC5, 0x1EC4), .dotBelow: (0x1EC7, 0x1EC6)
        ],
        .i: [
            .none: (0x0069, 0x0049), .acute: (0x00ED, 0x00CD), .grave: (0x00EC, 0x00CC),
            .hookAbove: (0x1EC9, 0x1EC8), .tilde: (0x0129, 0x0128), .dotBelow: (0x1ECB, 0x1ECA)
        ],
        .o: [
            .none: (0x006F, 0x004F), .acute: (0x00F3, 0x00D3), .grave: (0x00F2, 0x00D2),
            .hookAbove: (0x1ECF, 0x1ECE), .tilde: (0x00F5, 0x00D5), .dotBelow: (0x1ECD, 0x1ECC)
        ],
        .oCircumflex: [
            .none: (0x00F4, 0x00D4), .acute: (0x1ED1, 0x1ED0), .grave: (0x1ED3, 0x1ED2),
            .hookAbove: (0x1ED5, 0x1ED4), .tilde: (0x1ED7, 0x1ED6), .dotBelow: (0x1ED9, 0x1ED8)
        ],
        .oHorn: [
            .none: (0x01A1, 0x01A0), .acute: (0x1EDB, 0x1EDA), .grave: (0x1EDD, 0x1EDC),
            .hookAbove: (0x1EDF, 0x1EDE), .tilde: (0x1EE1, 0x1EE0), .dotBelow: (0x1EE3, 0x1EE2)
        ],
        .u: [
            .none: (0x0075, 0x0055), .acute: (0x00FA, 0x00DA), .grave: (0x00F9, 0x00D9),
            .hookAbove: (0x1EE7, 0x1EE6), .tilde: (0x0169, 0x0168), .dotBelow: (0x1EE5, 0x1EE4)
        ],
        .uHorn: [
            .none: (0x01B0, 0x01AF), .acute: (0x1EE9, 0x1EE8), .grave: (0x1EEB, 0x1EEA),
            .hookAbove: (0x1EED, 0x1EEC), .tilde: (0x1EEF, 0x1EEE), .dotBelow: (0x1EF1, 0x1EF0)
        ],
        .y: [
            .none: (0x0079, 0x0059), .acute: (0x00FD, 0x00DD), .grave: (0x1EF3, 0x1EF2),
            .hookAbove: (0x1EF7, 0x1EF6), .tilde: (0x1EF9, 0x1EF8), .dotBelow: (0x1EF5, 0x1EF4)
        ]
    ]

    private static func unicodeString(vowel: VNVowel, tone: VNTone, isUppercase: Bool) -> String {
        guard let pair = unicodeMap[vowel]?[tone],
              let scalar = UnicodeScalar(isUppercase ? pair.uppercase : pair.lowercase) else {
            return ""
        }
        return String(scalar)
    }
}
