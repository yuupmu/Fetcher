import SwiftUI
import AppKit

enum C {
    static func c(_ h: UInt32, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a) }
    static let bg = c(0x111113), side = c(0x0B0B0C), panel = c(0x1A1A1D), hover = c(0x1C1C20), sel = c(0x27272D), line = c(0x26262A)
    static let text = c(0xF4F4F5), sub = c(0xA3A3AD), dim = c(0x74747E), blue = c(0x4C7DFF), heart = c(0xFF4D6A), green = c(0x3DDC84)
    static func art(_ id: String) -> (NSColor, NSColor) {
        var h: UInt64 = 14695981039346656037; for b in id.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        let a = CGFloat(h % 360) / 360, b = (a + 0.06 + CGFloat((h >> 12) % 10) / 100).truncatingRemainder(dividingBy: 1)
        return (NSColor(hue: a, saturation: 0.62, brightness: 0.78, alpha: 1), NSColor(hue: b, saturation: 0.75, brightness: 0.38, alpha: 1))
    }
    static func initials(_ s: String) -> String {
        let w = s.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).filter { !["the", "of", "by", "and", "vol"].contains($0.lowercased()) }
        return w.prefix(2).compactMap(\.first).map { String($0).uppercased() }.joined()
    }
}
extension Color { init(_ n: NSColor) { self.init(nsColor: n) } }

/// 머리글과 행이 같은 칸 위치를 쓰도록 한 곳에서 계산
struct Cols {
    let art: CGFloat = 16, play: CGFloat = 70, name: CGFloat = 112
    var nameW, tags, tagsW, wave, waveW, time, key, bpm, like, more: CGFloat
    init(_ w: CGFloat) {
        more = w - 42; like = more - 34; bpm = like - 58; key = bpm - 62; time = key - 56
        waveW = w > 1400 ? 230 : w > 950 ? 160 : 110; wave = time - waveW - 20
        tagsW = w > 860 ? min(220, w * 0.15) : 0; tags = wave - tagsW - 16
        nameW = max(80, tags - name - 14)
    }
}

final class RowView: NSView {
    weak var model: AppModel?; var s: Sample?; var hover = false { didSet { needsDisplay = true } }
    var tagRects = [(NSRect, String)](), packRect = NSRect.zero
    static let height: CGFloat = 60
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func updateTrackingAreas() { trackingAreas.forEach(removeTrackingArea); addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self)) }
    override func mouseEntered(with e: NSEvent) { hover = true }
    override func mouseExited(with e: NSEvent) { hover = false }

    static let nameA: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 13.5, weight: .medium), .foregroundColor: C.text, .paragraphStyle: trunc(.byTruncatingMiddle)]
    static func trunc(_ m: NSLineBreakMode) -> NSParagraphStyle { let p = NSMutableParagraphStyle(); p.lineBreakMode = m; return p }
    static func a(_ size: CGFloat, _ c: NSColor, _ w: NSFont.Weight = .regular, mono: Bool = false) -> [NSAttributedString.Key: Any] {
        [.font: mono ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: w) : NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: c, .paragraphStyle: trunc(.byTruncatingTail)]
    }
    static func symbol(_ n: String, _ size: CGFloat, _ c: NSColor) -> NSImage? {
        NSImage(systemSymbolName: n, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: size, weight: .semibold).applying(.init(paletteColors: [c])))
    }
    static func drawArt(_ r: NSRect, _ id: String, _ name: String, font: CGFloat) {
        let p = NSBezierPath(roundedRect: r, xRadius: 5, yRadius: 5), g = C.art(id)
        NSGradient(starting: g.0, ending: g.1)?.draw(in: p, angle: 55)
        let t = C.initials(name) as NSString, at = a(font, .white.withAlphaComponent(0.92), .bold), z = t.size(withAttributes: at)
        t.draw(at: NSPoint(x: r.midX - z.width / 2, y: r.midY - z.height / 2), withAttributes: at)
    }
    static func time(_ d: Double) -> String { d <= 0 ? "" : d < 10 ? String(format: "0:0%.1f", d) : String(format: "%d:%02d", Int(d) / 60, Int(d) % 60) }
    private func centered(_ i: NSImage?, _ x: CGFloat, _ w: CGFloat) { guard let i else { return }; i.draw(in: NSRect(x: x + (w - i.size.width) / 2, y: (bounds.height - i.size.height) / 2, width: i.size.width, height: i.size.height), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil) }

    override func draw(_ dirty: NSRect) {
        guard let s, let m = model else { return }
        let col = Cols(bounds.width), on = m.player.current?.path == s.path, playing = on && m.player.playing, picked = (superview as? NSTableRowView)?.isSelected ?? false
        (picked ? C.sel : hover ? C.hover : C.bg).setFill(); bounds.fill()
        C.line.setFill(); NSRect(x: 16, y: bounds.height - 1, width: bounds.width - 32, height: 1).fill()
        Self.drawArt(NSRect(x: col.art, y: 9, width: 42, height: 42), s.packID, s.pack, font: 14)
        centered(Self.symbol(playing ? "pause.fill" : "play.fill", 14, playing ? C.blue : hover || picked ? C.text : C.sub), col.play, 28)

        var nx = col.name, nw = col.nameW
        if s.fresh { let r = NSRect(x: nx, y: 13, width: 32, height: 15); C.green.setFill(); NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3).fill(); ("NEW" as NSString).draw(at: NSPoint(x: nx + 5, y: 14), withAttributes: Self.a(9.5, .black, .bold)); nx += 38; nw -= 38 }
        var na = Self.nameA; if on { na[.foregroundColor] = C.blue }
        (s.name as NSString).draw(in: NSRect(x: nx, y: 11, width: nw, height: 19), withAttributes: na)
        // 샘플팩 › 폴더
        let line = NSMutableAttributedString(string: s.pack, attributes: Self.a(11.5, hover ? C.text : C.sub, .medium))
        packRect = NSRect(x: col.name, y: 32, width: min(col.nameW, ceil(line.size().width)), height: 17)
        if !s.folder.isEmpty { line.append(NSAttributedString(string: "  ›  " + s.folder, attributes: Self.a(11.5, C.dim))) }
        line.draw(in: NSRect(x: col.name, y: 32, width: col.nameW, height: 17))

        tagRects = []
        if col.tagsW > 0 {
            var x = col.tags
            for t in s.info.tags.prefix(4) {
                let at = Self.a(11, m.tags.contains(t) ? C.blue : C.sub), w = ceil((Words.label(t) as NSString).size(withAttributes: at).width) + 14
                if x + w > col.tags + col.tagsW { break }
                let r = NSRect(x: x, y: 20, width: w, height: 20)
                C.panel.blended(withFraction: hover || picked ? 0.12 : 0.04, of: .white)?.setFill(); NSBezierPath(roundedRect: r, xRadius: 10, yRadius: 10).fill()
                (Words.label(t) as NSString).draw(at: NSPoint(x: x + 7, y: 23), withAttributes: at); tagRects.append((r, t)); x += w + 5
            }
        }
        Self.drawWave(s.peaks, NSRect(x: col.wave, y: 13, width: col.waveW, height: 34), on ? m.player.progress : 0, hover || picked || on ? C.sub : C.dim)
        (Self.time(s.duration) as NSString).draw(in: NSRect(x: col.time, y: 22, width: 56, height: 17), withAttributes: Self.a(12.5, C.sub, mono: true))
        ((s.info.key ?? "—") as NSString).draw(in: NSRect(x: col.key, y: 22, width: 60, height: 17), withAttributes: Self.a(12.5, s.info.key == nil ? C.dim : C.text))
        ((s.info.bpm.map(String.init) ?? "—") as NSString).draw(in: NSRect(x: col.bpm, y: 22, width: 50, height: 17), withAttributes: Self.a(12.5, s.info.bpm == nil ? C.dim : C.text, mono: true))
        let liked = m.likes.contains(s.path)
        centered(Self.symbol(liked ? "heart.fill" : "heart", 14, liked ? C.heart : hover ? C.text : C.dim), col.like, 28)
        centered(Self.symbol("ellipsis", 14, hover ? C.text : C.dim), col.more, 28)
    }
    static func drawWave(_ p: [UInt8], _ r: NSRect, _ prog: Double, _ color: NSColor) {
        guard !p.isEmpty else { return }
        let n = min(p.count, Int(r.width / 3)), w = r.width / CGFloat(max(1, n)), a = NSBezierPath(), b = NSBezierPath()
        for i in 0..<n {
            let lo = i * p.count / n, hi = max(lo + 1, (i + 1) * p.count / n), v = CGFloat(p[lo..<hi].max() ?? 0) / 255, h = max(1.5, v * r.height)
            let bar = NSRect(x: r.minX + CGFloat(i) * w, y: r.midY - h / 2, width: max(1, w - 1.2), height: h)
            if Double(i) / Double(n) < prog { a.appendRect(bar) } else { b.appendRect(bar) }
        }
        color.setFill(); b.fill(); C.blue.setFill(); a.fill()
    }
    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .cell }
    override func accessibilityLabel() -> String? { s.map { "\($0.name), \($0.pack), \($0.folder)" + ($0.info.bpm.map { ", \($0) BPM" } ?? "") + ($0.info.key.map { ", \($0)" } ?? "") } }
}

final class Table: NSTableView {
    weak var model: AppModel?
    var onClick: ((Int, NSEvent) -> Void)?, dragged = false
    /// DAW 를 쓰다가 바로 클릭하거나 끌어도 첫 동작부터 먹히게
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    /// super 가 선택과 끌기를 처리하고 돌아온 뒤, 끌기가 아니었으면 클릭으로 봅니다
    override func mouseDown(with e: NSEvent) {
        dragged = false; super.mouseDown(with: e)
        let r = row(at: convert(e.locationInWindow, from: nil))
        guard r >= 0, !dragged, NSApp.currentEvent?.type == .leftMouseUp else { return }
        onClick?(r, e)
    }
    override func menu(for e: NSEvent) -> NSMenu? {
        let r = row(at: convert(e.locationInWindow, from: nil)); guard r >= 0, let m = model, r < m.results.count else { return nil }
        if !selectedRowIndexes.contains(r) { selectRowIndexes([r], byExtendingSelection: false) }
        return RowMenu.make(m, selectedRowIndexes.filter { $0 < m.results.count }.map { m.results[$0] }, in: self, row: r)
    }
    override func setFrameSize(_ s: NSSize) {
        super.setFrameSize(s); let w = s.width
        if let m = model, m.rowWidth != w { DispatchQueue.main.async { if m.rowWidth != w { m.rowWidth = w } } }
    }
    override func validateProposedFirstResponder(_ r: NSResponder, for e: NSEvent?) -> Bool { true }
}
final class PlainRow: NSTableRowView {
    override var isSelected: Bool { didSet { subviews.forEach { $0.needsDisplay = true } } }
    override func drawSelection(in r: NSRect) {}
    override func drawBackground(in r: NSRect) { C.bg.setFill(); r.fill() }
}
enum RowMenu {
    final class Act: NSObject { let f: () -> Void; init(_ f: @escaping () -> Void) { self.f = f }; @objc func go() { f() } }
    static func item(_ t: String, _ f: @escaping () -> Void) -> NSMenuItem { let a = Act(f), i = NSMenuItem(title: t, action: #selector(Act.go), keyEquivalent: ""); i.target = a; i.representedObject = a; return i }
    static func make(_ m: AppModel, _ s: [Sample], in t: NSTableView, row: Int) -> NSMenu {
        let u = NSMenu(); guard let f = s.first else { return u }
        u.addItem(item(L("Edit tags, BPM, key…")) { var r = t.rect(ofRow: row); r.origin.x += Cols(r.width).name; r.size.width = 160; Editor.open(m, s, in: t, r) })
        if s.contains(where: { $0.edit != nil }) { u.addItem(item(L("Reset to automatic values")) { m.resetEdits(s) }) }
        u.addItem(.separator())
        u.addItem(item(L(m.likes.contains(f.path) ? "Unlike" : "Like")) { let on = m.likes.contains(f.path); for x in s where m.likes.contains(x.path) == on { m.like(x) } })
        let c = NSMenuItem(title: L("Add to collection"), action: nil, keyEquivalent: ""), sub = NSMenu()
        for k in m.user.collections { sub.addItem(item(k.name) { m.add(s, to: k.id) }) }
        if !m.user.collections.isEmpty { sub.addItem(.separator()) }
        sub.addItem(item(L("New collection…")) { if let n = Prompt.text(L("Collection name")) { m.newCollection(n, with: s) } }); c.submenu = sub; u.addItem(c)
        if case .collection(let id) = m.place { u.addItem(item(L("Remove from this collection")) { m.removeFromCollection(s, id) }) }
        u.addItem(.separator())
        u.addItem(item(L("Show whole pack")) { m.openPack(f.packID) })
        u.addItem(item(L("Show in Finder")) { m.reveal(f) }); u.addItem(item(L("Copy file")) { m.copyFiles(s) })
        return u
    }
}
enum Prompt {
    static func text(_ title: String) -> String? {
        let a = NSAlert(); a.messageText = title; a.addButton(withTitle: L("Create")); a.addButton(withTitle: L("Cancel"))
        let f = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24)); a.accessoryView = f; a.window.initialFirstResponder = f
        guard a.runModal() == .alertFirstButtonReturn else { return nil }
        let t = f.stringValue.trimmingCharacters(in: .whitespaces); return t.isEmpty ? nil : t
    }
}

struct SampleTable: NSViewRepresentable {
    @ObservedObject var model: AppModel
    let version: Int
    func makeCoordinator() -> Co { Co(model) }
    func makeNSView(context: Context) -> NSScrollView {
        let t = Table(), c = NSTableColumn(identifier: .init("s")), sv = NSScrollView(), co = context.coordinator
        c.resizingMask = .autoresizingMask; t.addTableColumn(c); t.headerView = nil; t.rowHeight = RowView.height; t.intercellSpacing = .zero; t.style = .plain
        t.backgroundColor = C.bg; t.allowsMultipleSelection = true; t.columnAutoresizingStyle = .uniformColumnAutoresizingStyle; t.focusRingType = .none
        t.model = model; t.dataSource = co; t.delegate = co; t.onClick = { [weak co] r, e in co?.click(r, e) }
        t.setDraggingSourceOperationMask(.copy, forLocal: false); t.setDraggingSourceOperationMask([], forLocal: true); t.setAccessibilityLabel(L("Sample list"))
        sv.documentView = t; sv.hasVerticalScroller = true; sv.backgroundColor = C.bg; sv.drawsBackground = true; sv.scrollerStyle = .overlay
        co.table = t; co.bind(); return sv
    }
    func updateNSView(_ v: NSScrollView, context: Context) { context.coordinator.update(version) }

    final class Co: NSObject, NSTableViewDataSource, NSTableViewDelegate {
        let m: AppModel; weak var table: Table?; var seen = -1, rows = [Sample](), bag = [Any]()
        init(_ m: AppModel) { self.m = m }
        func bind() {
            m.scrollTo = { [weak self] i in guard let t = self?.table, i < t.numberOfRows else { return }; t.selectRowIndexes([i], byExtendingSelection: false); t.scrollRowToVisible(i) }
            m.focusList = { [weak self] in guard let t = self?.table else { return }; t.window?.makeFirstResponder(t) }
            bag.append(m.player.objectWillChange.sink { [weak self] in DispatchQueue.main.async { self?.touch() } })
        }
        private var last: String?
        /// 재생 중인 행만 다시 그립니다
        func touch() {
            guard let t = table else { return }; let cur = m.player.current?.path
            t.enumerateAvailableRowViews { r, i in guard i < self.rows.count, let v = r.view(atColumn: 0) as? RowView else { return }; if v.s?.path == cur || v.s?.path == self.last { v.needsDisplay = true } }
            last = cur
        }
        func update(_ v: Int) {
            guard v != seen, let t = table else { return }; seen = v
            let same = rows.count == m.results.count && zip(rows, m.results).allSatisfy { $0 === $1 }
            rows = m.results
            if same { t.enumerateAvailableRowViews { r, _ in r.view(atColumn: 0).map { ($0 as? NSView)?.needsDisplay = true } }; return }
            t.reloadData()
            if let p = m.selected, let i = rows.firstIndex(where: { $0.path == p }) { t.selectRowIndexes([i], byExtendingSelection: false) } else { t.deselectAll(nil); if !rows.isEmpty { t.scrollRowToVisible(0) } }
        }
        func numberOfRows(in: NSTableView) -> Int { rows.count }
        func tableView(_ t: NSTableView, rowViewForRow r: Int) -> NSTableRowView? { PlainRow() }
        func tableView(_ t: NSTableView, viewFor c: NSTableColumn?, row: Int) -> NSView? {
            let id = NSUserInterfaceItemIdentifier("row"), v = t.makeView(withIdentifier: id, owner: nil) as? RowView ?? { let v = RowView(); v.identifier = id; return v }()
            v.model = m; v.s = rows[row]; v.hover = false; v.toolTip = rows[row].path; v.needsDisplay = true; return v
        }
        func tableView(_ t: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
            if Player.silent { SelfCheck.dragRows.append(row); return nil }   // 점검 모드에서는 실제로 끌지 않음
            return m.exportURL(rows[row]) as NSURL
        }
        func tableView(_ t: NSTableView, draggingSession: NSDraggingSession, willBeginAt: NSPoint, forRowIndexes: IndexSet) { table?.dragged = true }
        func click(_ row: Int, _ e: NSEvent) {
            guard let t = table, row < rows.count else { return }
            let s = rows[row]; if e.modifierFlags.contains(.command) || e.modifierFlags.contains(.shift) { return }
            if t.selectedRowIndexes != [row] { t.selectRowIndexes([row], byExtendingSelection: false) }
            guard let v = t.view(atColumn: 0, row: row, makeIfNecessary: false) as? RowView else { return }
            let p = v.convert(e.locationInWindow, from: nil), c = Cols(v.bounds.width)
            if p.x >= c.more - 4 { m.selected = s.path; RowMenu.make(m, [s], in: t, row: row).popUp(positioning: nil, at: NSPoint(x: c.more, y: 44), in: v) }
            else if p.x >= c.like - 3 { m.like(s) }
            else if let g = v.tagRects.first(where: { $0.0.contains(p) }) { m.toggleTag(g.1) }
            else if v.packRect.contains(p) { m.openPack(s.packID) }
            else if p.x >= c.wave && p.x <= c.wave + c.waveW { m.listen(s, from: Double((p.x - c.wave) / c.waveW)) }
            else if p.x >= c.play - 6 && p.x < c.name { m.press(s) }
            else { m.audition(s) }
        }
        func tableViewSelectionDidChange(_ n: Notification) { if let t = table, t.selectedRow >= 0, t.selectedRow < rows.count, t.selectedRowIndexes.count == 1 { let p = rows[t.selectedRow].path; if m.selected != p { DispatchQueue.main.async { self.m.selected = p } } } }
    }
}
