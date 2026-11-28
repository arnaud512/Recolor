import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            FilterSettings().tabItem { Label("Filter", systemImage: "camera.filters") }
            GeneralSettings().tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(width: 640, height: 540)
    }
}

/// Filter, method and intensity, for all apps or for one app's own setting.
private struct FilterSettings: View {
    @Environment(Model.self) private var model

    var body: some View {
        @Bindable var model = model
        let scope = model.settingsScope.flatMap { model.apps.contains($0) ? $0 : nil }
        let own = Binding<Bool>(
            get: { scope.map { model.custom[$0] != nil } ?? true },
            set: { on in if let s = scope { model.custom[s] = on ? model.global : nil } })
        let setting = Binding<FilterSetting>(
            get: { scope.map(model.setting(for:)) ?? model.global },
            set: { new in if let s = scope { model.custom[s] = new } else { model.global = new } })

        Form {
            Section {
                Picker("Setting for", selection: $model.settingsScope) {
                    Label("All apps", systemImage: "square.stack").tag(String?.none)
                    Divider()
                    ForEach(model.apps, id: \.self) { id in
                        Label { Text(verbatim: AppInfo.name(id)) } icon: { Image(nsImage: AppInfo.icon(id, size: 16)) }
                            .tag(String?.some(id))
                    }
                }
                if scope != nil { Toggle("Own setting for this app", isOn: own) }
            } footer: {
                if scope != nil && !own.wrappedValue {
                    Text("This app follows the “All apps” setting.").foregroundStyle(.secondary)
                } else if model.fullScreen {
                    Text("Whole screen is on: the “All apps” setting applies everywhere.").foregroundStyle(.orange)
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Method", selection: Binding(get: { setting.wrappedValue.method ?? .apple },
                                                        set: { setting.wrappedValue.method = $0 })) {
                        ForEach(FilterMethod.allCases, id: \.self) { Text(verbatim: $0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    FilterGrid(setting: setting)
                    IntensitySlider(value: setting.intensity)
                }
                .padding(.vertical, 4)
                .disabled(!own.wrappedValue)
                .opacity(own.wrappedValue ? 1 : 0.5)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Apple: the recipe of the macOS color filters. Daltonization: simulates your vision, then moves what you lose to green and blue; colors you already see well change less (red-green only: Blue/Yellow keeps Apple's recipe). Mild forms (-anomaly): same filter, lower intensity. Tip: keep your app open next to this window, it changes live.")
                    Text("Simulation: shows what a color-blind person sees, to test your apps or to show others how you see. Intensity is the severity: low values for mild forms, 100 % for complete color blindness. Gray simulates achromatopsia.")
                }
                .foregroundStyle(.secondary)
            }

            Section("Not sure which type you have?") {
                Link(destination: URL(string: "https://enchroma.com/pages/test")!) {
                    Label("Take the EnChroma online test (a few minutes)", systemImage: "eye")
                }
                Text("During the test, turn off Recolor (\(Shortcut.toggle)) and the macOS color filter (⌥⌘F5).")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

private struct GeneralSettings: View {
    @Environment(Model.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Toggle(isOn: $model.launchAtLogin) { Label("Open Recolor at login", systemImage: "power") }
            Section("Shortcuts") {
                LabeledContent { Text(verbatim: Shortcut.toggle).monospaced() } label: {
                    Label("Turn Recolor on or off", systemImage: "switch.2")
                }
                LabeledContent { Text(verbatim: Shortcut.frontApp).monospaced() } label: {
                    Label("Filter the app in front, or not", systemImage: "macwindow")
                }
                LabeledContent { Text(verbatim: Shortcut.fullScreen).monospaced() } label: {
                    Label("Turn whole screen mode on or off", systemImage: "display.2")
                }
            }
            Section {
                LabeledContent {
                    Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?")
                } label: { Label("Version", systemImage: "info.circle") }
            } footer: {
                Text("Screenshots and screen sharing show the original colors.").foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
