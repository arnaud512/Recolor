import AppKit
import Carbon
import Observation
import ServiceManagement
import SwiftUI

/// Filter + intensity (0…1).
struct FilterSetting: Codable, Equatable {
    var filter: String
    var intensity: Double
    /// nil = Apple (settings saved before methods existed).
    var method: FilterMethod?
}

/// App state, persisted in UserDefaults (com.qeezon.Recolor), and pushed to the Tracker on every change.
@Observable
final class Model {
    @ObservationIgnored private let defaults: UserDefaults
    /// nil in tests: no filter windows, observers or global shortcuts.
    @ObservationIgnored let tracker: Tracker?
    @ObservationIgnored private var hotKeys: [HotKey] = []

    var enabled: Bool { didSet { defaults.set(enabled, forKey: "enabled"); tracker?.enabled = enabled } }
    /// Whole-screen mode: global setting on every display, per-app filters paused.
    var fullScreen: Bool { didSet { defaults.set(fullScreen, forKey: "fullScreen"); tracker?.fullScreen = fullScreen } }
    var apps: [String] { didSet { defaults.set(apps, forKey: "apps"); tracker?.bundleIDs = Set(apps) } }
    /// Used by every filtered app without a setting of its own, and by whole-screen mode.
    var global: FilterSetting { didSet { save(global, "global"); tracker?.tick() } }
    /// Per-app settings (bundle ID → setting). Kept when the app is unticked.
    var custom: [String: FilterSetting] { didSet { save(custom, "custom"); tracker?.tick() } }
    var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != (SMAppService.mainApp.status == .enabled) else { return }
            if launchAtLogin { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
    /// What the settings window edits: nil = all apps (global), or one app's own setting.
    var settingsScope: String?
    /// Last app brought to the front, other than Recolor (marked "in front" in the panel).
    var lastActiveApp: String?

    /// `services: false` (tests) skips the filter windows, the observers and the global shortcuts.
    init(defaults: UserDefaults = .standard, services: Bool = true) {
        self.defaults = defaults
        tracker = services ? Tracker() : nil
        defaults.register(defaults: ["enabled": true])
        enabled = defaults.bool(forKey: "enabled")
        fullScreen = defaults.bool(forKey: "fullScreen")
        apps = defaults.stringArray(forKey: "apps") ?? []
        // Settings saved with a filter that no longer exists fall back to the default filter.
        let fallback = FilterSetting(filter: Filter.defaultID, intensity: 1)
        let savedGlobal: FilterSetting? = Self.load("global", from: defaults)
        global = savedGlobal.flatMap { Filter.exists($0.filter) ? $0 : nil } ?? fallback
        let savedCustom: [String: FilterSetting] = Self.load("custom", from: defaults) ?? [:]
        custom = savedCustom.filter { Filter.exists($0.value.filter) }
        launchAtLogin = SMAppService.mainApp.status == .enabled
        lastActiveApp = Self.frontmostOther()
        guard let tracker else { return }

        tracker.lutForApp = { [unowned self] app in
            ColorTable.image(setting(for: app))
        }
        tracker.globalLUT = { [unowned self] in ColorTable.image(global) }
        tracker.enabled = enabled
        tracker.fullScreen = fullScreen
        tracker.bundleIDs = Set(apps)
        tracker.start()

        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [unowned self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if let id = app?.bundleIdentifier, id != Bundle.main.bundleIdentifier { lastActiveApp = id }
        }
        let mods = controlKey | optionKey | cmdKey
        hotKeys = [
            HotKey(id: 1, keyCode: kVK_ANSI_B, modifiers: mods) { [unowned self] in
                enabled.toggle()
                let on = enabled
                MainActor.assumeIsolated {
                    HUD.show(icon: Image(nsImage: NSApp.applicationIconImage), title: "Recolor", subtitle: on ? Text("On") : Text("Off"), note: nil)
                }
            },
            HotKey(id: 2, keyCode: kVK_ANSI_A, modifiers: mods) { [unowned self] in
                guard let id = Self.frontmostOther() ?? lastActiveApp else { return }
                toggle(id)
                let note = !enabled ? String(localized: "Recolor is off") : fullScreen ? String(localized: "Whole screen mode is on") : nil
                let filtered = apps.contains(id)
                MainActor.assumeIsolated { HUD.show(app: id, filtered: filtered, note: note) }   // hot keys fire on the main thread
            },
            HotKey(id: 3, keyCode: kVK_ANSI_G, modifiers: mods) { [unowned self] in
                fullScreen.toggle()
                let on = fullScreen, note = enabled ? nil : String(localized: "Recolor is off")
                MainActor.assumeIsolated {
                    HUD.show(icon: Image(systemName: "display.2"), title: String(localized: "Whole screen"),
                             subtitle: on ? Text("On") : Text("Off"), note: note)
                }
            },
        ]
    }

    /// What the menu bar icon shows.
    var iconState: StatusIcon.State {
        !enabled ? .off : fullScreen ? .wholeScreen : apps.isEmpty ? .on : .apps
    }

    func setting(for app: String) -> FilterSetting { custom[app] ?? global }

    /// Ticks or unticks an app. Its own setting, if any, is kept for next time.
    func toggle(_ app: String) {
        if apps.contains(app) { apps.removeAll { $0 == app } } else { apps.append(app) }
    }

    private static func frontmostOther() -> String? {
        let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        return id == Bundle.main.bundleIdentifier ? nil : id
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }
    private static func load<T: Decodable>(_ key: String, from defaults: UserDefaults) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}
