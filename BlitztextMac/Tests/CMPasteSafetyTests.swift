import XCTest

// [CM-CUSTOM F8] KI-Text darf in einem Terminal keinen Befehl auslösen.
final class CMPasteSafetyTests: XCTestCase {
    // MARK: - Text

    func testRemovesControlCharactersFromEveryText() {
        XCTAssertEqual(CMPasteSafety.cleaned("a\u{1B}[201~b"), "a[201~b")
        XCTAssertEqual(CMPasteSafety.cleaned("a\u{00}\u{03}\u{04}\u{07}\u{08}\u{7F}\u{9B}\u{90}b"), "ab")
    }

    func testKeepsLineBreaksTabsAndEmojis() {
        let text = "Hallo Jana,\n\n\t- Punkt eins \u{1F469}\u{1F3FB}\u{200D}\u{1F4BB}\n\t- Gr\u{00FC}\u{00DF}e \u{2764}\u{FE0F}"
        XCTAssertEqual(CMPasteSafety.cleaned(text), text)
    }

    func testEveryKindOfLineBreakBecomesALineFeed() {
        XCTAssertEqual(CMPasteSafety.cleaned("a\rb\r\nc\u{0B}d\u{0C}e\u{85}f\r\r\ng\n\nh"), "a\nb\nc\nd\ne\nf\n\ng\n\nh")
    }

    func testTerminalTextIsOneLine() {
        XCTAssertEqual(CMPasteSafety.oneLine("echo eins\n#"), "echo eins #")
        XCTAssertEqual(CMPasteSafety.oneLine("a\r\n\r\n\tb\u{2028}c\u{2029}d\n"), "a b c d ")
        XCTAssertEqual(CMPasteSafety.oneLine("Nur eine Zeile."), "Nur eine Zeile.")
    }

    /// Ein kombinierendes Zeichen verschmilzt mit dem Tabulator oder Umbruch davor zu einem
    /// `Character`; ein Vergleich ganzer Zeichen übersieht ihn dann.
    func testCombiningMarksHideNoTabOrLineBreak() {
        let marks = ["\u{0301}", "\u{FE0F}", "\u{20E3}", "\u{1F3FB}", "\u{E0020}", "\u{200D}"]
        let breaks = ["\t", "\n", "\r", "\r\n", "\u{0B}", "\u{0C}", "\u{85}", "\u{2028}", "\u{2029}", "\u{1B}"]
        for mark in marks {
            for lineBreak in breaks {
                let result = CMPasteSafety.oneLine("ls $(id)" + lineBreak + mark + "x" + lineBreak + mark)
                let left = result.unicodeScalars.filter {
                    $0.properties.generalCategory == .control || $0 == "\u{2028}" || $0 == "\u{2029}"
                }
                XCTAssertTrue(left.isEmpty, "\(lineBreak.debugDescription) + \(mark.debugDescription)")
            }
        }
        XCTAssertEqual(CMPasteSafety.oneLine("a\t\u{0301}b"), "a \u{0301}b")
        XCTAssertEqual(CMPasteSafety.oneLine("a\t\u{FE0F}b"), "a \u{FE0F}b")
    }

    // MARK: - Ursprung

    func testOnlyModesWithAnAIStepGiveModelText() {
        XCTAssertFalse(CMPasteSafety.isModelText(.tapTalk, transcript: nil))
        XCTAssertFalse(CMPasteSafety.isModelText(.localTapTalk, transcript: nil))
        for mode in [WorkflowType.textImprover, .dampfAblassen, .emojiText] {
            XCTAssertTrue(CMPasteSafety.isModelText(mode, transcript: nil))
        }
        XCTAssertTrue(CMPasteSafety.isModelText(.custom("custom-1"), transcript: "gesagt"))
        XCTAssertFalse(CMPasteSafety.isModelText(.custom("custom-1"), transcript: nil))
    }

    func testHistoryKeepsTheOrigin() throws {
        let entries = [true, false, nil].map {
            TranscriptHistoryEntry(
                id: UUID(), createdAt: Date(timeIntervalSince1970: 800_000_000),
                workflow: .custom("custom-1"), text: "a\nb", fromModel: $0
            )
        }
        let again = try JSONDecoder().decode([TranscriptHistoryEntry].self, from: JSONEncoder().encode(entries))
        XCTAssertEqual(again, entries)
        XCTAssertEqual(again.map(\.isModelText), [true, false, true])
    }

    func testOldHistoryEntriesCountAsModelTextUnlessWordForWord() throws {
        let json = """
        [
          { "id": "6F1A2B3C-0000-4000-8000-000000000001", "createdAt": 800000000, "workflow": "tapTalk", "text": "a" },
          { "id": "6F1A2B3C-0000-4000-8000-000000000002", "createdAt": 800000000, "workflow": "localTapTalk", "text": "b" },
          { "id": "6F1A2B3C-0000-4000-8000-000000000003", "createdAt": 800000000, "workflow": "textImprover", "text": "c" },
          { "id": "6F1A2B3C-0000-4000-8000-000000000004", "createdAt": 800000000, "workflow": "textImprover", "customModeID": "custom-1", "text": "d" }
        ]
        """
        let entries = try JSONDecoder().decode([TranscriptHistoryEntry].self, from: Data(json.utf8))
        XCTAssertEqual(entries.map(\.isModelText), [false, false, true, true])
    }

    @MainActor
    func testStoreRecordsTheOrigin() {
        let store = TranscriptHistoryStore(retention: .day, persistent: false)
        store.add("KI", workflow: .custom("custom-1"), fromModel: true)
        store.add("Diktat", workflow: .custom("custom-1"), fromModel: false)
        store.add("Umgeschrieben", workflow: .custom("custom-1"))
        XCTAssertEqual(store.entries.prefix(3).map(\.isModelText), [true, false, true])
    }

    // MARK: - Ziel

    func testKnowsTerminalsButNoEditors() {
        for id in ["com.apple.Terminal", "com.googlecode.iterm2", "com.vandyke.SecureCRT", "org.xquartz.X11", "COM.APPLE.TERMINAL"] {
            XCTAssertTrue(CMTerminalTarget.isKnownApp(id), id)
        }
        for id in ["com.apple.mail", "com.apple.TextEdit", "com.google.Chrome", "com.microsoft.VSCode", "com.jetbrains.intellij", ""] {
            XCTAssertFalse(CMTerminalTarget.isKnownApp(id), id)
        }
        XCTAssertFalse(CMTerminalTarget.isKnownApp(nil))
    }

    func testKnowsAppsThatDeclareThemselvesATerminal() throws {
        XCTAssertTrue(CMTerminalTarget.declaresTerminal(["CFBundleURLTypes": [["CFBundleURLSchemes": ["x-man-page"]], ["CFBundleURLSchemes": ["SSH"]]]]))
        XCTAssertTrue(CMTerminalTarget.declaresTerminal(["CFBundleDocumentTypes": [["CFBundleTypeRole": "Editor"], ["CFBundleTypeRole": "Shell"]]]))
        XCTAssertFalse(CMTerminalTarget.declaresTerminal(["CFBundleURLTypes": [["CFBundleURLSchemes": ["https", "vscode"]]], "CFBundleDocumentTypes": [["CFBundleTypeRole": "Editor"]]]))
        XCTAssertFalse(CMTerminalTarget.declaresTerminal([:]))

        // Echte Apps von macOS.
        let terminal = try XCTUnwrap(Bundle(path: "/System/Applications/Utilities/Terminal.app")?.infoDictionary)
        XCTAssertTrue(CMTerminalTarget.declaresTerminal(terminal))
        for name in ["TextEdit", "Mail", "Notes", "Messages"] {
            let info = try XCTUnwrap(Bundle(path: "/System/Applications/\(name).app")?.infoDictionary, name)
            XCTAssertFalse(CMTerminalTarget.declaresTerminal(info), name)
        }
    }

    func testKnowsTheInputFieldOfWebTerminals() {
        for mark in ["xterm-helper-textarea", "Terminal input", "Terminal 1, zsh", "hterm:row-nodes"] {
            XCTAssertTrue(CMTerminalTarget.marksTerminal(mark), mark)
        }
        for mark in ["", "Nachricht an #terminal", "Nachrichtentext", "ql-editor", "inputarea"] {
            XCTAssertFalse(CMTerminalTarget.marksTerminal(mark), mark)
        }
    }
}
