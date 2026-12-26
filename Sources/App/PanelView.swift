import SwiftUI

struct PanelView: View {
    @ObservedObject var model: PanelModel

    var body: some View {
        VStack(spacing: 12) {
            header
            screen
            list
            footer
        }
        .padding(16)
        .frame(width: 440, height: 560)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22).fill(Theme.chassis)
                RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.chassisEdge, lineWidth: 2)
            }
        )
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("CLACK").font(Theme.mono(17, .heavy)).tracking(5).foregroundColor(Theme.ink)
            Spacer()
            Text(model.paused ? "PAUSED" : "\(model.total) SAVED")
                .font(Theme.mono(10, .semibold)).foregroundColor(Theme.faded)
            Circle()
                .fill(model.copiedID != nil ? Theme.accent : (model.paused ? Theme.keySide : Color.green))
                .frame(width: 9, height: 9)
                .shadow(color: model.copiedID != nil ? Theme.accent : Color.clear, radius: 6)
        }
    }

    private var screen: some View {
        HStack(spacing: 8) {
            Text(">").font(Theme.mono(15, .bold)).foregroundColor(Theme.screenInk)
            SearchField(model: model).frame(height: 20)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.screen))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.ink.opacity(0.55), lineWidth: 2))
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    if model.clips.isEmpty {
                        Text(model.total == 0 ? "Copy something.\nIt lands here." : "No match.")
                            .font(Theme.mono(13))
                            .foregroundColor(Theme.faded)
                            .multilineTextAlignment(.center)
                            .padding(.top, 80)
                    }
                    ForEach(Array(model.clips.enumerated()), id: \.element.id) { index, clip in
                        ClipCard(model: model, clip: clip, index: index).id(clip.id)
                    }
                }
                .padding(.horizontal, 2)
                .padding(.bottom, 6)
            }
            .onChange(of: model.scrollRequest) { _, _ in
                if model.clips.indices.contains(model.selected) {
                    proxy.scrollTo(model.clips[model.selected].id)
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            hint("return", "paste")
            hint("cmd 1-9", "quick")
            hint("cmd P", "pin")
            hint("esc", "close")
        }
    }

    private func hint(_ key: String, _ action: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(Theme.mono(9, .bold))
                .foregroundColor(Theme.ink)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Keycap(fill: Theme.keyTop, depth: 2, radius: 4))
            Text(action).font(Theme.mono(9)).foregroundColor(Theme.faded)
        }
    }
}

struct ClipCard: View {
    @ObservedObject var model: PanelModel
    let clip: Clip
    let index: Int

    var body: some View {
        let selected = model.selected == index
        let copied = model.copiedID == clip.id
        let depth: CGFloat = copied ? 1 : 4

        HStack(alignment: .top, spacing: 10) {
            Text(index < 9 ? "\(index + 1)" : "·")
                .font(Theme.mono(11, .bold))
                .foregroundColor(selected ? Color.white : Theme.faded)
                .frame(width: 20, height: 20)
                .background(RoundedRectangle(cornerRadius: 5).fill(selected ? Theme.accent : Theme.chassis))

            VStack(alignment: .leading, spacing: 5) {
                Text(preview(clip.text))
                    .font(Theme.mono(12))
                    .foregroundColor(Theme.ink)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(caption)
                    .font(Theme.mono(9))
                    .foregroundColor(Theme.faded)
                    .lineLimit(1)
            }

            VStack(spacing: 6) {
                iconButton(clip.pinned ? "pin.fill" : "pin", visible: clip.pinned || selected,
                           tint: clip.pinned ? Theme.accent : Theme.faded) { model.togglePin(clip.id) }
                iconButton("xmark", visible: selected, tint: Theme.faded) { model.delete(clip.id) }
            }
            // A click on an icon that is not showing yet selects the card. It must not paste it.
            .contentShape(Rectangle())
            .onTapGesture { if model.copiedID == nil { model.selected = index } }
        }
        .padding(10)
        .background(Keycap(fill: selected ? Theme.keyHot : Theme.keyTop, depth: depth))
        .overlay(stamp(visible: copied))
        .offset(y: copied ? 3 : 0)
        .animation(model.effects ? Animation.spring(response: 0.16, dampingFraction: 0.55) : nil, value: copied)
        .contentShape(Rectangle())
        .onContinuousHover { phase in if case .active = phase { model.hover(index) } }
        .onTapGesture { model.copy(at: index) }
    }

    private func stamp(visible: Bool) -> some View {
        Text(model.stamp)
            .font(Theme.mono(20, .heavy))
            .tracking(3)
            .foregroundColor(Theme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(Theme.keyHot.opacity(0.92))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.accent, lineWidth: 3))
            .rotationEffect(.degrees(-8))
            .scaleEffect(visible || !model.effects ? 1 : 2.2)
            .opacity(visible ? 1 : 0)
            .animation(model.effects ? Animation.spring(response: 0.2, dampingFraction: 0.6) : nil, value: visible)
            .allowsHitTesting(false)
    }

    private func iconButton(_ symbol: String, visible: Bool, tint: Color,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(tint)
                .frame(width: 18, height: 18)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(visible ? 1 : 0)
        .disabled(!visible)
    }

    private func preview(_ text: String) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(240))
    }

    private var caption: String {
        var parts = [age(clip.date)]
        if let source = clip.source { parts.append(source) }
        let count = clip.text.count
        parts.append(count == 1 ? "1 char" : "\(count) chars")
        return parts.joined(separator: "  /  ")
    }

    private func age(_ date: Date) -> String {
        let seconds = Int(Date().timeIntervalSince(date))
        if seconds < 60 { return "just now" }
        if seconds < 3600 { return "\(seconds / 60)m ago" }
        if Calendar.current.isDateInToday(date) { return "\(seconds / 3600)h ago" }
        if Calendar.current.isDateInYesterday(date) { return "yesterday" }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
