import SwiftUI

/// Menu bar panel. It is about apps (changed often); the filter lives in the settings window (changed rarely).
struct PanelView: View {
    @Environment(Model.self) private var model
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: "Recolor").font(.headline)
                    ((model.enabled ? Text("On") : Text("Off")) + Text(verbatim: " · \(Shortcut.toggle)"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Enabled", isOn: $model.enabled).toggleStyle(.switch).labelsHidden()
            }
            .padding(14)

            if !Tracker.available {
                Label("Not compatible with this version of macOS", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(.orange)
                    .padding(.horizontal, 14).padding(.bottom, 10)
            }

            Divider()
            AppList()
                .disabled(!model.enabled || model.fullScreen)
                .opacity(model.enabled && !model.fullScreen ? 1 : 0.45)
            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: $model.fullScreen) {
                    HStack {
                        Label("Whole screen", systemImage: "display.2")
                        Spacer()
                        Text(verbatim: Shortcut.fullScreen).font(.caption2).foregroundStyle(.tertiary)
                    }
                }
                Button { openSettingsWindow(model, openSettings, scope: nil) } label: {
                    HStack {
                        Label { Text("Filter: \(filterName) · \(percent)") } icon: { Image(systemName: "camera.filters") }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .disabled(!model.enabled)
            .opacity(model.enabled ? 1 : 0.45)

            Divider()
            HStack {
                Button { openSettingsWindow(model, openSettings, scope: nil) } label: { Label("Settings…", systemImage: "gearshape") }
                Spacer()
                Button { NSApp.terminate(nil) } label: { Label("Quit", systemImage: "power") }
            }
            .buttonStyle(.borderless)
            .padding(14)
        }
        .frame(width: 300)
    }

    private var filterName: String {
        let name = Filter.named(model.global.filter).short
        switch model.global.method {
        case .daltonize: return name + " " + String(localized: "(daltonized)")
        case .simulate: return name + " " + String(localized: "(simulated)")
        default: return name
        }
    }

    private var percent: String { model.global.intensity.formatted(.percent.precision(.fractionLength(0))) }
}

/// Filtered apps first, then the other running apps. Click a row to tick or untick it.
private struct AppList: View {
    @Environment(Model.self) private var model

    var body: some View {
        let others = AppInfo.running().filter { !model.apps.contains($0) }
        let rows = model.apps.count + others.count
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Filtered apps").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Group {
                        if model.fullScreen { Text("Paused: whole screen") } else { Text("\(Shortcut.frontApp): app in front") }
                    }
                    .font(.caption2).foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 4)
                ForEach(model.apps, id: \.self) { AppRow(app: $0, on: true) }
                if !model.apps.isEmpty && !others.isEmpty { Divider().padding(.horizontal, 14).padding(.vertical, 4) }
                ForEach(others, id: \.self) { AppRow(app: $0, on: false) }
            }
            .padding(.bottom, 8)
        }
        .frame(height: min(CGFloat(rows) * 28 + 52, 360))
    }
}

private struct AppRow: View {
    @Environment(Model.self) private var model
    @Environment(\.openSettings) private var openSettings
    let app: String
    let on: Bool
    @State private var hover = false

    var body: some View {
        Button { model.toggle(app) } label: {
            HStack(spacing: 8) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 14)).foregroundStyle(on ? Color.accentColor : .secondary)
                Image(nsImage: AppInfo.icon(app)).resizable().frame(width: 18, height: 18)
                Text(verbatim: AppInfo.name(app)).lineLimit(1).foregroundStyle(AppInfo.isRunning(app) ? .primary : .secondary)
                Spacer()
                if model.lastActiveApp == app { Text("in front").font(.caption2).foregroundStyle(.secondary) }
                if model.custom[app] != nil {
                    Image(systemName: "slider.horizontal.3").font(.caption).foregroundStyle(.secondary).help("Own setting")
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 6).fill(hover ? Color.primary.opacity(0.07) : .clear).padding(.horizontal, 6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .accessibilityAddTraits(on ? .isSelected : [])
        .contextMenu {
            Button("Own setting…") {
                if model.custom[app] == nil { model.custom[app] = model.global }
                if !on { model.toggle(app) }
                openSettingsWindow(model, openSettings, scope: app)
            }
            if model.custom[app] != nil { Button("Back to the global setting") { model.custom[app] = nil } }
            if on { Button("Stop filtering") { model.toggle(app) } }
        }
    }
}

@MainActor func openSettingsWindow(_ model: Model, _ openSettings: OpenSettingsAction, scope: String?) {
    model.settingsScope = scope
    NSApp.activate()
    openSettings()
}

/// Global shortcuts, as shown in the interface (registered in Model).
enum Shortcut {
    static let toggle = "⌃⌥⌘B"
    static let frontApp = "⌃⌥⌘A"
    static let fullScreen = "⌃⌥⌘G"
}
