import XCTest
@testable import StickyNotes

final class NoteTests: XCTestCase {
    func testDraftSurvivesAutosaveAndModeSwitches() throws {
        let note = Note(kind: .todo)
        note.draftText = "第一条"
        let recovered = try JSONDecoder().decode(Note.self, from: JSONEncoder().encode(note))
        XCTAssertEqual(recovered.text, "[ ] 第一条")
        XCTAssertEqual(note.text, "")
        note.setPreview(true)
        note.setHighlighter(true)
        XCTAssertFalse(note.highlighterMode)
        note.setPreview(false)
        note.draftIndex = 0
        note.draftText = "前一条"
        note.setHighlighter(true)
        note.finishDraft()
        XCTAssertEqual(note.text, "[ ] 前一条\n[ ] 第一条")
        XCTAssertEqual(note.draftText, "")
    }

    func testInlineEditsPreserveIDsAndOffsets() throws {
        let note = Note(text: "[ ] 甲\n[x] 乙", kind: .todo)
        let ids = note.todoItems.map(\.id)
        note.setTodoText(0, "")
        XCTAssertEqual(note.todoItems[0].text, "")
        XCTAssertEqual(note.todoItems[0].contentRange, NSRange(location: 4, length: 0))
        let recovered = try JSONDecoder().decode(Note.self, from: JSONEncoder().encode(note))
        XCTAssertEqual(recovered.todoItems.map(\.text), ["", "乙"])
        note.setTodoText(0, "周末 🎨 ")
        let mark = TextHighlight(note.todoItems[1].contentRange)
        note.highlights = [mark]
        note.bolds = [mark]
        note.insertTodo("买菜\r\n\n准备材料", at: 1)
        XCTAssertEqual(note.todoItems.map(\.text), ["周末 🎨 ", "买菜", "准备材料", "乙"])
        XCTAssertEqual(note.todoItems[3].id, ids[1])
        XCTAssertEqual((note.text as NSString).substring(with: note.highlights[0].range), "乙")
        note.removeTodo(1)
        note.removeTodo(1)
        XCTAssertEqual(note.todoItems.map(\.id), ids)
        XCTAssertEqual(note.highlights, [mark])
        XCTAssertEqual(note.bolds, [mark])
    }

    func testUndoDeletedTodoRestoresOnlyThatItemWithMarks() {
        let note = Note(text: "[ ] 甲\n[x] 完成🎨\n[ ] 丙", kind: .todo)
        let removed = note.todoItems[1]
        let mark = TextHighlight(removed.contentRange)
        note.highlights = [mark]
        note.bolds = [mark]
        let manager = UndoManager()
        manager.groupsByEvent = false
        manager.beginUndoGrouping()
        note.removeTodo(1, undoManager: manager)
        manager.endUndoGrouping()
        XCTAssertTrue(note.highlights.isEmpty)
        note.addTodo("另加一项")
        manager.undo()
        XCTAssertEqual(note.todoItems[1].id, removed.id)
        XCTAssertTrue(note.todoItems[1].done)
        XCTAssertEqual(note.highlights, [mark])
        XCTAssertEqual(note.bolds, [mark])
        note.insertTodo("新行", at: 0)
        manager.redo()
        XCTAssertEqual(note.todoItems.map(\.text), ["新行", "甲", "丙", "另加一项"])
        XCTAssertTrue(note.highlights.isEmpty)
    }

    func testAmbiguousNamesAndEmbeddedTaskSyntax() {
        let note = Note(text: "[ ] 发邮件\n[x] 发邮件", kind: .todo)
        XCTAssertNil(note.todoIndex(matching: "发邮件"))
        let markdown = Note(text: "  - [X] 说明 - [ ] 示例")
        markdown.toggleTaskLine(0)
        XCTAssertEqual(markdown.text, "  - [ ] 说明 - [ ] 示例")
    }

    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.removeItem(at: directory)
        }
    }

    func testUnloadedOrDamagedStoreCannotOverwriteFiles() throws {
        let store = NoteStore(directory: directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("notes.json")
        let original = Data("broken".utf8)
        try original.write(to: url)
        XCTAssertFalse(store.saveNow())
        XCTAssertThrowsError(try store.load())
        XCTAssertFalse(store.saveNow())
        XCTAssertEqual(try Data(contentsOf: url), original)
    }

    func testArchiveAndRestoreWriteDestinationFirst() throws {
        let store = NoteStore(directory: directory)
        try store.load()
        let note = Note(kind: .todo)
        store.add(note)
        note.draftText = "开会"
        let history = directory.appendingPathComponent("history.json")
        try FileManager.default.createDirectory(at: history, withIntermediateDirectories: false)
        XCTAssertFalse(store.archiveAndRemove(note))
        XCTAssertTrue(store.notes.first === note)
        XCTAssertTrue(store.archived.isEmpty)
        try FileManager.default.removeItem(at: history)
        XCTAssertTrue(store.archiveAndRemove(note))
        let archivedID = try XCTUnwrap(store.archived.first?.id)
        let active = directory.appendingPathComponent("notes.json")
        try FileManager.default.removeItem(at: active)
        try FileManager.default.createDirectory(at: active, withIntermediateDirectories: false)
        XCTAssertNil(store.restore(archivedID, frame: .zero))
        XCTAssertEqual(store.archived.first?.id, archivedID)
        try FileManager.default.removeItem(at: active)
        XCTAssertEqual(store.restore(archivedID, frame: .zero)?.text, "[ ] 开会")
        let reloaded = NoteStore(directory: directory)
        try reloaded.load()
        XCTAssertEqual(reloaded.notes.first?.text, "[ ] 开会")
        XCTAssertTrue(reloaded.archived.isEmpty)
    }
}
