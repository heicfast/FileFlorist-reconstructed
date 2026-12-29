import AppKit
import SwiftUI
import TidyCore

// Tidy/CleanupView.swift — the Clean Up page: what can go, why, and a way to
// set it aside or trash it.
// Evidence: body getter 0x1000c3e90 and the closure type trees (every
// closure symbol carries its whole view tree; the full chain is spelled out in
// the witness-table type at 0x1007612d0/0x1007612e8):
//   ScrollView { LazyVStack(alignment: .leading, spacing: 18) {
//       VStack<(MixedTitle, Text)>                                  // header (0x1000c64d8)
//       TupleView<(SeasonVignette.padding(.top, 12), tipsCard)>?   // while idle + empty
//       VStack<(HStack<(Text, Text?, Spacer, Button?)>, ForEach<SimilarPhotos, URL>)>.transition?
//       ForEach<[(title, accent, items)], String, VStack<…>.transition(.opacity)>
//   }.padding(.horizontal, 40).padding(.top, 26).padding(.bottom, 44).frame(maxWidth: 980, alignment: .center) }
//   .frame(maxWidth: .infinity, alignment: .center)   // _FlexFrameLayout 0x1000c55a8 (w4 = +inf)
//   .background(StudioCanvas())
//   .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)   // 0x1000c4b90 (w0 = 2)
//   .toolbar(removing: .title)                                  // 0x1000c4c1c
//   .toolbar { ToolbarItem { Button { findCleanup() } label: { Label("Look Again", systemImage: "arrow.clockwise") }.disabled(lookingForCleanup) } }  // 0x1000ca498-0x1000ca92c
//   .confirmationDialog(…, isPresented: Binding(get: { !trashing.isEmpty }, set: { if !$0 { trashing = [] } })) { Button("Move to Trash", role: .destructive) } message: { Text(…) }   // 0x1000c5128
// Field reads (ObservationRegistrar.access + field-offset loads): cleanup 0x1000c4188, similar 0x1000c41fc,
// lookingForCleanup 0x1000c4740 (tbz → tips = !lookingForSimilar 0x1000c5188), the tips flag in [x19+0x34]:
// tips = cleanup.isEmpty && similar.isEmpty && !lookingForCleanup && !lookingForSimilar;
// the similar shelf shows when !sections.isEmpty || lookingForSimilar (0x1000c6030/0x1000c60bc).

struct CleanupView: View {
    @Environment(AppModel.self) private var _model
    @State private var trashing: [CleanupItem] = []

    var body: some View {
        let items = _model.cleanup
        let groups = _model.similar
        var sections: [(title: String, accent: String, items: [CleanupItem])] = []
        let installed = items.filter { if case .installed = $0.reason { return true }; return false }
        if !installed.isEmpty { sections.append(("Installers for apps you ", "have", installed)) }
        let large = items.filter { $0.reason == .large }
        if !large.isEmpty { sections.append(("Very ", "large", large)) }
        let untouched = items.filter { if case .untouched = $0.reason { return true }; return false }
        if !untouched.isEmpty { sections.append(("Not opened in ", "months", untouched)) }
        let bytes = items.reduce(0) { $0 + $1.size }
        let showTips = items.isEmpty && groups.isEmpty && !_model.lookingForCleanup && !_model.lookingForSimilar
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    MixedTitle(before: items.isEmpty ? "Nothing to " : "A little ",
                               accent: items.isEmpty ? "clear" : "lighter",
                               after: "", size: 34, localizesAccent: true, translated: true)
                    Text(_model.lookingForCleanup
                         ? "Looking through your folders…"
                         : items.isEmpty
                            ? "Nothing here needs you right now."
                            : "\(items.count) files, \(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)) in all, you may not need. Set them aside in an “\(Cleanup.folderName)” folder, or move them to the Trash. Undo is in History either way.")
                        .font(.system(size: 13.5 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
                if showTips {
                    // 0x1000c59b8: SeasonVignette(width: 200) (x9 = 200.0) with Edge.Set.top + 12.
                    SeasonVignette(width: 200)
                        .padding(.top, 12)
                    // What Clean Up watches for — a statically emitted constant in
                    // the original (array storage 0x10071eda8, four
                    // (symbol, title, detail) triples, no symbol of its own).
                    let tips: [(symbol: String, title: String, detail: String)] = [
                        ("shippingbox", "Installers you've used", "Disk images and installers for apps already on this Mac."),
                        ("externaldrive", "Very large files", "Big files you may have forgotten, biggest first."),
                        ("clock.arrow.circlepath", "Files left alone", "Downloads nobody has opened in a long while."),
                        ("photo.stack", "Bursts and look-alikes", "Near-identical photos, each with its best shot picked out."),
                    ]
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .center, spacing: 10) {
                            Bloom(size: 22, open: true)
                            Text("What Clean Up watches for")
                                .font(.custom("HiraginoSans-W6", fixedSize: 13 * Studio.textScale))
                                .foregroundStyle(Studio.ink)
                        }
                        .padding(.bottom, 10)
                        ForEach(Array(tips.enumerated()), id: \.offset) { offset, tip in
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: tip.symbol)
                                    .font(.system(size: 13 * Studio.textScale, weight: .medium))
                                    .foregroundStyle(Studio.accentText)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tip.title.localized)
                                        .font(.system(size: 13 * Studio.textScale, weight: .semibold))
                                        .foregroundStyle(Studio.ink)
                                    Text(tip.detail.localized)
                                        .font(.system(size: 12 * Studio.textScale))
                                        .foregroundStyle(Studio.muted)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(.vertical, 9)
                            if offset < 3 {
                                Divider().opacity(0.5)
                            }
                        }
                    }
                    .padding(.all, 18)
                    .frame(maxWidth: 520, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Studio.card))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Studio.cardBorder, lineWidth: 0.5))
                    .padding(.top, 18)
                    .transition(.opacity)
                }
                if !sections.isEmpty || _model.lookingForSimilar {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            (Text("Similar photos, keep the ")
                                .font(.custom("HiraMinProN-W6", fixedSize: 17))
                                .foregroundStyle(Studio.ink)
                                + Text("best")
                                    .font(.custom("HiraMinProN-W3", fixedSize: 18))
                                    .foregroundStyle(Studio.serif))
                            if _model.lookingForSimilar {
                                Text("Looking at each photo…")
                                    .font(.system(size: 12 * Studio.textScale))
                                    .foregroundStyle(Studio.muted)
                            }
                            Spacer()
                            if _model.similar.count > 1 {
                                Button("Keep the Best of Each") {
                                    for set in _model.similar { _model.keepBest(set) }
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        ForEach(_model.similar, id: \.best) { set in
                            SimilarRow(set: set)
                                .transition(.asymmetric(insertion: .offset(x: 18, y: 26).combined(with: .opacity),
                                                         removal: .scale(scale: 0.94, anchor: .center).combined(with: .opacity)))
                        }
                    }
                    .transition(.opacity)
                }
                ForEach(sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center) {
                            (Text(section.title)
                                .font(.system(size: 17 * Studio.textScale, weight: .bold))
                                .foregroundStyle(Studio.ink)
                                + Text(section.accent)
                                    .font(.custom("HiraMinProN-W3", fixedSize: 18))
                                    .foregroundStyle(Studio.serif))
                            Spacer()
                            Button("Set All Aside") { _model.setAside(section.items, toTrash: false) }
                                .buttonStyle(.borderless)
                            Button("Move All to Trash…") { trashing = section.items }
                                .buttonStyle(.borderless)
                        }
                        ForEach(section.items, id: \.url) { item in
                            CleanupRow(item: item) { trashing = [item] }
                                .transition(.asymmetric(insertion: .offset(x: 18, y: 26).combined(with: .opacity),
                                                         removal: .scale(scale: 0.94, anchor: .center).combined(with: .opacity)))
                        }
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 40)
            .padding(.top, 26)
            .padding(.bottom, 44)
            .frame(maxWidth: 980, alignment: .center)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .background(StudioCanvas())
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem {
                Button {
                    _model.findCleanup()
                } label: {
                    Label("Look Again", systemImage: "arrow.clockwise")
                }
                .disabled(_model.lookingForCleanup)
            }
        }
        .confirmationDialog(
            trashing.count == 1
                ? "Move “\(trashing[0].url.lastPathComponent)” to the Trash?"
                : "Move \(trashing.count) files to the Trash?",
            isPresented: Binding(get: { !trashing.isEmpty }, set: { if !$0 { trashing = [] } })
        ) {
            Button("Move to Trash", role: .destructive) { _model.setAside(trashing, toTrash: true) }
        } message: {
            Text("You can put them back from History, or from the Trash, until you empty it.")
        }
    }

}

/// One file that could go (body 0x1000cd35c, content closure 0x1000cd6d8):
/// HStack(alignment: .center, spacing: 14) { FileTile(url:size: 40), VStack(alignment: .leading, spacing: 3) {
/// Text(name).font(system 13.5×scale semibold).foregroundStyle(ink).lineLimit(1).truncationMode(.middle),
/// Text("\(…) · in \(folder)").font(system 12×scale).foregroundStyle(muted) }, Spacer(),
/// Button("Set Aside").buttonStyle(PillButtonStyle()).opacity(hovering ? 1 : 0.7),
/// Button { trash() } label: { Image(systemName: "trash") }.buttonStyle(.plain).help("Move to Trash") }
/// .padding(12).studioCard(highlighted: hovering).contentShape(Rectangle()).onHover { withAnimation(snap) { hovering = $0 } } (chain 0x1000d10ec)
/// .onTapGesture(count: 2) { preview(item.url, among: cleanup.map(\.url), at: nil) }
/// .contextMenu { Button("Show in Finder") }   // 0x1000ceb4c: NSWorkspace sharedWorkspace, activate… directly
/// The second line is [explanation, size when reason != .alike].joined(separator: " · ") + " · in "
/// + url.deletingLastPathComponent().lastPathComponent (0x1000ce344-0x1000ce540; the size comes from
/// ByteCountFormatter.string(fromByteCount:countStyle: .file) at 0x1000ce3f8-0x1000ce424).
private struct CleanupRow: View {
    let item: CleanupItem
    let trash: () -> ()
    @Environment(AppModel.self) private var _model
    @State private var hovering = false

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            FileTile(url: item.url, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.url.lastPathComponent)
                    .font(.system(size: 13.5 * Studio.textScale, weight: .semibold))
                    .foregroundStyle(Studio.ink)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(secondLine)
                    .font(.system(size: 12 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            Spacer()
            Button("Set Aside") { _model.setAside([item], toTrash: false) }
                .buttonStyle(PillButtonStyle())
                .opacity(hovering ? 1 : 0.7)
            Button {
                trash()
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(Studio.muted)
            }
            .buttonStyle(.plain)
            .help("Move to Trash")
        }
        .padding(12)
        .studioCard(highlighted: hovering)
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(Studio.snap) { self.hovering = hovering }
        }
        .onTapGesture(count: 2) {
            _model.preview(item.url, among: _model.cleanup.map(\.url), at: nil)
        }
        .contextMenu {
            Button("Show in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([item.url])
            }
        }
    }

    /// "Left over from installing X · 1.2 GB · in Downloads" — the size is
    /// left out for near copies (whose size is 0).
    private var secondLine: String {
        var parts = [item.explanation]
        switch item.reason {
        case .installed, .untouched, .large:
            parts.append(ByteCountFormatter.string(fromByteCount: item.size, countStyle: .file))
        case .alike:
            break
        }
        return "\(parts.joined(separator: " · ")) · in \(item.url.deletingLastPathComponent().lastPathComponent)"
    }
}

/// One burst of near-identical photos (body 0x1000cafb8, content closure 0x1000cb1d0):
/// HStack(alignment: .center, spacing: 16) {
///   FileTile(url: set.best, size: 64).overlay(alignment: .topLeading) { Hanko(text: "選", size: 18, stamps: false).offset(y: -6) }
///     .onTapGesture(count: 2) { preview(set.best, among: set.all, at: nil) }.help("The best shot: \(name)"),
///   VStack(alignment: .leading, spacing: 6) { Text(name).font(HiraginoSans-W5 13×scale).foregroundStyle(ink).lineLimit(1).truncationMode(.middle),
///     HStack(alignment: .center, spacing: 6) { ForEach(set.others.prefix(7), id: \.self) { FileTile(url:size: 34).opacity(0.6)
///       .onTapGesture(count: 2) { preview }.help(name) }, if others.count >= 8 { Text("+\(count - 7)").font(HiraginoSans-W4 12 monospacedDigit) } },
///     Text(others.count == 1 ? "1 near copy" : "\(count) near copies").font(system 11.5×scale).foregroundStyle(muted) }
///     .help("The best shot: \(name)"),
///   Spacer(), Button("Keep All").buttonStyle(PillButtonStyle()), Button("Keep the Best").buttonStyle(.plain).help("Set the others aside in “Old files”. Undo is in History.") }
/// .padding(12).studioCard(highlighted: hovering).onHover { withAnimation(snap) { hovering = $0 } }   // chain 0x1000d1c50
private struct SimilarRow: View {
    let set: SimilarPhotos
    @Environment(AppModel.self) private var _model
    @State private var hovering = false

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            FileTile(url: set.best, size: 64)
                .overlay(alignment: .topLeading) {
                    Hanko(text: "選", size: 18, stamps: false)
                        .offset(y: -6)
                }
                .onTapGesture(count: 2) {
                    _model.preview(set.best, among: set.all, at: nil)
                }
                .help("The best shot: \(set.best.lastPathComponent)")
            VStack(alignment: .leading, spacing: 6) {
                Text(set.best.lastPathComponent)
                    .font(.custom("HiraginoSans-W5", fixedSize: 13 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                    .lineLimit(1)
                    .truncationMode(.middle)
                HStack(alignment: .center, spacing: 6) {
                    ForEach(set.others.prefix(7), id: \.self) { other in
                        FileTile(url: other, size: 34)
                            .opacity(0.6)
                            .onTapGesture(count: 2) {
                                _model.preview(other, among: set.all, at: nil)
                            }
                            .help(other.lastPathComponent)
                    }
                    if set.others.count >= 8 {
                        Text("+\(set.others.count - 7)")
                            .font(.custom("HiraginoSans-W4", fixedSize: 12).monospacedDigit())
                            .foregroundStyle(Studio.muted)
                    }
                }
                Text(set.others.count == 1 ? "1 near copy" : "\(set.others.count) near copies")
                    .font(.system(size: 11.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            .help("The best shot: \(set.best.lastPathComponent)")
            Spacer()
            Button("Keep All") { _model.keepAll(set) }
                .buttonStyle(PillButtonStyle())
            Button("Keep the Best") { _model.keepBest(set) }
                .buttonStyle(.plain)
                .help("Set the others aside in “\(Cleanup.folderName)”. Undo is in History.")
        }
        .padding(12)
        .studioCard(highlighted: hovering)
        .onHover { hovering in
            withAnimation(Studio.snap) { self.hovering = hovering }
        }
    }
}
