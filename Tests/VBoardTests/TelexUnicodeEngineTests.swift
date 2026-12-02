//
//  TelexUnicodeEngineTests.swift
//  VBoardTests
//
//  Core Telex + Unicode regression tests (runs via Swift Testing on CLT)
//

import Foundation
import Testing
@testable import VBoardCore

private final class ScreenSimulator {
    let engine = VNEngine()
    let inputMethod: InputMethod
    var screen = ""

    init(
        inputMethod: InputMethod = .telex,
        modernStyle: Bool = true,
        restoreIfWrongSpelling: Bool = true
    ) {
        self.inputMethod = inputMethod
        engine.updateSettings(VNEngine.EngineSettings(
            inputMethod: inputMethod,
            modernStyle: modernStyle,
            restoreIfWrongSpelling: restoreIfWrongSpelling
        ))
    }

    func type(_ input: String) -> String {
        for char in input {
            if char == "\u{08}" {
                _ = engine.processKey(character: "\u{08}", keyCode: VietnameseData.KEY_DELETE, isUppercase: false)
                if !screen.isEmpty { screen.removeLast() }
                continue
            }
            if VNEngine.isWordBreak(character: char) {
                let result = engine.processWordBreak(character: char)
                if result.shouldConsume {
                    apply(result)
                } else {
                    screen.append(char)
                }
                continue
            }
            guard VNEngine.isVietnameseSpecialKey(character: char, inputMethod: inputMethod),
                  let keyCode = KeyCodeToCharacter.keyCode(forCharacter: char) else {
                engine.reset()
                screen.append(char)
                continue
            }
            let result = engine.processKey(
                character: char,
                keyCode: keyCode,
                isUppercase: char.isUppercase
            )
            if result.shouldConsume {
                apply(result)
            } else {
                screen.append(char)
            }
        }
        return screen
    }

    func undo() -> Bool {
        guard engine.canUndoTyping() else { return false }
        let result = engine.undoTyping()
        guard result.shouldConsume else { return false }
        apply(result)
        return true
    }

    private func apply(_ result: VNEngine.ProcessResult) {
        let bs = min(result.backspaceCount, screen.count)
        if bs > 0 {
            screen.removeLast(bs)
        }
        for ch in result.newCharacters {
            screen.append(ch.unicode)
        }
    }
}

@Suite("Telex & Unicode Core")
struct TelexUnicodeEngineTests {

    @Test("Basic Telex diacritics and tones")
    func basicTelexTyping() {
        let cases: [(String, String)] = [
            ("tieengs ", "tiếng "),
            ("Vieejt Nam ", "Việt Nam "),
            ("dduwowngf ", "đường "),
            ("nguwowif ", "người "),
            ("khuya ", "khuya "),
            ("tuw[ng ", "tương "),
            ("bawnf ", "bằn "),
            ("DDi ", "Đi "),
            ("xin chaof thees giowis ", "xin chào thế giới "),
            ("hojc sinh ", "học sinh "),
            ("cuxng ", "cũng "),
            ("nguyeenx ", "nguyễn "),
            ("thuyr ", "thuỷ ")
        ]
        for (input, expected) in cases {
            let sim = ScreenSimulator(modernStyle: true)
            #expect(sim.type(input) == expected, "Input '\(input)' expected '\(expected)'")
        }
    }

    @Test("Modern vs classic tone placement (oà/uý vs òa/úy)")
    func modernVsClassicTone() {
        let modern = ScreenSimulator(modernStyle: true)
        #expect(modern.type("hoaf ") == "hoà ")

        let modern2 = ScreenSimulator(modernStyle: true)
        #expect(modern2.type("tuys ") == "tuý ")

        let classic = ScreenSimulator(modernStyle: false)
        #expect(classic.type("hoaf ") == "hòa ")

        let classic2 = ScreenSimulator(modernStyle: false)
        #expect(classic2.type("tuys ") == "túy ")
    }

    @Test("Remove tone with z and double-key undo")
    func toneRemovalAndDoubleKeyUndo() {
        let simZ = ScreenSimulator()
        #expect(simZ.type("tieengsz ") == "tiêng ")

        let simDoubleS = ScreenSimulator()
        #expect(simDoubleS.type("ass ") == "as ")

        let simDoubleA = ScreenSimulator()
        #expect(simDoubleA.type("aaa ") == "aa ")

        let simDoubleD = ScreenSimulator()
        #expect(simDoubleD.type("ddd ") == "dd ")
    }

    @Test("Standalone bracket keys produce ơ and ư")
    func telexBrackets() {
        let sim1 = ScreenSimulator()
        #expect(sim1.type("[ ") == "ơ ")

        let sim2 = ScreenSimulator()
        #expect(sim2.type("] ") == "ư ")

        let sim3 = ScreenSimulator()
        #expect(sim3.type("w ") == "ư ")
    }

    @Test("English words auto-restore when spelling check is on")
    func englishWordRestore() {
        let words = [
            "windows ", "software ", "browser ", "server ", "version ",
            "github ", "swift ", "import ", "export ", "start ", "sort ", "left ", "soft "
        ]
        for word in words {
            let sim = ScreenSimulator(modernStyle: true, restoreIfWrongSpelling: true)
            #expect(sim.type(word) == word, "English word '\(word)' should restore cleanly")
        }

        // Valid Vietnamese stop-coda words with sắc/nặng must NOT be restored
        let validVN: [(String, String)] = [
            ("Vieejt ", "Việt "),
            ("dduwowjc ", "được "),
            ("truwowcs ", "trước "),
            ("sachs ", "sách "),
            ("sachj ", "sạch "),
            ("beeps ", "bếp "),
            ("hojc ", "học "),
            ("toots ", "tốt ")
        ]
        for (input, expected) in validVN {
            let sim = ScreenSimulator(modernStyle: true, restoreIfWrongSpelling: true)
            #expect(sim.type(input) == expected, "Vietnamese '\(input)' must stay '\(expected)'")
        }
    }

    @Test("Esc undoTyping restores raw keystrokes")
    func escUndoTyping() {
        let sim = ScreenSimulator()
        #expect(sim.type("tieengs") == "tiếng")
        #expect(sim.undo() == true)
        #expect(sim.screen == "tieengs")
    }

    @Test("Backspace into previous word restores buffer and allows editing")
    func backspaceHistoryRestore() {
        let sim = ScreenSimulator()
        _ = sim.type("tieeng ")
        #expect(sim.screen == "tiêng ")
        // Backspace space + add tone 's' -> tiếng
        _ = sim.type("\u{08}s ")
        #expect(sim.screen == "tiếng ")
    }

    @Test("Digits are literal (VNI disabled)")
    func digitsStayLiteral() {
        let sim = ScreenSimulator()
        #expect(sim.type("a1 e6 o7 u8 d9 ") == "a1 e6 o7 u8 d9 ")
    }

    @Test("Preferences persistence & Hotkey display")
    func preferencesAndHotkey() {
        let suiteName = "VBoardTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PreferencesStore(defaults: defaults)
        var prefs = Preferences()
        prefs.inputMethod = .vni
        prefs.toggleHotkey = Hotkey(keyCode: 0x31, modifiers: [.control])
        prefs.modernStyle = false
        prefs.excludedApps = [ExcludedApp(bundleIdentifier: "com.apple.Terminal", appName: "Terminal")]
        store.save(prefs)

        let loaded = store.load()
        #expect(loaded == prefs)
        #expect(loaded.inputMethod == .vni)
        #expect(loaded.toggleHotkey.displayString == "⌃Space")
        #expect(Hotkey(keyCode: 0, modifiers: [.control, .shift], isModifierOnly: true).displayString == "⌃⇧")
        #expect(Hotkey(keyCode: 0, modifiers: [.function], isModifierOnly: true).displayString == "Fn")

        // Backward compatibility: legacy JSON without inputMethod defaults to .telex
        let legacyJSON = #"{"vietnameseEnabled":true,"modernStyle":false}"#.data(using: .utf8)!
        let legacyLoaded = try! JSONDecoder().decode(Preferences.self, from: legacyJSON)
        #expect(legacyLoaded.inputMethod == .telex)
        #expect(legacyLoaded.modernStyle == false)
    }

    @Test("Basic VNI diacritics and tones")
    func basicVNITyping() {
        let cases: [(String, String)] = [
            ("tie61ng ", "tiếng "),
            ("Vie65t Nam ", "Việt Nam "),
            ("d9u7o7ng2 ", "đường "),
            ("ngu7o7i2 ", "người "),
            ("khuya ", "khuya "),
            ("tu7o7ng ", "tương "),
            ("ba8n2 ", "bằn "),
            ("D9i ", "Đi "),
            ("xin chao2 the61 gio7i1 ", "xin chào thế giới "),
            ("ho5c sinh ", "học sinh "),
            ("cu4ng ", "cũng "),
            ("nguye64n ", "nguyễn "),
            ("thuy3 ", "thuỷ ")
        ]
        for (input, expected) in cases {
            let sim = ScreenSimulator(inputMethod: .vni, modernStyle: true)
            #expect(sim.type(input) == expected, "VNI input '\(input)' expected '\(expected)'")
        }
    }

    @Test("VNI modern vs classic tone placement and brackets literal")
    func vniToneAndBrackets() {
        let modern = ScreenSimulator(inputMethod: .vni, modernStyle: true)
        #expect(modern.type("hoa2 ") == "hoà ")

        let modern2 = ScreenSimulator(inputMethod: .vni, modernStyle: true)
        #expect(modern2.type("tuy1 ") == "tuý ")

        let classic = ScreenSimulator(inputMethod: .vni, modernStyle: false)
        #expect(classic.type("hoa2 ") == "hòa ")

        let classic2 = ScreenSimulator(inputMethod: .vni, modernStyle: false)
        #expect(classic2.type("tuy1 ") == "túy ")

        let brackets = ScreenSimulator(inputMethod: .vni)
        #expect(brackets.type("[a] ") == "[a] ")
    }

    @Test("VNI tone removal with 0, double-digit undo, and English restore")
    func vniUndoAndEnglishRestore() {
        let simZero = ScreenSimulator(inputMethod: .vni)
        #expect(simZero.type("tie61ng0 ") == "tiêng ")

        let simDouble1 = ScreenSimulator(inputMethod: .vni)
        #expect(simDouble1.type("a11 ") == "a1 ")

        let simDouble9 = ScreenSimulator(inputMethod: .vni)
        #expect(simDouble9.type("d99 ") == "d9 ")

        let simEnglish = ScreenSimulator(inputMethod: .vni, restoreIfWrongSpelling: true)
        #expect(simEnglish.type("windows software swift ") == "windows software swift ")

        let simEscUndo = ScreenSimulator(inputMethod: .vni)
        #expect(simEscUndo.type("tie61ng") == "tiếng")
        #expect(simEscUndo.undo() == true)
        #expect(simEscUndo.screen == "tie61ng")

        let simEscUndoW = ScreenSimulator(inputMethod: .vni)
        #expect(simEscUndoW.type("ngu7o7i2") == "người")
        #expect(simEscUndoW.undo() == true)
        #expect(simEscUndoW.screen == "ngu7o7i2")

        let simEscUndoA8 = ScreenSimulator(inputMethod: .vni)
        #expect(simEscUndoA8.type("ba8n2") == "bằn")
        #expect(simEscUndoA8.undo() == true)
        #expect(simEscUndoA8.screen == "ba8n2")
    }
}
