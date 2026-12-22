# StickyNotes 📝

[中文](README.md) | **English**

A lightweight, beautiful sticky notes app for macOS. Built with native Swift + SwiftUI, zero third-party dependencies — the compiled binary is only a few hundred KB.

## Screenshots

<table>
  <tr>
    <td align="center"><b>📝 Text Notes</b><br><sub>Markdown rendering · Glassmorphism</sub></td>
    <td align="center"><b>✅ Todo Notes</b><br><sub>Check to strike through</sub></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/note-text.png" width="330" alt="Text note: Markdown preview"></td>
    <td><img src="docs/screenshots/note-todo.png" width="310" alt="Todo note"></td>
  </tr>
</table>

<b>🕰 History</b> — deleted notes are archived by date, so you can look back at what you did each day and restore any note with one click<br>
<img src="docs/screenshots/history.png" width="480" alt="History: grouped by date">

<br><b>📏 Collapsed Notes + Edge Snapping</b> — collapse a note into a single title bar (todo notes show completion progress);
drag it near the left/right screen edge to snap flush, with the edge-side corners "cut flat"; release to settle smoothly with trackpad haptic feedback<br>
<img src="docs/screenshots/capsule-todo-snapped.png" width="190" alt="Todo capsule snapped to left edge with 2/4 progress, flat left end"><br>
<img src="docs/screenshots/capsule-text-snapped.png" width="112" alt="Text note capsule snapped to left edge"><br>
<img src="docs/screenshots/capsule-free.png" width="135" alt="Free-floating capsule with rounded ends">

## Features

- **Two note types**
  - 📝 **Text notes**: Markdown support (headings, lists, todo syntax, quotes, bold/italic/inline code, dividers), one-click toggle between edit and preview
  - ✅ **Todo notes**: add items one by one, check the box to strike through, edit or delete individual items
- **Three window modes** (set per note)
  - 📌 Always on top — floats above every other window
  - 🪟 Normal window — behaves like a regular app
  - 🖥 Pinned to desktop — sinks to the desktop layer, sticking to the wallpaper like a widget without blocking anything
- **History**: deleted notes are automatically archived by date; browse day by day and restore with one click
- **Collapsed notes**: collapse a note into a single title bar — the first line fits in full unless it exceeds the display width; todo notes show completion progress (e.g. `2/4`); collapsed state persists across restarts
- **Edge snapping**: drag a collapsed bar near the left/right screen edge to snap flush — the edge-side corners turn square (as if "cut off" by the screen), with trackpad haptic feedback; release to settle smoothly
- **Checkable preview**: in text-note preview mode, the checkboxes rendered from `- [ ]` are directly clickable, and the source text stays in sync
- **Highlighter**: drag across text to mark it just like a real highlighter — works in both text and todo notes; backspace erases character by character, the highlight color matches each note's theme, and highlights persist, follow your edits, and stay visible in preview mode
- **AI integration (MCP)**: built-in MCP server so AI assistants like Codex / Claude can create, edit, delete, move, collapse, and restore notes directly (see below)
- **Five soft colors**: Morandi-style lemon yellow / peach pink / mint green / sky blue / lilac purple
- **Glassmorphism design**: frosted translucent background, gradient glass border, serif headings
- **Auto save**: writes to disk 1 second after you stop typing; position, size, color, and mode are all remembered
- **Launch at login**: one-click toggle in the menu bar
- **Unobtrusive**: no Dock icon — lives quietly in the menu bar; borderless rounded-card design

## Install

Requires macOS 14+ and Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone git@github.com:simony3/StickyNotes.git
cd StickyNotes
./build.sh
open /Applications/StickyNotes.app
```

`build.sh` compiles, packages the `.app`, signs it (ad-hoc), and installs it to `/Applications`.

## Usage

| Action | How |
|---|---|
| New note | Menu bar 📝 icon, or **+** in a note's top bar (both let you pick the type) |
| Move | Drag anywhere on the note |
| Resize | Drag the note's edges. To-do notes size themselves to their content by default (wide enough for the longest item on one line, wrapping past 360pt); a dimension you drag stays as you set it, and right-click → "恢复自动适配大小" restores auto-fit |
| Change color / window mode | Hover over the note's top bar (on narrow notes these fold into the "···" menu) |
| Edit / preview | ✏️ / 👁 button in the top bar |
| Collapse / expand | Collapse button at the far right of the top bar |
| Edge snap | Drag a collapsed bar near the left/right screen edge (snaps within 16pt, drag away to release) |
| Add todos | Click the blank space below the list or press Return in an unfinished row. Press Return again on an empty row to finish, or Esc to discard the draft. |
| Undo a todo deletion | Press `⌘Z` in the note to restore the item and its formatting. |
| Check off todos | Click the checkbox in a todo note; clicking `- [ ]` boxes in text-note preview works too |
| Highlighter | Top-bar highlighter button or `⌘⇧H` to enter the mode: drag to paint, click to place the caret, backspace to erase, Esc to exit; the right-click menu erases the selection or clears all highlights |
| Delete note | ✕ at the top left (archived into history, recoverable) |
| View / restore history | Menu bar → "History" |
| Summon all notes | Click the app icon |

### Markdown cheat sheet (text notes)

```markdown
# H1   ## H2   ### H3
- bullet list
- [ ] todo   - [x] done
> quote
**bold** *italic* `code`
---
```

## AI Integration (MCP)

The project ships a zero-dependency [MCP](https://modelcontextprotocol.io/) server (`mcp/stickynotes_mcp.py`, runs on the system Python) that exposes sticky-note capabilities to any MCP-compatible AI client (Codex, Claude Desktop, Claude Code, etc.). Once configured, just tell your AI "put tomorrow's study plan on a sticky note" and it appears on screen.

**Available tools:**

| Tool | Description |
|---|---|
| `create_note` | Create a note (full parameters: type / color / window mode / collapsed, plus words to highlight or bold) and return its id |
| `update_note` | Change content, color, window mode, preview, or collapsed state by id — and reset highlight/bold marks |
| `update_todos` | Check, uncheck, remove, or append to-do items, picked by their text; only the named items change, so your edits elsewhere are never overwritten |
| `delete_note` | Delete a note (non-empty content is archived automatically) |
| `move_resize_note` | Move or resize a note window (macOS coordinates, origin at the bottom-left of the main screen); setting a to-do note's width/height turns off auto-fit for that dimension, `auto_size` turns it back on |
| `list_notes` / `list_history` | Read active notes and history, including ids needed by other tools; history can be filtered by keyword and limited |
| `restore_note` | Restore an archived item as a note |
| `delete_history_item` | Permanently delete one history item |
| `show_all_notes` / `show_history` | Bring notes forward or open the history window |

Marks are specified by text, not offsets: `highlight: ["key point"]` paints every occurrence of "key point" in the note, and `bold` works the same way; pass `[]` to clear. When `update_note` only replaces the text, existing highlights and bold runs are re-anchored by the words they covered, so an AI rewording one sentence doesn't wipe them all.

Everyday changes are sent to the running app as granular commands, so the MCP server neither rewrites the JSON database nor restarts the app. Each command waits for the app's acknowledgement and checks the result before returning, so failures such as an unknown id are reported instead of silently ignored. The bulk migration/recovery tools `admin_export_data` and `admin_overwrite_data` are hidden by default. Set `STICKYNOTES_ENABLE_ADMIN_TOOLS=1` for the MCP process to expose them; an overwrite also requires an exact data revision and explicit confirmation.

**Setup (Codex desktop)** — append to `~/.codex/config.toml`:

```toml
[mcp_servers.stickynotes]
command = "python3"
args = ["/path/to/StickyNotes/mcp/stickynotes_mcp.py"]
```

**Setup (Claude Code):**

```bash
claude mcp add stickynotes -- python3 /path/to/StickyNotes/mcp/stickynotes_mcp.py
```

Restart the client and the AI will see the tools above.

## Data Storage

Notes are saved to `~/Library/Application Support/StickyNotes/notes.json` as plain JSON, easy to back up and migrate.

## Project Structure

```
Sources/StickyNotes/
├── main.swift          # Entry point, NSApplication startup, hidden Edit menu (keyboard shortcuts)
├── AppDelegate.swift   # Menu bar, note window management, type picker, URL interface
├── Note.swift          # Data model + JSON persistence + todo item I/O + history archiving
├── NoteView.swift      # SwiftUI views: note view, todo list, Markdown rendering, capsule bar
├── HistoryView.swift   # History window: grouped by date, restore, permanent delete
└── NoteWindow.swift    # Borderless window, three layer modes, collapse & edge snapping
mcp/
└── stickynotes_mcp.py  # MCP server: entry point for AI clients to control notes
```

## License

[MIT](LICENSE)
