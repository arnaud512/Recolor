import Foundation
import Testing
@testable import Recolor

/// Each test gets its own UserDefaults suite and a Model without services (no windows, observers or shortcuts).
@Suite struct ModelTests {
    let defaults: UserDefaults
    init() {
        defaults = UserDefaults(suiteName: "RecolorTests-\(UUID().uuidString)")!
    }
    func model() -> Model { Model(defaults: defaults, services: false) }

    @Test func firstLaunchDefaults() {
        let m = model()
        #expect(m.enabled)
        #expect(!m.fullScreen)
        #expect(m.apps.isEmpty)
        #expect(m.custom.isEmpty)
        #expect(m.global == FilterSetting(filter: "deuteranopia", intensity: 1))
        #expect(m.tracker == nil)
        #expect(m.settingsScope == nil)
    }

    @Test func toggleAddsThenRemovesAndKeepsTheOwnSetting() {
        let m = model()
        m.toggle("com.example.a")
        m.toggle("com.example.b")
        #expect(m.apps == ["com.example.a", "com.example.b"])
        m.custom["com.example.a"] = FilterSetting(filter: "tritanopia", intensity: 0.4)
        m.toggle("com.example.a")
        #expect(m.apps == ["com.example.b"])
        #expect(m.custom["com.example.a"] != nil)
    }

    @Test func settingForAnAppIsItsOwnOrTheGlobalOne() {
        let m = model()
        let own = FilterSetting(filter: "protanopia", intensity: 0.3, method: .daltonize)
        m.custom["com.example.a"] = own
        #expect(m.setting(for: "com.example.a") == own)
        #expect(m.setting(for: "com.example.b") == m.global)
    }

    @Test func everyChangeIsSavedAndReloaded() {
        let m = model()
        m.enabled = false
        m.fullScreen = true
        m.apps = ["com.example.a"]
        m.global = FilterSetting(filter: "grayscale", intensity: 0.42, method: .simulate)
        m.custom = ["com.example.a": FilterSetting(filter: "tritanopia", intensity: 0.8)]
        let again = model()
        #expect(!again.enabled)
        #expect(again.fullScreen)
        #expect(again.apps == ["com.example.a"])
        #expect(again.global == FilterSetting(filter: "grayscale", intensity: 0.42, method: .simulate))
        #expect(again.custom == ["com.example.a": FilterSetting(filter: "tritanopia", intensity: 0.8)])
    }

    /// Settings saved by older versions: removed filter (greenToBlue), no method field.
    @Test func migratesOldSettings() {
        defaults.set(Data(#"{"filter":"greenToBlue","intensity":0.5}"#.utf8), forKey: "global")
        defaults.set(Data(#"{"com.example.a":{"filter":"greenToBlue","intensity":1},"com.example.b":{"filter":"protanopia","intensity":0.7}}"#.utf8), forKey: "custom")
        let m = model()
        #expect(m.global == FilterSetting(filter: "deuteranopia", intensity: 1))
        #expect(m.custom == ["com.example.b": FilterSetting(filter: "protanopia", intensity: 0.7)])
        #expect(m.custom["com.example.b"]?.method == nil)
    }

    @Test func unreadableSettingsFallBack() {
        defaults.set(Data("not json".utf8), forKey: "global")
        #expect(model().global == FilterSetting(filter: "deuteranopia", intensity: 1))
    }

    @Test func iconState() {
        let m = model()
        #expect(m.iconState == .on)
        m.toggle("com.example.a")
        #expect(m.iconState == .apps)
        m.fullScreen = true
        #expect(m.iconState == .wholeScreen)
        m.enabled = false
        #expect(m.iconState == .off)
        m.enabled = true
        m.fullScreen = false
        m.toggle("com.example.a")
        #expect(m.iconState == .on)
    }
}

@Suite struct AppInfoTests {
    @Test func unknownAppFallsBackToItsBundleID() {
        #expect(AppInfo.name("com.example.does-not-exist") == "com.example.does-not-exist")
        #expect(!AppInfo.isRunning("com.example.does-not-exist"))
        #expect(AppInfo.icon("com.example.does-not-exist", size: 16).size == NSSize(width: 16, height: 16))
    }

    @Test func knownAppHasANameAndAnIcon() {
        #expect(AppInfo.name("com.apple.finder") == "Finder")
        #expect(AppInfo.isRunning("com.apple.finder"))
        #expect(AppInfo.running().contains("com.apple.finder"))
        #expect(AppInfo.icon("com.apple.finder").size.width > 0)
    }
}

@Suite struct StatusIconTests {
    @Test(arguments: [StatusIcon.State.off, .on, .apps, .wholeScreen])
    func isATemplateImage(state: StatusIcon.State) {
        let img = StatusIcon.image(state)
        #expect(img.isTemplate)
        #expect(img.size == NSSize(width: 20, height: 16))
        #expect(img.cgImage(forProposedRect: nil, context: nil, hints: nil) != nil)
    }
}

import AppKit
