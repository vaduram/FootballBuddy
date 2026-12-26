import AppCore
import SwiftUI

/// "Watch screen": what the watch shows while it records, per kind, with a drawn watch that follows every change.
struct LiveScreenSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var kind = LiveScreenKind.match
    @State private var showsInfo = false

    private var layout: LiveScreenLayout { model.settings.liveScreens[kind] }

    var body: some View {
        let s = LiveScreenStrings.current
        let layout = model.settings.liveScreens[kind]
        List {
            Section {
                Picker(s.title, selection: $kind) {
                    ForEach(LiveScreenKind.allCases) { Text(verbatim: s.kind($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                LiveScreenPreview(layout: layout)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            Section {
                ForEach(layout.fields) { field in
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(verbatim: s.name(field, in: kind))
                            if field == layout.fields.first {
                                Text(verbatim: s.bigNumber).font(.footnote).foregroundStyle(Theme.accent)
                            }
                        }
                        Spacer()
                        rowButton("minus.circle.fill", label: "\(s.hide): \(s.name(field, in: kind))", tint: Theme.heart) {
                            $0.remove(field)
                        }
                        .disabled(!layout.canRemove)
                    }
                }
                .onMove { source, destination in change { $0.move(from: source, to: destination) } }
                if layout.fields.contains(.kicks) && !model.settings.collectKickData {
                    Button {
                        model.settingsScrollTarget = "kickdata"
                        dismiss()
                    } label: {
                        HStack {
                            Text(verbatim: s.needsKicks).foregroundStyle(Theme.secondary)
                            Spacer()
                            Text(verbatim: s.turnOn).foregroundStyle(Theme.accent)
                        }
                        .font(.footnote)
                    }
                    .buttonStyle(.borderless)
                }
            } header: {
                Text(verbatim: s.shown)
            }

            if !layout.hidden.isEmpty {
                Section {
                    ForEach(layout.hidden) { field in
                        HStack {
                            Text(verbatim: s.name(field, in: kind))
                            Spacer()
                            rowButton("plus.circle.fill", label: "\(s.add): \(s.name(field, in: kind))", tint: Theme.accent) {
                                $0.add(field)
                            }
                        }
                    }
                } header: {
                    Text(verbatim: s.hidden)
                }
            }

            Section {
                Button(s.reset) {
                    change { $0 = LiveScreenLayout(kind: kind) }
                }
                .buttonStyle(.borderless)
                .disabled(layout.fields == kind.defaultFields)
            }
        }
        // Always on: the drag handles are how the order changes.
        .environment(\.editMode, .constant(.active))
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(s.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsInfo = true
                } label: {
                    Image(systemName: "info.circle")
                }
                .accessibilityLabel(Text(verbatim: s.info))
                .popover(isPresented: $showsInfo) {
                    Text(verbatim: s.kicksInfo)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: 260)
                        .padding()
                        .presentationCompactAdaptation(.popover)
                }
            }
        }
    }

    private func change(_ edit: (inout LiveScreenLayout) -> Void) {
        var next = layout
        edit(&next)
        model.update { $0.liveScreens[kind] = next }
    }

    private func rowButton(_ symbol: String, label: String, tint: Color,
                           edit: @escaping (inout LiveScreenLayout) -> Void) -> some View {
        Button {
            change(edit)
        } label: {
            Image(systemName: symbol).font(.title3).foregroundStyle(tint)
                .frame(minWidth: 44, minHeight: 32)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(Text(verbatim: label))
    }
}

/// The watch's pages side by side with example numbers, laid out as `LiveScreenViews.swift` on the watch does.
private struct LiveScreenPreview: View {
    let layout: LiveScreenLayout

    var body: some View {
        let pages = layout.pages()
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                face {
                    if let field = pages.big {
                        number(field, size: 38, color: Theme.accentFill)
                    }
                    grid(pages.grid)
                }
                ForEach(Array(pages.more.enumerated()), id: \.offset) { _, fields in
                    face { grid(fields) }
                }
            }
            .padding(.vertical, 4)
            .containerRelativeFrame(.horizontal) { width, _ in max(width, CGFloat(pages.more.count + 1) * 180) }
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: LiveScreenStrings.current.preview))
        .accessibilityValue(Text(verbatim: layout.fields.map { LiveScreenStrings.current.name($0, in: layout.kind) }
            .joined(separator: ", ")))
    }

    private func face<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4, content: content)
            .padding(14)
            .frame(width: 170, height: 205, alignment: .leading)
            .background(.black, in: RoundedRectangle(cornerRadius: 40))
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Theme.secondary.opacity(0.5), lineWidth: 3))
    }

    private func grid(_ fields: [LiveField]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                  alignment: .leading, spacing: 4) {
            ForEach(fields) { number($0, size: 19, color: .white) }
        }
    }

    private func number(_ field: LiveField, size: CGFloat, color: Color) -> some View {
        let text = LiveFieldText(field, kind: layout.kind, metrics: .example)
        return VStack(alignment: .leading, spacing: -2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: text.value)
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(field == .heartRate ? Theme.heartFill : color)
                if let unit = text.unit {
                    Text(verbatim: unit).font(.system(size: 9)).foregroundStyle(.gray)
                }
            }
            // The example heart rate shown in zone 4, coloured as on the watch.
            Text(verbatim: field == .heartRate ? "\(LiveScreenStrings.current.zone) 4"
                                               : LiveScreenStrings.current.caption(field, in: layout.kind))
                .font(.system(size: 9))
                .padding(.horizontal, field == .heartRate ? 4 : 0)
                .foregroundStyle(field == .heartRate ? Theme.onAccent : .gray)
                .background(field == .heartRate ? Theme.heartZones[3] : .clear, in: Capsule())
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }
}
