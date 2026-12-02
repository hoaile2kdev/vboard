//
//  VietnameseData.swift
//  XKey
//
//  Vietnamese language data tables - Ported from OpenKey Vietnamese.cpp
//

import Foundation

/// Contains all Vietnamese language data tables (vowels, consonants, code tables)
public class VietnameseData {
    public init() {}
    
    // MARK: - Key Codes (from platforms/mac.h)
    
    public static let KEY_A: UInt16 = 0x00
    public static let KEY_S: UInt16 = 0x01
    public static let KEY_D: UInt16 = 0x02
    public static let KEY_F: UInt16 = 0x03
    public static let KEY_H: UInt16 = 0x04
    public static let KEY_G: UInt16 = 0x05
    public static let KEY_Z: UInt16 = 0x06
    public static let KEY_X: UInt16 = 0x07
    public static let KEY_C: UInt16 = 0x08
    public static let KEY_V: UInt16 = 0x09
    public static let KEY_B: UInt16 = 0x0B
    public static let KEY_Q: UInt16 = 0x0C
    public static let KEY_W: UInt16 = 0x0D
    public static let KEY_E: UInt16 = 0x0E
    public static let KEY_R: UInt16 = 0x0F
    public static let KEY_Y: UInt16 = 0x10
    public static let KEY_T: UInt16 = 0x11
    public static let KEY_1: UInt16 = 0x12
    public static let KEY_2: UInt16 = 0x13
    public static let KEY_3: UInt16 = 0x14
    public static let KEY_4: UInt16 = 0x15
    public static let KEY_6: UInt16 = 0x16
    public static let KEY_5: UInt16 = 0x17
    public static let KEY_EQUALS: UInt16 = 0x18
    public static let KEY_9: UInt16 = 0x19
    public static let KEY_7: UInt16 = 0x1A
    public static let KEY_MINUS: UInt16 = 0x1B
    public static let KEY_8: UInt16 = 0x1C
    public static let KEY_0: UInt16 = 0x1D
    public static let KEY_RIGHT_BRACKET: UInt16 = 0x1E
    public static let KEY_O: UInt16 = 0x1F
    public static let KEY_U: UInt16 = 0x20
    public static let KEY_LEFT_BRACKET: UInt16 = 0x21
    public static let KEY_I: UInt16 = 0x22
    public static let KEY_P: UInt16 = 0x23
    public static let KEY_L: UInt16 = 0x25
    public static let KEY_J: UInt16 = 0x26
    public static let KEY_QUOTE: UInt16 = 0x27
    public static let KEY_K: UInt16 = 0x28
    public static let KEY_SEMICOLON: UInt16 = 0x29
    public static let KEY_BACK_SLASH: UInt16 = 0x2A
    public static let KEY_COMMA: UInt16 = 0x2B
    public static let KEY_SLASH: UInt16 = 0x2C
    public static let KEY_N: UInt16 = 0x2D
    public static let KEY_M: UInt16 = 0x2E
    public static let KEY_DOT: UInt16 = 0x2F
    public static let KEY_BACKQUOTE: UInt16 = 0x32
    public static let KEY_DELETE: UInt16 = 0x33
    public static let KEY_ENTER: UInt16 = 0x4C
    public static let KEY_SPACE: UInt16 = 0x31
    public static let KEY_TAB: UInt16 = 0x30
    public static let KEY_RETURN: UInt16 = 0x24
    public static let KEY_ESC: UInt16 = 0x35
    public static let KEY_FORWARD_DELETE: UInt16 = 0x75
    public static let KEY_LEFT: UInt16 = 0x7B
    public static let KEY_RIGHT: UInt16 = 0x7C
    public static let KEY_DOWN: UInt16 = 0x7D
    public static let KEY_UP: UInt16 = 0x7E
    public static let KEY_HOME: UInt16 = 0x73
    public static let KEY_END: UInt16 = 0x77
    public static let KEY_PAGE_UP: UInt16 = 0x74
    public static let KEY_PAGE_DOWN: UInt16 = 0x79
    
    /// All cursor movement key codes (arrow keys + Home/End/PageUp/PageDown)
    public static let cursorMovementKeys: Set<UInt16> = [
        KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP,
        KEY_HOME, KEY_END, KEY_PAGE_UP, KEY_PAGE_DOWN
    ]
    
    // MARK: - Processing Characters (from Engine.cpp)
    
    let processingChar: [[UInt16]] = [
        // Telex (0)
        [KEY_S, KEY_F, KEY_R, KEY_X, KEY_J, KEY_A, KEY_O, KEY_E, KEY_W, KEY_D, KEY_Z],
        // VNI (1)
        [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
    ]
    
    // MARK: - Break Codes
    
    let breakCode: [UInt16] = [
        KEY_ESC, KEY_TAB, KEY_ENTER, KEY_RETURN, KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP,
        KEY_COMMA, KEY_DOT, KEY_SLASH, KEY_SEMICOLON, KEY_QUOTE, KEY_BACK_SLASH,
        KEY_MINUS, KEY_EQUALS, KEY_BACKQUOTE
    ]
    
    let charKeyCode: [UInt16] = [
        KEY_BACKQUOTE, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0,
        KEY_MINUS, KEY_EQUALS, KEY_LEFT_BRACKET, KEY_RIGHT_BRACKET, KEY_BACK_SLASH,
        KEY_SEMICOLON, KEY_QUOTE, KEY_COMMA, KEY_DOT, KEY_SLASH
    ]
    
    // MARK: - Vowel Tables (from Vietnamese.cpp)
    
    // Characters that are ALWAYS blocked before standalone ơ/ư
    // These are vowels that can never precede a standalone bracket conversion
    public static let standaloneWbadAlways: [UInt16] = [KEY_E, KEY_Y]
    
    // Characters that are blocked before standalone ơ/ư UNLESS they are in customConsonants
    // When user enables custom consonants and includes these keys, they become valid
    public static let standaloneWbadConditional: [UInt16] = [KEY_W, KEY_F, KEY_J, KEY_Z, KEY_K]
    
    // Double W allowed (consonant combinations)
    let doubleWAllowed: [[UInt16]] = [
        [KEY_T, KEY_R], [KEY_T, KEY_H], [KEY_C, KEY_H], [KEY_N, KEY_H],
        [KEY_N, KEY_G], [KEY_K, KEY_H], [KEY_G, KEY_I], [KEY_P, KEY_H], [KEY_G, KEY_H]
    ]
    
    // MARK: - Consonant Tables
    
    // CONSONANT_ALLOW_MASK = 0x8000 - marks consonants that are only allowed when they are in vCustomConsonants
    // END_CONSONANT_MASK = 0x4000 - marks consonants for quick consonant feature
    public static let CONSONANT_ALLOW_MASK: UInt16 = 0x8000
    public static let END_CONSONANT_MASK: UInt16 = 0x4000
    
    let consonantTable: [[UInt16]] = [
        [KEY_N, KEY_G, KEY_H],
        [KEY_P, KEY_H],
        [KEY_T, KEY_H],
        [KEY_T, KEY_R],
        [KEY_G, KEY_I],
        [KEY_C, KEY_H],
        [KEY_N, KEY_H],
        [KEY_N, KEY_G],
        [KEY_K, KEY_H],
        [KEY_G, KEY_H],
        // Initial cluster 'kr' for ethnic-minority place names (e.g. Krông Ana,
        // Krông Búk, Krông Pắc). Not a standard Vietnamese onset.
        [KEY_K, KEY_R],
        [KEY_G],
        [KEY_C],
        [KEY_Q],
        [KEY_K],
        [KEY_T],
        [KEY_R],
        [KEY_H],
        [KEY_B],
        [KEY_M],
        [KEY_V],
        [KEY_N],
        [KEY_L],
        [KEY_X],
        [KEY_P],
        [KEY_S],
        [KEY_D],
        // Consonants allowed only when they are in vCustomConsonants
        [KEY_F | CONSONANT_ALLOW_MASK],
        [KEY_W | CONSONANT_ALLOW_MASK],
        [KEY_Z | CONSONANT_ALLOW_MASK],
        [KEY_J | CONSONANT_ALLOW_MASK],
        // Quick consonant entries
        [KEY_F | END_CONSONANT_MASK],
        [KEY_W | END_CONSONANT_MASK],
        [KEY_J | END_CONSONANT_MASK]
    ]
    
    let endConsonantTable: [[UInt16]] = [
        [KEY_T], [KEY_P], [KEY_C], [KEY_N], [KEY_M],
        // Literal final 'k' for ethnic-minority / Central-Highlands place names
        // (e.g. Đắk Lắk, Krông Búk, M'Đrắk). 'k' is not a standard Vietnamese final;
        // the tone-restriction (only sắc/nặng) and the circumflex guard in
        // checkSpelling() / handleMarkKey() keep it from over-accepting foreign words.
        [KEY_K],
        // Quick end consonant entries (g→ng, k→ch, h→nh)
        [KEY_G | VietnameseData.END_CONSONANT_MASK],
        [KEY_K | VietnameseData.END_CONSONANT_MASK],
        [KEY_H | VietnameseData.END_CONSONANT_MASK],
        [KEY_C, KEY_H], [KEY_N, KEY_H], [KEY_N, KEY_G]
    ]
    
    // MARK: - Vowel Combine Table (from Vietnamese.cpp _vowelCombine)
    // First element: 0 = cannot have end consonant, 1 = can have end consonant
    // Remaining elements: vowel keys with optional TONE_MASK (0x20000) or TONEW_MASK (0x40000)
    
    private static let VC_TONE_MASK: UInt32 = 0x20000
    private static let VC_TONEW_MASK: UInt32 = 0x40000
    
    // Use static computed property to avoid lazy var issues with static members
    public static let vowelCombineData: [UInt16: [[UInt32]]] = {
        let A = UInt32(KEY_A)
        let E = UInt32(KEY_E)
        let I = UInt32(KEY_I)
        let O = UInt32(KEY_O)
        let U = UInt32(KEY_U)
        let Y = UInt32(KEY_Y)
        let T = VC_TONE_MASK
        let W = VC_TONEW_MASK
        
        return [
            KEY_A: [
                [0, A, I],
                [0, A, O],
                [0, A, U],
                [0, A | T, U],
                [0, A, Y],
                [0, A | T, Y]
            ],
            KEY_E: [
                [0, E, O],
                [0, E | T, U]
            ],
            KEY_I: [
                [1, I, E | T, U],
                [0, I, A],
                [1, I, E | T],
                [0, I, U]
            ],
            KEY_O: [
                [0, O, A, I],
                [0, O, A, O],
                [0, O, A, Y],
                [0, O, E, O],
                [1, O, A],
                [1, O, A | W],
                [1, O, E],
                [0, O, I],
                [0, O | T, I],
                [0, O | W, I],
                [1, O, O],
                [1, O | T, O | T]
            ],
            KEY_U: [
                [0, U, Y, U],
                [1, U, Y, E | T],
                [0, U, Y, A],
                [0, U | W, O | W, U],
                [0, U | W, O | W, I],
                [0, U, O | T, I],
                [0, U, A | T, Y],
                [1, U, A, O],
                [1, U, A],
                [1, U, A | W],
                [1, U, A | T],
                [0, U | W, A],
                [1, U, E | T],
                [0, U, I],
                [0, U | W, I],
                [1, U, O],
                [1, U, O | T],
                [0, U, O | W],
                [1, U | W, O | W],
                [0, U | W, U],
                [1, U, Y]
            ],
            KEY_Y: [
                [0, Y, E | T, U],
                [1, Y, E | T]
            ]
        ]
    }()
    
    var vowelCombine: [UInt16: [[UInt32]]] {
        return VietnameseData.vowelCombineData
    }
    
    // MARK: - Vowel Tables (from Vietnamese.cpp _vowel)
    
    // Vowel combinations for each starting vowel key
    let vowelTable: [UInt16: [[UInt16]]] = [
        KEY_A: [
            [KEY_A, KEY_N, KEY_G], [KEY_A, KEY_G | 0x4000],
            [KEY_A, KEY_N],
            [KEY_A, KEY_M],
            [KEY_A, KEY_U],
            [KEY_A, KEY_Y],
            [KEY_A, KEY_T],
            [KEY_A, KEY_P],
            [KEY_A],
            [KEY_A, KEY_C]
        ],
        KEY_O: [
            [KEY_O, KEY_N, KEY_G], [KEY_O, KEY_G | 0x4000],
            [KEY_O, KEY_N],
            [KEY_O, KEY_M],
            [KEY_O, KEY_I],
            [KEY_O, KEY_C],
            [KEY_O, KEY_T],
            [KEY_O, KEY_P],
            [KEY_O]
        ],
        KEY_E: [
            [KEY_E, KEY_N, KEY_H], [KEY_E, KEY_H | 0x4000],
            [KEY_E, KEY_N, KEY_G], [KEY_E, KEY_G | 0x4000],
            [KEY_E, KEY_C, KEY_H], [KEY_E, KEY_K | 0x4000],
            [KEY_E, KEY_C],
            [KEY_E, KEY_T],
            [KEY_E, KEY_Y],
            [KEY_E, KEY_U],
            [KEY_E, KEY_P],
            [KEY_E, KEY_N],
            [KEY_E, KEY_M],
            [KEY_E]
        ],
        KEY_W: [
            [KEY_O, KEY_N],
            [KEY_U, KEY_O, KEY_N, KEY_G], [KEY_U, KEY_O, KEY_G | 0x4000],
            [KEY_U, KEY_O, KEY_N],
            [KEY_U, KEY_O, KEY_I],
            [KEY_U, KEY_O, KEY_C],
            [KEY_O, KEY_I],
            [KEY_O, KEY_P],
            [KEY_O, KEY_M],
            [KEY_O, KEY_A],
            [KEY_O, KEY_T],
            [KEY_U, KEY_N, KEY_G], [KEY_U, KEY_G | 0x4000],
            [KEY_A, KEY_N, KEY_G], [KEY_A, KEY_G | 0x4000],
            [KEY_U, KEY_N],
            [KEY_U, KEY_M],
            [KEY_U, KEY_C],
            [KEY_U, KEY_A],
            [KEY_U, KEY_I],
            [KEY_U, KEY_T],
            [KEY_U],
            [KEY_A, KEY_P],
            [KEY_A, KEY_T],
            [KEY_A, KEY_M],
            [KEY_A, KEY_N],
            [KEY_A],
            [KEY_A, KEY_C],
            [KEY_A, KEY_C, KEY_H], [KEY_A, KEY_K | 0x4000],
            [KEY_O],
            [KEY_U, KEY_U]
        ]
    ]
    
    // MARK: - Vowel For Mark Table (from Vietnamese.cpp _vowelForMark)
    
    let vowelForMarkTable: [UInt16: [[UInt16]]] = [
        KEY_A: [
            [KEY_A, KEY_N, KEY_G], [KEY_A, KEY_G | 0x4000],
            [KEY_A, KEY_N],
            [KEY_A, KEY_N, KEY_H], [KEY_A, KEY_H | 0x4000],
            [KEY_A, KEY_M],
            [KEY_A, KEY_U],
            [KEY_A, KEY_Y],
            [KEY_A, KEY_T],
            [KEY_A, KEY_P],
            [KEY_A],
            [KEY_A, KEY_C],
            [KEY_A, KEY_I],
            [KEY_A, KEY_O],
            [KEY_A, KEY_C, KEY_H], [KEY_A, KEY_K | 0x4000],
            // Literal final 'k' (ethnic place names: Đắk, Lắk, M'Đrắk). Allows a
            // tone typed AFTER the 'k' (e.g. "ddawks" → đắk) to find its vowel.
            [KEY_A, KEY_K]
        ],
        KEY_O: [
            [KEY_O, KEY_O, KEY_N, KEY_G], [KEY_O, KEY_O, KEY_G | 0x4000],
            [KEY_O, KEY_N, KEY_G], [KEY_O, KEY_G | 0x4000],
            [KEY_O, KEY_O, KEY_N],
            [KEY_O, KEY_O, KEY_C],
            [KEY_O, KEY_O],
            [KEY_O, KEY_N],
            [KEY_O, KEY_M],
            [KEY_O, KEY_I],
            [KEY_O, KEY_C],
            [KEY_O, KEY_T],
            [KEY_O, KEY_P],
            [KEY_O]
        ],
        KEY_E: [
            [KEY_E, KEY_N, KEY_H], [KEY_E, KEY_H | 0x4000],
            [KEY_E, KEY_N, KEY_G], [KEY_E, KEY_G | 0x4000],
            [KEY_E, KEY_C, KEY_H], [KEY_E, KEY_K | 0x4000],
            [KEY_E, KEY_C],
            [KEY_E, KEY_T],
            [KEY_E, KEY_Y],
            [KEY_E, KEY_U],
            [KEY_E, KEY_P],
            [KEY_E, KEY_N],
            [KEY_E, KEY_M],
            [KEY_E]
        ],
        KEY_I: [
            [KEY_I, KEY_N, KEY_H], [KEY_I, KEY_H | 0x4000],
            [KEY_I, KEY_C, KEY_H], [KEY_I, KEY_K | 0x4000],
            [KEY_I, KEY_N],
            [KEY_I, KEY_T],
            [KEY_I, KEY_U],
            [KEY_I, KEY_U, KEY_P],
            [KEY_I, KEY_M],
            [KEY_I, KEY_P],
            [KEY_I, KEY_A],
            [KEY_I, KEY_C],
            [KEY_I]
        ],
        KEY_U: [
            [KEY_U, KEY_N, KEY_G], [KEY_U, KEY_G | 0x4000],
            [KEY_U, KEY_I],
            [KEY_U, KEY_O],
            [KEY_U, KEY_Y],
            [KEY_U, KEY_Y, KEY_N],
            [KEY_U, KEY_Y, KEY_T],
            [KEY_U, KEY_Y, KEY_P],
            [KEY_U, KEY_Y, KEY_N, KEY_H], [KEY_U, KEY_Y, KEY_H | 0x4000],
            [KEY_U, KEY_T],
            [KEY_U, KEY_U],
            [KEY_U, KEY_A],
            [KEY_U, KEY_C],
            [KEY_U, KEY_N],
            [KEY_U, KEY_M],
            [KEY_U, KEY_P],
            // Literal final 'k' (ethnic place names: Búk in Krông Búk).
            [KEY_U, KEY_K],
            [KEY_U]
        ],
        KEY_Y: [
            [KEY_Y]
        ]
    ]
    
    // MARK: - Consonant D Table (from Vietnamese.cpp _consonantD)
    
    let consonantDTable: [[UInt16]] = [
        [KEY_D, KEY_E, KEY_N, KEY_H], [KEY_D, KEY_E, KEY_H | 0x4000],
        [KEY_D, KEY_E, KEY_N, KEY_G], [KEY_D, KEY_E, KEY_G | 0x4000],
        [KEY_D, KEY_E, KEY_C, KEY_H], [KEY_D, KEY_E, KEY_K | 0x4000],
        [KEY_D, KEY_E, KEY_N],
        [KEY_D, KEY_E, KEY_C],
        [KEY_D, KEY_E, KEY_M],
        [KEY_D, KEY_E],
        [KEY_D, KEY_E, KEY_T],
        [KEY_D, KEY_E, KEY_U],
        [KEY_D, KEY_E, KEY_O],
        [KEY_D, KEY_E, KEY_P],
        [KEY_D, KEY_U, KEY_N, KEY_G], [KEY_D, KEY_U, KEY_G | 0x4000],
        [KEY_D, KEY_U, KEY_N],
        [KEY_D, KEY_U, KEY_M],
        [KEY_D, KEY_U, KEY_C],
        [KEY_D, KEY_U, KEY_O],
        [KEY_D, KEY_U, KEY_A],
        [KEY_D, KEY_U, KEY_O, KEY_I],
        [KEY_D, KEY_U, KEY_O, KEY_C],
        [KEY_D, KEY_U, KEY_O, KEY_N],
        [KEY_D, KEY_U, KEY_O, KEY_N, KEY_G], [KEY_D, KEY_U, KEY_O, KEY_G | 0x4000],
        [KEY_D, KEY_U],
        [KEY_D, KEY_U, KEY_P],
        [KEY_D, KEY_U, KEY_T],
        [KEY_D, KEY_U, KEY_I],
        [KEY_D, KEY_I, KEY_C, KEY_H], [KEY_D, KEY_I, KEY_K | 0x4000],
        [KEY_D, KEY_I, KEY_C],
        [KEY_D, KEY_I, KEY_N, KEY_H], [KEY_D, KEY_I, KEY_H | 0x4000],
        [KEY_D, KEY_I, KEY_N],
        [KEY_D, KEY_I],
        [KEY_D, KEY_I, KEY_A],
        [KEY_D, KEY_I, KEY_E],
        [KEY_D, KEY_I, KEY_E, KEY_C],
        [KEY_D, KEY_I, KEY_E, KEY_U],
        [KEY_D, KEY_I, KEY_E, KEY_N],
        [KEY_D, KEY_I, KEY_E, KEY_M],
        [KEY_D, KEY_I, KEY_E, KEY_P],
        [KEY_D, KEY_I, KEY_T],
        [KEY_D, KEY_O],
        [KEY_D, KEY_O, KEY_A],
        [KEY_D, KEY_O, KEY_A, KEY_N],
        [KEY_D, KEY_O, KEY_A, KEY_N, KEY_G], [KEY_D, KEY_O, KEY_A, KEY_G | 0x4000],
        [KEY_D, KEY_O, KEY_A, KEY_N, KEY_H], [KEY_D, KEY_O, KEY_A, KEY_H | 0x4000],
        [KEY_D, KEY_O, KEY_A, KEY_M],
        [KEY_D, KEY_O, KEY_E],
        [KEY_D, KEY_O, KEY_I],
        [KEY_D, KEY_O, KEY_P],
        [KEY_D, KEY_O, KEY_C],
        [KEY_D, KEY_O, KEY_N],
        [KEY_D, KEY_O, KEY_N, KEY_G], [KEY_D, KEY_O, KEY_G | 0x4000],
        [KEY_D, KEY_O, KEY_M],
        [KEY_D, KEY_O, KEY_T],
        [KEY_D, KEY_A],
        [KEY_D, KEY_A, KEY_T],
        [KEY_D, KEY_A, KEY_Y],
        [KEY_D, KEY_A, KEY_U],
        [KEY_D, KEY_A, KEY_I],
        [KEY_D, KEY_A, KEY_O],
        [KEY_D, KEY_A, KEY_P],
        [KEY_D, KEY_A, KEY_C],
        [KEY_D, KEY_A, KEY_C, KEY_H], [KEY_D, KEY_A, KEY_K | 0x4000],
        [KEY_D, KEY_A, KEY_N],
        [KEY_D, KEY_A, KEY_N, KEY_H], [KEY_D, KEY_A, KEY_H | 0x4000],
        [KEY_D, KEY_A, KEY_N, KEY_G], [KEY_D, KEY_A, KEY_G | 0x4000],
        [KEY_D, KEY_A, KEY_M],
        [KEY_D]
    ]
    
    // MARK: - Code Tables (from Vietnamese.cpp _codeTable)
    
    // Code table structure: [keyCode: [CAPS_CHAR, NORMAL_CHAR, CAPS_W_CHAR, NORMAL_W_CHAR, ...marks]]
    // For marks: [Sắc_CAPS, Sắc_normal, Huyền_CAPS, Huyền_normal, Hỏi_CAPS, Hỏi_normal, Ngã_CAPS, Ngã_normal, Nặng_CAPS, Nặng_normal]
    
    // Unicode Code Table (index 0)
    let unicodeCodeTable: [UInt32: [UInt32]] = [
        // KEY_A: Â, â, Ă, ă, Á, á, À, à, Ả, ả, Ã, ã, Ạ, ạ
        0x20000 | UInt32(KEY_A): [0x00C2, 0x00E2, 0x0102, 0x0103, 0x00C1, 0x00E1, 0x00C0, 0x00E0, 0x1EA2, 0x1EA3, 0x00C3, 0x00E3, 0x1EA0, 0x1EA1],
        // KEY_O: Ô, ô, Ơ, ơ, Ó, ó, Ò, ò, Ỏ, ỏ, Õ, õ, Ọ, ọ
        0x20000 | UInt32(KEY_O): [0x00D4, 0x00F4, 0x01A0, 0x01A1, 0x00D3, 0x00F3, 0x00D2, 0x00F2, 0x1ECE, 0x1ECF, 0x00D5, 0x00F5, 0x1ECC, 0x1ECD],
        // KEY_U: (no ^), Ư, ư, Ú, ú, Ù, ù, Ủ, ủ, Ũ, ũ, Ụ, ụ
        0x40000 | UInt32(KEY_U): [0x0000, 0x0000, 0x01AF, 0x01B0, 0x00DA, 0x00FA, 0x00D9, 0x00F9, 0x1EE6, 0x1EE7, 0x0168, 0x0169, 0x1EE4, 0x1EE5],
        // KEY_E: Ê, ê, (no ˘), É, é, È, è, Ẻ, ẻ, Ẽ, ẽ, Ẹ, ẹ
        0x20000 | UInt32(KEY_E): [0x00CA, 0x00EA, 0x0000, 0x0000, 0x00C9, 0x00E9, 0x00C8, 0x00E8, 0x1EBA, 0x1EBB, 0x1EBC, 0x1EBD, 0x1EB8, 0x1EB9],
        // KEY_D: Đ, đ
        0x20000 | UInt32(KEY_D): [0x0110, 0x0111],
        // KEY_A with ^: Ấ, ấ, Ầ, ầ, Ẩ, ẩ, Ẫ, ẫ, Ậ, ậ
        (0x20000 | 0x80000) | UInt32(KEY_A): [0x1EA4, 0x1EA5, 0x1EA6, 0x1EA7, 0x1EA8, 0x1EA9, 0x1EAA, 0x1EAB, 0x1EAC, 0x1EAD],
        // KEY_A with ˘: Ắ, ắ, Ằ, ằ, Ẳ, ẳ, Ẵ, ẵ, Ặ, ặ
        (0x40000 | 0x80000) | UInt32(KEY_A): [0x1EAE, 0x1EAF, 0x1EB0, 0x1EB1, 0x1EB2, 0x1EB3, 0x1EB4, 0x1EB5, 0x1EB6, 0x1EB7],
        // KEY_O with ^: Ố, ố, Ồ, ồ, Ổ, ổ, Ỗ, ỗ, Ộ, ộ
        (0x20000 | 0x80000) | UInt32(KEY_O): [0x1ED0, 0x1ED1, 0x1ED2, 0x1ED3, 0x1ED4, 0x1ED5, 0x1ED6, 0x1ED7, 0x1ED8, 0x1ED9],
        // KEY_O with horn: Ớ, ớ, Ờ, ờ, Ở, ở, Ỡ, ỡ, Ợ, ợ
        (0x40000 | 0x80000) | UInt32(KEY_O): [0x1EDA, 0x1EDB, 0x1EDC, 0x1EDD, 0x1EDE, 0x1EDF, 0x1EE0, 0x1EE1, 0x1EE2, 0x1EE3],
        // KEY_U with horn: Ứ, ứ, Ừ, ừ, Ử, ử, Ữ, ữ, Ự, ự
        (0x40000 | 0x80000) | UInt32(KEY_U): [0x1EE8, 0x1EE9, 0x1EEA, 0x1EEB, 0x1EEC, 0x1EED, 0x1EEE, 0x1EEF, 0x1EF0, 0x1EF1],
        // KEY_E with ^: Ế, ế, Ề, ề, Ể, ể, Ễ, ễ, Ệ, ệ
        (0x20000 | 0x80000) | UInt32(KEY_E): [0x1EBE, 0x1EBF, 0x1EC0, 0x1EC1, 0x1EC2, 0x1EC3, 0x1EC4, 0x1EC5, 0x1EC6, 0x1EC7],
        // KEY_I: Í, í, Ì, ì, Ỉ, ỉ, Ĩ, ĩ, Ị, ị
        UInt32(KEY_I): [0x00CD, 0x00ED, 0x00CC, 0x00EC, 0x1EC8, 0x1EC9, 0x0128, 0x0129, 0x1ECA, 0x1ECB],
        // KEY_Y: Ý, ý, Ỳ, ỳ, Ỷ, ỷ, Ỹ, ỹ, Ỵ, ỵ
        UInt32(KEY_Y): [0x00DD, 0x00FD, 0x1EF2, 0x1EF3, 0x1EF6, 0x1EF7, 0x1EF8, 0x1EF9, 0x1EF4, 0x1EF5],

        // Plain vowels with marks (no circumflex/horn) - for "co" -> "có", "ca" -> "cá", etc.
        // KEY_A plain with marks: Á, á, À, à, Ả, ả, Ã, ã, Ạ, ạ
        0x80000 | UInt32(KEY_A): [0x00C1, 0x00E1, 0x00C0, 0x00E0, 0x1EA2, 0x1EA3, 0x00C3, 0x00E3, 0x1EA0, 0x1EA1],
        // KEY_O plain with marks: Ó, ó, Ò, ò, Ỏ, ỏ, Õ, õ, Ọ, ọ
        0x80000 | UInt32(KEY_O): [0x00D3, 0x00F3, 0x00D2, 0x00F2, 0x1ECE, 0x1ECF, 0x00D5, 0x00F5, 0x1ECC, 0x1ECD],
        // KEY_U plain with marks: Ú, ú, Ù, ù, Ủ, ủ, Ũ, ũ, Ụ, ụ
        0x80000 | UInt32(KEY_U): [0x00DA, 0x00FA, 0x00D9, 0x00F9, 0x1EE6, 0x1EE7, 0x0168, 0x0169, 0x1EE4, 0x1EE5],
        // KEY_E plain with marks: É, é, È, è, Ẻ, ẻ, Ẽ, ẽ, Ẹ, ẹ
        0x80000 | UInt32(KEY_E): [0x00C9, 0x00E9, 0x00C8, 0x00E8, 0x1EBA, 0x1EBB, 0x1EBC, 0x1EBD, 0x1EB8, 0x1EB9],
        // KEY_I plain with marks: Í, í, Ì, ì, Ỉ, ỉ, Ĩ, ĩ, Ị, ị
        0x80000 | UInt32(KEY_I): [0x00CD, 0x00ED, 0x00CC, 0x00EC, 0x1EC8, 0x1EC9, 0x0128, 0x0129, 0x1ECA, 0x1ECB],
        // KEY_Y plain with marks: Ý, ý, Ỳ, ỳ, Ỷ, ỷ, Ỹ, ỹ, Ỵ, ỵ
        0x80000 | UInt32(KEY_Y): [0x00DD, 0x00FD, 0x1EF2, 0x1EF3, 0x1EF6, 0x1EF7, 0x1EF8, 0x1EF9, 0x1EF4, 0x1EF5]
    ]

    // MARK: - Helper Functions
    

    // MARK: - Character ↔ KeyCode Mapping (Single Source of Truth)
    
    /// Canonical mapping: lowercase/unshifted Character → macOS keyCode
    /// This is the SINGLE SOURCE OF TRUTH for all character↔keyCode conversions.
    /// KeyCodeToCharacter and other modules should delegate to this.
    public static let characterToKeyCodeMap: [Character: UInt16] = [
        // Letters (A-Z)
        "a": KEY_A, "b": KEY_B, "c": KEY_C, "d": KEY_D, "e": KEY_E,
        "f": KEY_F, "g": KEY_G, "h": KEY_H, "i": KEY_I, "j": KEY_J,
        "k": KEY_K, "l": KEY_L, "m": KEY_M, "n": KEY_N, "o": KEY_O,
        "p": KEY_P, "q": KEY_Q, "r": KEY_R, "s": KEY_S, "t": KEY_T,
        "u": KEY_U, "v": KEY_V, "w": KEY_W, "x": KEY_X, "y": KEY_Y,
        "z": KEY_Z,
        // Numbers (0-9)
        "1": KEY_1, "2": KEY_2, "3": KEY_3, "4": KEY_4, "5": KEY_5,
        "6": KEY_6, "7": KEY_7, "8": KEY_8, "9": KEY_9, "0": KEY_0,
        // Special characters (unshifted)
        "`": KEY_BACKQUOTE, "-": KEY_MINUS, "=": KEY_EQUALS,
        "[": KEY_LEFT_BRACKET, "]": KEY_RIGHT_BRACKET, "\\": KEY_BACK_SLASH,
        ";": KEY_SEMICOLON, "'": KEY_QUOTE, ",": KEY_COMMA,
        ".": KEY_DOT, "/": KEY_SLASH, " ": KEY_SPACE
    ]
    
    /// Canonical reverse mapping: macOS keyCode → lowercase/unshifted Character
    /// Auto-generated from characterToKeyCodeMap to guarantee consistency.
    public static let keyCodeToCharacterMap: [UInt16: Character] = {
        var reversed: [UInt16: Character] = [:]
        for (char, code) in characterToKeyCodeMap {
            reversed[code] = char
        }
        return reversed
    }()
    
    /// Letters-only subset: macOS keyCode → lowercase letter (A-Z only)
    /// Useful for callers that only need letter keys (e.g., macro key building, status bar).
    public static let keyCodeToLetterMap: [UInt16: Character] = {
        return keyCodeToCharacterMap.filter { $0.value.isLetter }
    }()
    
    // MARK: - Character ↔ KeyCode Conversion Helpers
    
    /// Convert a Character to its corresponding macOS keyCode
    /// Handles both lowercase and uppercase input (normalizes to lowercase).
    public static func keyCode(for char: Character) -> UInt16? {
        let lowerChar = char.lowercased().first ?? char
        return characterToKeyCodeMap[lowerChar]
    }
    
    /// Convert a macOS keyCode to its corresponding lowercase Character
    public static func char(for keyCode: UInt16) -> Character? {
        return keyCodeToCharacterMap[keyCode]
    }
    
    /// Parse a comma-separated string of consonant characters into a Set of keyCodes
    /// Example: "Z,F,W,J,K" → Set containing KEY_Z, KEY_F, KEY_W, KEY_J, KEY_K
    public static func parseCustomConsonants(_ str: String) -> Set<UInt16> {
        guard !str.isEmpty else { return [] }
        var result = Set<UInt16>()
        for part in str.split(separator: ",") {
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            if let char = trimmed.first, let code = keyCode(for: char) {
                result.insert(code)
            }
        }
        return result
    }

    func isConsonant(_ keyCode: UInt16) -> Bool {
        return !(keyCode == VietnameseData.KEY_A || keyCode == VietnameseData.KEY_E ||
                 keyCode == VietnameseData.KEY_U || keyCode == VietnameseData.KEY_Y ||
                 keyCode == VietnameseData.KEY_I || keyCode == VietnameseData.KEY_O)
    }
    
    func isNumberKey(_ keyCode: UInt16) -> Bool {
        return keyCode == VietnameseData.KEY_1 || keyCode == VietnameseData.KEY_2 ||
               keyCode == VietnameseData.KEY_3 || keyCode == VietnameseData.KEY_4 ||
               keyCode == VietnameseData.KEY_5 || keyCode == VietnameseData.KEY_6 ||
               keyCode == VietnameseData.KEY_7 || keyCode == VietnameseData.KEY_8 ||
               keyCode == VietnameseData.KEY_9 || keyCode == VietnameseData.KEY_0
    }

    /// Check if keyCode is a Vietnamese vowel (a, e, i, o, u, y)
    func isVowelKey(_ keyCode: UInt16) -> Bool {
        return keyCode == VietnameseData.KEY_A || keyCode == VietnameseData.KEY_E ||
               keyCode == VietnameseData.KEY_I || keyCode == VietnameseData.KEY_O ||
               keyCode == VietnameseData.KEY_U || keyCode == VietnameseData.KEY_Y
    }

    func isLetter(_ keyCode: UInt16) -> Bool {
        return keyCode == VietnameseData.KEY_A || keyCode == VietnameseData.KEY_B ||
               keyCode == VietnameseData.KEY_C || keyCode == VietnameseData.KEY_D ||
               keyCode == VietnameseData.KEY_E || keyCode == VietnameseData.KEY_F ||
               keyCode == VietnameseData.KEY_G || keyCode == VietnameseData.KEY_H ||
               keyCode == VietnameseData.KEY_I || keyCode == VietnameseData.KEY_J ||
               keyCode == VietnameseData.KEY_K || keyCode == VietnameseData.KEY_L ||
               keyCode == VietnameseData.KEY_M || keyCode == VietnameseData.KEY_N ||
               keyCode == VietnameseData.KEY_O || keyCode == VietnameseData.KEY_P ||
               keyCode == VietnameseData.KEY_Q || keyCode == VietnameseData.KEY_R ||
               keyCode == VietnameseData.KEY_S || keyCode == VietnameseData.KEY_T ||
               keyCode == VietnameseData.KEY_U || keyCode == VietnameseData.KEY_V ||
               keyCode == VietnameseData.KEY_W || keyCode == VietnameseData.KEY_X ||
               keyCode == VietnameseData.KEY_Y || keyCode == VietnameseData.KEY_Z
    }
    
    /// Get Unicode character for a key with tone/mark
    func getUnicodeChar(keyCode: UInt16, hasTone: Bool, hasToneW: Bool, mark: UInt32, isCaps: Bool) -> UInt32 {
        // Build lookup key
        var lookupKey = UInt32(keyCode)
        if hasTone {
            lookupKey |= 0x20000  // TONE_MASK
        }
        if hasToneW {
            lookupKey |= 0x40000  // TONEW_MASK
        }
        if mark != 0 {
            lookupKey |= 0x80000  // Has mark flag
        }
        
        // Look up in code table
        if let charArray = unicodeCodeTable[lookupKey] {
            // Determine index based on mark and caps
            var charIndex = isCaps ? 0 : 1
            
            // If has mark, adjust index
            if mark != 0 {
                // Mark indices: Sắc=0, Huyền=2, Hỏi=4, Ngã=6, Nặng=8
                let markIndex: Int
                switch mark {
                case VNEngine.MARK1_MASK:  // Sắc
                    markIndex = 0
                case VNEngine.MARK2_MASK:  // Huyền
                    markIndex = 2
                case VNEngine.MARK3_MASK:  // Hỏi
                    markIndex = 4
                case VNEngine.MARK4_MASK:  // Ngã
                    markIndex = 6
                case VNEngine.MARK5_MASK:  // Nặng
                    markIndex = 8
                default:
                    markIndex = 0
                }
                charIndex = markIndex + (isCaps ? 0 : 1)
            } else if hasTone || hasToneW {
                // For tone without mark, use index 0/1 for base, 2/3 for W
                if hasToneW && !hasTone {
                    charIndex = isCaps ? 2 : 3
                }
            }
            
            if charIndex < charArray.count {
                return charArray[charIndex]
            }
        }
        
        // Fallback: return ASCII character
        if isCaps {
            // Convert to uppercase ASCII
            if keyCode >= VietnameseData.KEY_A && keyCode <= VietnameseData.KEY_Z {
                return UInt32(Character("A").asciiValue!) + UInt32(keyCode)
            }
        }
        
        // Return lowercase or original
        return UInt32(keyCode) + 0x61  // 'a' = 0x61
    }
}
