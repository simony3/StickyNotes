import AppKit
import Combine

// MARK: - 颜色主题

enum NoteTheme: String, Codable, CaseIterable {
    case lemon, peach, mint, sky, lilac

    var displayName: String {
        switch self {
        case .lemon: return "柠檬黄"
        case .peach: return "蜜桃粉"
        case .mint:  return "薄荷绿"
        case .sky:   return "天空蓝"
        case .lilac: return "丁香紫"
        }
    }

    /// 便签主体背景色 (低饱和莫兰迪色, 叠在磨砂玻璃上)
    var background: NSColor {
        switch self {
        case .lemon: return NSColor(red: 0.97, green: 0.95, blue: 0.88, alpha: 1)
        case .peach: return NSColor(red: 0.98, green: 0.93, blue: 0.91, alpha: 1)
        case .mint:  return NSColor(red: 0.92, green: 0.95, blue: 0.92, alpha: 1)
        case .sky:   return NSColor(red: 0.92, green: 0.94, blue: 0.97, alpha: 1)
        case .lilac: return NSColor(red: 0.95, green: 0.93, blue: 0.97, alpha: 1)
        }
    }

    /// 顶栏轻微加深的颜色
    var bar: NSColor {
        switch self {
        case .lemon: return NSColor(red: 0.93, green: 0.89, blue: 0.76, alpha: 1)
        case .peach: return NSColor(red: 0.95, green: 0.85, blue: 0.82, alpha: 1)
        case .mint:  return NSColor(red: 0.84, green: 0.90, blue: 0.85, alpha: 1)
        case .sky:   return NSColor(red: 0.83, green: 0.88, blue: 0.94, alpha: 1)
        case .lilac: return NSColor(red: 0.88, green: 0.84, blue: 0.94, alpha: 1)
        }
    }

    /// 同色系强调色 (勾选框、引用条、选中态)
    var accent: NSColor {
        switch self {
        case .lemon: return NSColor(red: 0.71, green: 0.58, blue: 0.22, alpha: 1)
        case .peach: return NSColor(red: 0.80, green: 0.47, blue: 0.40, alpha: 1)
        case .mint:  return NSColor(red: 0.36, green: 0.58, blue: 0.44, alpha: 1)
        case .sky:   return NSColor(red: 0.34, green: 0.53, blue: 0.74, alpha: 1)
        case .lilac: return NSColor(red: 0.55, green: 0.45, blue: 0.73, alpha: 1)
        }
    }

    /// 针对每种便签底色挑选的对比荧光色。
    /// 高亮只保存文字范围，切换主题时会自动改用这里的新颜色。
    var highlighter: NSColor {
        switch self {
        case .lemon: return NSColor(red: 1.00, green: 0.38, blue: 0.30, alpha: 0.44) // 珊瑚红
        case .peach: return NSColor(red: 1.00, green: 0.72, blue: 0.08, alpha: 0.56) // 琥珀黄
        case .mint:  return NSColor(red: 0.57, green: 0.36, blue: 1.00, alpha: 0.42) // 明亮紫
        case .sky:   return NSColor(red: 0.55, green: 0.86, blue: 0.22, alpha: 0.48) // 青柠绿
        case .lilac: return NSColor(red: 0.12, green: 0.78, blue: 0.69, alpha: 0.45) // 湖水青
        }
    }

    /// 正文文字颜色 (暖墨色, 深一点保证醒目)
    var text: NSColor {
        NSColor(red: 0.16, green: 0.15, blue: 0.13, alpha: 1)
    }
}

// MARK: - 窗口层级模式

enum NoteMode: String, Codable, CaseIterable {
    case floating   // 置顶悬浮
    case normal     // 普通窗口
    case desktop    // 贴在桌面

    var displayName: String {
        switch self {
        case .floating: return "置顶悬浮"
        case .normal:   return "普通窗口"
        case .desktop:  return "贴在桌面"
        }
    }

    var symbol: String {
        switch self {
        case .floating: return "pin.fill"
        case .normal:   return "macwindow"
        case .desktop:  return "square.grid.3x3.bottomright.filled"
        }
    }
}

// MARK: - 便签类型

enum NoteKind: String, Codable, CaseIterable {
    case text   // 纯文字便签
    case todo   // 待办事项便签

    var displayName: String {
        switch self {
        case .text: return "文字便签"
        case .todo: return "待办事项"
        }
    }
}

// MARK: - 折叠条吸附边

enum SnapEdge: String, Codable {
    case left, right
}

/// 文字便签中的一段荧光标记。范围使用 UTF-16，与 NSTextView/NSRange 一致。
struct TextHighlight: Codable, Equatable {
    var location: Int
    var length: Int

    var range: NSRange { NSRange(location: location, length: length) }

    init(_ range: NSRange) {
        location = range.location
        length = range.length
    }
}

extension Array where Element == TextHighlight {
    /// 并入一段, 与已有高亮相接的自动合成一段
    func adding(_ range: NSRange) -> [TextHighlight] {
        guard range.length > 0 else { return self }
        var out: [NSRange] = []
        for r in (map(\.range) + [range]).sorted(by: { $0.location < $1.location }) where r.length > 0 {
            if let last = out.last, r.location <= NSMaxRange(last) {
                out[out.count - 1] = NSUnionRange(last, r)
            } else {
                out.append(r)
            }
        }
        return out.map(TextHighlight.init)
    }

    /// 挖掉一段, 被从中间穿过的高亮断成两截
    func removing(_ range: NSRange) -> [TextHighlight] {
        guard range.length > 0 else { return self }
        return flatMap { h -> [NSRange] in
            let overlap = NSIntersectionRange(h.range, range)
            guard overlap.length > 0 else { return [h.range] }
            var parts: [NSRange] = []
            if h.location < overlap.location {
                parts.append(NSRange(location: h.location, length: overlap.location - h.location))
            }
            if NSMaxRange(overlap) < NSMaxRange(h.range) {
                parts.append(NSRange(location: NSMaxRange(overlap),
                                     length: NSMaxRange(h.range) - NSMaxRange(overlap)))
            }
            return parts
        }.map(TextHighlight.init)
    }

    func covers(_ range: NSRange) -> Bool {
        contains { NSIntersectionRange($0.range, range).length > 0 }
    }

    /// 整段都落在同一段标记之内 (adding 合并相邻段, 全覆盖时必在单段里)
    func coversFully(_ range: NSRange) -> Bool {
        guard range.length > 0 else { return false }
        return contains { NSLocationInRange(range.location, $0.range)
            && NSMaxRange(range) <= NSMaxRange($0.range) }
    }

    /// 文字被替换后平移。落进替换区里的部分直接丢掉,
    /// 所以全选改写会让高亮自然清空, 不需要额外判断。
    func shifting(replacing old: NSRange, newLength: Int) -> [TextHighlight] {
        let delta = newLength - old.length
        let oldEnd = NSMaxRange(old)
        return flatMap { h -> [NSRange] in
            let r = h.range, hEnd = NSMaxRange(r)
            if hEnd <= old.location { return [r] }
            if r.location >= oldEnd { return [NSRange(location: r.location + delta, length: r.length)] }
            // 在高亮内部打字: 新字一并纳进这段高亮
            if old.length == 0 { return [NSRange(location: r.location, length: r.length + delta)] }
            var parts: [NSRange] = []
            if r.location < old.location {
                parts.append(NSRange(location: r.location, length: old.location - r.location))
            }
            if hEnd > oldEnd {
                parts.append(NSRange(location: oldEnd + delta, length: hEnd - oldEnd))
            }
            return parts
        }.map(TextHighlight.init)
    }
}

// MARK: - 便签模型

final class Note: ObservableObject, Identifiable, Codable {
    let id: UUID
    @Published var text: String {
        didSet { cachedTodos = nil }
    }
    private var cachedTodos: [TodoItem]?
    @Published var draftText = ""
    @Published var draftIndex: Int?
    @Published var theme: NoteTheme
    @Published var mode: NoteMode
    @Published var isPreview: Bool   // true = 渲染 Markdown, false = 编辑原文
    @Published var isCollapsed: Bool // true = 折叠成一行标题
    @Published var snappedEdge: SnapEdge?  // 折叠条吸附在屏幕哪条边
    @Published var highlights: [TextHighlight]
    @Published var bolds: [TextHighlight]
    /// 荧光笔模式。纯 UI 状态不进 Codable, 但要放在这里,
    /// 窗口层才能统一处理 Esc / ⌘⇧H (待办和预览没有 NSTextView 接管按键)。
    @Published var highlighterMode = false
    let kind: NoteKind
    var frame: CGRect
    var expandedFrame: CGRect        // 折叠前的尺寸, 展开时恢复
    /// 待办便签默认按内容自动定尺寸; 手动拖过的方向以用户拖的为准
    @Published var manualWidth = false
    @Published var manualHeight = false

    init(id: UUID = UUID(),
         text: String = "",
         kind: NoteKind = .text,
         theme: NoteTheme = .lemon,
         mode: NoteMode = .floating,
         isPreview: Bool = false,
         isCollapsed: Bool = false,
         snappedEdge: SnapEdge? = nil,
         highlights: [TextHighlight] = [],
         bolds: [TextHighlight] = [],
         frame: CGRect = .zero,
         expandedFrame: CGRect? = nil) {
        self.id = id
        self.text = text
        self.kind = kind
        self.theme = theme
        self.mode = mode
        self.isPreview = isPreview
        self.isCollapsed = isCollapsed
        self.snappedEdge = snappedEdge
        self.highlights = highlights
        self.bolds = bolds
        self.frame = frame
        self.expandedFrame = expandedFrame ?? frame
    }

    /// 折叠时显示的标题: 文字便签取第一行非空内容, 去掉 Markdown 符号;
    /// 待办便签取第一个未完成任务并加进度, 全部完成时显示"全部完成"
    var title: String {
        if kind == .todo {
            let items = todoItems.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
            if !items.isEmpty {
                let done = items.filter(\.done).count
                let current = items.first { !$0.done }?.text ?? "全部完成"
                return "\(done)/\(items.count) · \(current)"
            }
            return "空便签"
        }
        var first = ""
        for line in text.components(separatedBy: "\n") {
            var t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty { continue }
            for p in ["# ", "## ", "### ", "- [x] ", "- [X] ", "- [ ] ",
                      "[x] ", "[X] ", "[ ] ", "- ", "* ", "> "] {
                if t.hasPrefix(p) { t = String(t.dropFirst(p.count)); break }
            }
            if !t.isEmpty { first = t; break }
        }
        return first.isEmpty ? "空便签" : first
    }

    func finishDraft() {
        guard kind == .todo, !draftText.isEmpty || draftIndex != nil else { return }
        let draft = draftText
        let index = draftIndex ?? todoItems.count
        if !draftText.isEmpty { draftText = "" }
        if draftIndex != nil { draftIndex = nil }
        insertTodo(draft, at: index)
    }

    func setPreview(_ enabled: Bool) {
        finishDraft()
        highlighterMode = false
        isPreview = enabled
    }

    func setHighlighter(_ enabled: Bool) {
        guard !enabled || (!isPreview && !isCollapsed) else { return }
        if enabled { finishDraft() }
        highlighterMode = enabled
    }

    // Codable (手动实现, 因为 @Published 不能自动合成)
    enum CodingKeys: String, CodingKey {
        case id, text, kind, theme, mode, isPreview, isCollapsed, snap, highlights, bolds
        case x, y, w, h, ex, ey, ew, eh, mw, mh, draftText, draftIndex
    }

    convenience init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let frame = CGRect(
            x: try c.decodeIfPresent(Double.self, forKey: .x) ?? 0,
            y: try c.decodeIfPresent(Double.self, forKey: .y) ?? 0,
            width: try c.decodeIfPresent(Double.self, forKey: .w) ?? 280,
            height: try c.decodeIfPresent(Double.self, forKey: .h) ?? 280
        )
        var expanded: CGRect? = nil
        if let ew = try c.decodeIfPresent(Double.self, forKey: .ew),
           let eh = try c.decodeIfPresent(Double.self, forKey: .eh) {
            expanded = CGRect(
                x: try c.decodeIfPresent(Double.self, forKey: .ex) ?? frame.origin.x,
                y: try c.decodeIfPresent(Double.self, forKey: .ey) ?? frame.origin.y,
                width: ew, height: eh)
        }
        let text = try c.decode(String.self, forKey: .text)
        let textLength = (text as NSString).length
        func ranges(_ key: CodingKeys) throws -> [TextHighlight] {
            (try c.decodeIfPresent([TextHighlight].self, forKey: key) ?? [])
                .filter { $0.location >= 0 && $0.length > 0 && $0.location <= textLength && $0.length <= textLength - $0.location }
        }
        self.init(
            id: try c.decode(UUID.self, forKey: .id),
            text: text,
            kind: try c.decodeIfPresent(NoteKind.self, forKey: .kind) ?? .text,
            theme: try c.decodeIfPresent(NoteTheme.self, forKey: .theme) ?? .lemon,
            mode: try c.decodeIfPresent(NoteMode.self, forKey: .mode) ?? .floating,
            isPreview: try c.decodeIfPresent(Bool.self, forKey: .isPreview) ?? false,
            isCollapsed: try c.decodeIfPresent(Bool.self, forKey: .isCollapsed) ?? false,
            snappedEdge: try c.decodeIfPresent(SnapEdge.self, forKey: .snap),
            highlights: try ranges(.highlights),
            bolds: try ranges(.bolds),
            frame: frame,
            expandedFrame: expanded
        )
        if kind == .todo, let draft = try c.decodeIfPresent(String.self, forKey: .draftText) {
            draftText = draft
            draftIndex = try c.decodeIfPresent(Int.self, forKey: .draftIndex)
            finishDraft()
        }
        manualWidth = try c.decodeIfPresent(Bool.self, forKey: .mw) ?? false
        manualHeight = try c.decodeIfPresent(Bool.self, forKey: .mh) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(text, forKey: .text)
        if kind == .todo && !draftText.isEmpty {
            try c.encode(draftText, forKey: .draftText)
            try c.encodeIfPresent(draftIndex, forKey: .draftIndex)
        }
        try c.encode(kind, forKey: .kind)
        try c.encode(theme, forKey: .theme)
        try c.encode(mode, forKey: .mode)
        try c.encode(isPreview, forKey: .isPreview)
        try c.encode(isCollapsed, forKey: .isCollapsed)
        try c.encodeIfPresent(snappedEdge, forKey: .snap)
        if !highlights.isEmpty { try c.encode(highlights, forKey: .highlights) }
        if !bolds.isEmpty { try c.encode(bolds, forKey: .bolds) }
        try c.encode(frame.origin.x, forKey: .x)
        try c.encode(frame.origin.y, forKey: .y)
        try c.encode(frame.width, forKey: .w)
        try c.encode(frame.height, forKey: .h)
        try c.encode(expandedFrame.origin.x, forKey: .ex)
        try c.encode(expandedFrame.origin.y, forKey: .ey)
        try c.encode(expandedFrame.width, forKey: .ew)
        try c.encode(expandedFrame.height, forKey: .eh)
        if manualWidth { try c.encode(true, forKey: .mw) }
        if manualHeight { try c.encode(true, forKey: .mh) }
    }
}

// MARK: - 待办事项读写
// 待办便签把条目存在 text 里, 每行一条: "[ ] 内容" 或 "[x] 内容"

struct TodoItem: Identifiable {
    let id = UUID()
    var text: String
    var done: Bool
    var contentRange = NSRange()
}

extension Note {
    // ID 只在本次编辑中使用。插入、删除时保留其余行的编辑器和光标。
    var todoItems: [TodoItem] {
        if let cachedTodos { return cachedTodos }
        var offset = 0
        let items = text.components(separatedBy: "\n").compactMap { line -> TodoItem? in
            defer { offset += line.utf16.count + 1 }
            let body = line.drop(while: { $0.isWhitespace })
            guard !body.isEmpty else { return nil }
            let done = body.hasPrefix("[x] ") || body.hasPrefix("[X] ")
            let prefixed = done || body.hasPrefix("[ ] ")
            // 允许编辑过程中出现空正文和末尾空格，否则会把标记当成正文。
            let value = prefixed ? String(body.dropFirst(4)) : String(body)
            let start = offset + line.utf16.count - value.utf16.count
            return TodoItem(text: value, done: done,
                            contentRange: NSRange(location: start, length: value.utf16.count))
        }
        cachedTodos = items
        return items
    }

    private func rebuildText(_ items: [TodoItem]) {
        var updated = items
        var source = ""
        var offset = 0
        for i in updated.indices {
            if i > 0 { source += "\n"; offset += 1 }
            source += updated[i].done ? "[x] " : "[ ] "
            let length = updated[i].text.utf16.count
            updated[i].contentRange = NSRange(location: offset + 4, length: length)
            source += updated[i].text
            offset += 4 + length
        }
        text = source
        cachedTodos = updated
    }

    // 以条目 ID 和条内偏移记录标记，插入、删除和撤销都不依赖旧行号。
    private struct HighlightAnchor {
        let item: UUID
        let offset: Int
        let length: Int
    }

    private func anchors(of marks: [TextHighlight], in items: [TodoItem]) -> [HighlightAnchor] {
        guard !marks.isEmpty else { return [] }
        return items.flatMap { item in
            marks.compactMap { mark -> HighlightAnchor? in
                let overlap = NSIntersectionRange(mark.range, item.contentRange)
                guard overlap.length > 0 else { return nil }
                return HighlightAnchor(item: item.id, offset: overlap.location - item.contentRange.location,
                                       length: overlap.length)
            }
        }
    }

    private func writeTodos(_ items: [TodoItem], restoringHighlights: [HighlightAnchor] = [],
                            restoringBolds: [HighlightAnchor] = []) {
        let h = anchors(of: highlights, in: todoItems) + restoringHighlights
        let b = anchors(of: bolds, in: todoItems) + restoringBolds
        rebuildText(items)
        guard !highlights.isEmpty || !bolds.isEmpty || !h.isEmpty || !b.isEmpty else { return }
        let ranges = Dictionary(uniqueKeysWithValues: todoItems.map { ($0.id, $0.contentRange) })
        func rebuilt(_ anchors: [HighlightAnchor]) -> [TextHighlight] {
            var out: [TextHighlight] = []
            for anchor in anchors {
                guard let range = ranges[anchor.item] else { continue }
                let length = min(anchor.length, range.length - anchor.offset)
                guard length > 0 else { continue }
                out = out.adding(NSRange(location: range.location + anchor.offset, length: length))
            }
            return out
        }
        let newHighlights = rebuilt(h)
        let newBolds = rebuilt(b)
        if highlights != newHighlights { highlights = newHighlights }
        if bolds != newBolds { bolds = newBolds }
    }

    func toggleTodo(_ index: Int) {
        var items = todoItems
        guard items.indices.contains(index) else { return }
        items[index].done.toggle()
        writeTodos(items)
    }

    /// 只由条内直接编辑调用。高亮已经被编辑器按全局范围平移过了
    /// (后面条目的位置也一并挪好), 这里再按锚点重定位反而会把它算丢。
    func setTodoText(_ index: Int, _ newText: String) {
        var items = todoItems
        guard items.indices.contains(index) else { return }
        let range = items[index].contentRange
        // 原始文本可能来自外部，保留其他行的空白和前缀，使编辑器的 UTF-16 平移仍有效。
        let delta = newText.utf16.count - range.length
        text = (text as NSString).replacingCharacters(in: range, with: newText)
        items[index].text = newText
        items[index].contentRange.length += delta
        for i in (index + 1)..<items.count { items[i].contentRange.location += delta }
        cachedTodos = items
    }

    func addTodo(_ itemText: String) { insertTodo(itemText, at: todoItems.count) }

    func insertTodo(_ itemText: String, at index: Int) {
        let additions = itemText.split(whereSeparator: { $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .map { TodoItem(text: $0, done: false) }
        guard !additions.isEmpty else { return }
        var items = todoItems
        let at = min(max(0, index), items.count)
        items.insert(contentsOf: additions, at: at)
        writeTodos(items)
    }

    func removeTodo(_ index: Int, undoManager: UndoManager? = nil) {
        var items = todoItems
        guard items.indices.contains(index) else { return }
        let removed = items.remove(at: index)
        if let undoManager {
            let h = anchors(of: highlights, in: [removed])
            let b = anchors(of: bolds, in: [removed])
            undoManager.registerUndo(withTarget: self) { [weak undoManager] note in
                var current = note.todoItems
                current.insert(removed, at: min(index, current.count))
                note.writeTodos(current, restoringHighlights: h, restoringBolds: b)
                undoManager?.registerUndo(withTarget: note) { [weak undoManager] target in
                    if let i = target.todoItems.firstIndex(where: { $0.id == removed.id }) {
                        target.removeTodo(i, undoManager: undoManager)
                    }
                }
                undoManager?.setActionName("删除待办")
            }
            undoManager.setActionName("删除待办")
        }
        writeTodos(items)
    }

    /// 外部按文字点名某条待办: 先找完全相同的, 否则要求只有一条包含它; 有歧义就不动
    func todoIndex(matching needle: String) -> Int? {
        let items = todoItems
        let exact = items.indices.filter { items[$0].text.trimmingCharacters(in: .whitespaces) == needle }
        if !exact.isEmpty { return exact.count == 1 ? exact[0] : nil }
        let hits = items.indices.filter { items[$0].text.localizedCaseInsensitiveContains(needle) }
        return hits.count == 1 ? hits[0] : nil
    }

    /// 文字便签 Markdown 里的任务行: 按行号切换 "- [ ]" ↔ "- [x]"
    func toggleTaskLine(_ lineIndex: Int) {
        var lines = text.components(separatedBy: "\n")
        guard lines.indices.contains(lineIndex) else { return }
        let line = lines[lineIndex]
        let body = line.drop(while: { $0.isWhitespace })
        guard body.hasPrefix("- [ ] ") || body.hasPrefix("- [x] ") || body.hasPrefix("- [X] ") else { return }
        let marker = line.index(body.startIndex, offsetBy: 3)
        lines[lineIndex].replaceSubrange(marker...marker, with: line[marker] == " " ? "x" : " ")
        text = lines.joined(separator: "\n")
    }
}

// MARK: - 历史归档

struct ArchivedNote: Codable, Identifiable {
    let id: UUID
    let text: String
    let kind: NoteKind
    let theme: NoteTheme
    let highlights: [TextHighlight]
    let bolds: [TextHighlight]
    let deletedAt: Date

    init(id: UUID, text: String, kind: NoteKind, theme: NoteTheme,
         highlights: [TextHighlight] = [], bolds: [TextHighlight] = [], deletedAt: Date) {
        self.id = id
        self.text = text
        self.kind = kind
        self.theme = theme
        self.highlights = highlights
        self.bolds = bolds
        self.deletedAt = deletedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, text, kind, theme, highlights, bolds, deletedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        text = try c.decode(String.self, forKey: .text)
        kind = try c.decodeIfPresent(NoteKind.self, forKey: .kind) ?? .text
        theme = try c.decodeIfPresent(NoteTheme.self, forKey: .theme) ?? .lemon
        let textLength = (text as NSString).length
        func ranges(_ key: CodingKeys) throws -> [TextHighlight] {
            (try c.decodeIfPresent([TextHighlight].self, forKey: key) ?? [])
                .filter { $0.location >= 0 && $0.length > 0 && $0.location <= textLength && $0.length <= textLength - $0.location }
        }
        highlights = try ranges(.highlights)
        bolds = try ranges(.bolds)
        deletedAt = try c.decode(Date.self, forKey: .deletedAt)
    }
}

// MARK: - 存储

final class NoteStore: ObservableObject {
    static let shared = NoteStore(directory: FileManager.default.urls(
        for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("StickyNotes", isDirectory: true))

    private(set) var notes: [Note] = []
    @Published private(set) var archived: [ArchivedNote] = []
    private var cancellables: [UUID: AnyCancellable] = [:]
    private var saveWorkItem: DispatchWorkItem?
    private(set) var isLoaded = false
    var onWriteError: ((Error) -> Void)?

    private let dir: URL
    private var fileURL: URL { dir.appendingPathComponent("notes.json") }
    private var historyURL: URL { dir.appendingPathComponent("history.json") }

    init(directory: URL) { dir = directory }

    func load() throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        func read<T: Decodable>(_ type: T.Type, at url: URL) throws -> [T] {
            do {
                return try decoder.decode([T].self, from: Data(contentsOf: url))
            } catch CocoaError.fileReadNoSuchFile {
                return []
            } catch {
                throw NSError(domain: "StickyNotes", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: "无法读取 \(url.path)\n\(error.localizedDescription)"
                ])
            }
        }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let active = try read(Note.self, at: fileURL)
        let history = try read(ArchivedNote.self, at: historyURL)
        notes = active
        archived = history
        notes.forEach(observe)
        isLoaded = true
    }

    func add(_ note: Note) {
        notes.append(note)
        observe(note)
        scheduleSave()
    }

    // 两个 JSON 无法同时原子替换。先保存目标副本，失败时宁可保留两份。
    func archiveAndRemove(_ note: Note) -> Bool {
        guard notes.contains(where: { $0 === note }) else { return false }
        note.finishDraft()
        if !note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let item = ArchivedNote(id: UUID(), text: note.text, kind: note.kind,
                                    theme: note.theme, highlights: note.highlights,
                                    bolds: note.bolds, deletedAt: Date())
            guard write([item] + archived, to: historyURL) else { return false }
            archived.insert(item, at: 0)
        }
        let remaining = notes.filter { $0.id != note.id }
        guard write(remaining, to: fileURL) else { return false }
        notes = remaining
        cancellables[note.id] = nil
        return true
    }

    func restore(_ id: UUID, frame: CGRect) -> Note? {
        guard let item = archived.first(where: { $0.id == id }) else { return nil }
        let note = Note(text: item.text, kind: item.kind, theme: item.theme,
                        highlights: item.highlights, bolds: item.bolds, frame: frame)
        guard write(notes + [note], to: fileURL) else { return nil }
        notes.append(note)
        observe(note)
        removeArchived(id)
        return note
    }

    func removeArchived(_ id: UUID) {
        let remaining = archived.filter { $0.id != id }
        if write(remaining, to: historyURL) { archived = remaining }
    }

    private func write<T: Encodable>(_ items: [T], to url: URL) -> Bool {
        guard isLoaded else { return false }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(items).write(to: url, options: .atomic)
            return true
        } catch {
            onWriteError?(error)
            return false
        }
    }

    private func observe(_ note: Note) {
        // 内容/主题/模式变化后延迟自动保存
        cancellables[note.id] = note.objectWillChange
            .sink { [weak self] _ in self?.scheduleSave() }
    }

    /// 防抖: 停止输入 1 秒后写盘
    func scheduleSave() {
        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.saveNow() }
        saveWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: item)
    }

    func writeAck(_ token: String) {
        try? token.write(to: dir.appendingPathComponent("mcp-ack"), atomically: true, encoding: .utf8)
    }

    @discardableResult
    func saveNow() -> Bool {
        saveWorkItem?.cancel()
        return write(notes, to: fileURL)
    }
}
