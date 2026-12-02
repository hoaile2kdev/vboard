//
//  KeyCodeToCharacter.swift
//  VBoardCore
//
//  Converts macOS physical key codes to QWERTY character layout
//

import Foundation

public enum KeyCodeToCharacter {
    public static func qwertyCharacter(keyCode: UInt16, withShift: Bool = false) -> Character? {
        return withShift ? shiftMap[keyCode] : normalMap[keyCode]
    }

    public static func qwertyLetter(keyCode: UInt16) -> Character? {
        return VietnameseData.keyCodeToLetterMap[keyCode]
    }

    public static func keyCode(forCharacter character: Character) -> UInt16? {
        if let code = VietnameseData.keyCode(for: character) {
            return code
        }
        return shiftedCharacterToKeyCode[character]
    }

    private static let normalMap: [UInt16: Character] = [
        0x12: "1", 0x13: "2", 0x14: "3", 0x15: "4", 0x17: "5",
        0x16: "6", 0x1A: "7", 0x1C: "8", 0x19: "9", 0x1D: "0",
        0x1B: "-", 0x18: "=",
        0x0C: "q", 0x0D: "w", 0x0E: "e", 0x0F: "r", 0x11: "t",
        0x10: "y", 0x20: "u", 0x22: "i", 0x1F: "o", 0x23: "p",
        0x21: "[", 0x1E: "]",
        0x00: "a", 0x01: "s", 0x02: "d", 0x03: "f", 0x05: "g",
        0x04: "h", 0x26: "j", 0x28: "k", 0x25: "l",
        0x29: ";", 0x27: "'", 0x2A: "\\",
        0x06: "z", 0x07: "x", 0x08: "c", 0x09: "v", 0x0B: "b",
        0x2D: "n", 0x2E: "m",
        0x2B: ",", 0x2F: ".", 0x2C: "/",
        0x31: " ", 0x32: "`", 0x24: "\r", 0x33: "\u{08}",
        0x30: "\t", 0x35: "\u{1B}", 0x75: "\u{7F}",
        0x7B: "\u{2190}", 0x7C: "\u{2192}", 0x7D: "\u{2193}", 0x7E: "\u{2191}",
        0x73: "\u{2196}", 0x77: "\u{2198}", 0x74: "\u{21DE}", 0x79: "\u{21DF}"
    ]

    private static let shiftMap: [UInt16: Character] = [
        0x12: "!", 0x13: "@", 0x14: "#", 0x15: "$", 0x17: "%",
        0x16: "^", 0x1A: "&", 0x1C: "*", 0x19: "(", 0x1D: ")",
        0x1B: "_", 0x18: "+",
        0x0C: "Q", 0x0D: "W", 0x0E: "E", 0x0F: "R", 0x11: "T",
        0x10: "Y", 0x20: "U", 0x22: "I", 0x1F: "O", 0x23: "P",
        0x21: "{", 0x1E: "}",
        0x00: "A", 0x01: "S", 0x02: "D", 0x03: "F", 0x05: "G",
        0x04: "H", 0x26: "J", 0x28: "K", 0x25: "L",
        0x29: ":", 0x27: "\"", 0x2A: "|",
        0x06: "Z", 0x07: "X", 0x08: "C", 0x09: "V", 0x0B: "B",
        0x2D: "N", 0x2E: "M",
        0x2B: "<", 0x2F: ">", 0x2C: "?",
        0x31: " ", 0x32: "~", 0x24: "\r", 0x33: "\u{08}",
        0x30: "\t", 0x35: "\u{1B}", 0x75: "\u{7F}",
        0x7B: "\u{2190}", 0x7C: "\u{2192}", 0x7D: "\u{2193}", 0x7E: "\u{2191}",
        0x73: "\u{2196}", 0x77: "\u{2198}", 0x74: "\u{21DE}", 0x79: "\u{21DF}"
    ]

    private static let shiftedCharacterToKeyCode: [Character: UInt16] = [
        "!": VietnameseData.KEY_1, "@": VietnameseData.KEY_2,
        "#": VietnameseData.KEY_3, "$": VietnameseData.KEY_4,
        "%": VietnameseData.KEY_5, "^": VietnameseData.KEY_6,
        "&": VietnameseData.KEY_7, "*": VietnameseData.KEY_8,
        "(": VietnameseData.KEY_9, ")": VietnameseData.KEY_0,
        "_": VietnameseData.KEY_MINUS, "+": VietnameseData.KEY_EQUALS,
        "{": VietnameseData.KEY_LEFT_BRACKET, "}": VietnameseData.KEY_RIGHT_BRACKET,
        ":": VietnameseData.KEY_SEMICOLON, "\"": VietnameseData.KEY_QUOTE,
        "|": VietnameseData.KEY_BACK_SLASH, "<": VietnameseData.KEY_COMMA,
        ">": VietnameseData.KEY_DOT, "?": VietnameseData.KEY_SLASH,
        "~": VietnameseData.KEY_BACKQUOTE
    ]
}
