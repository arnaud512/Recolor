import AppKit
import QuartzCore

/// Transparent, click-through window. WindowServer applies the color table to whatever is behind it
/// (private CABackdropLayer + CAFilter "lut", the same mechanism as macOS blur materials). No screen capture.
final class FilterWindow: NSWindow {
    private var backdrop: CALayer?
    private var lut: CGImage?

    init() {
        super.init(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        ignoresMouseEvents = true
        hasShadow = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenAuxiliary]
        sharingType = .none   // screenshots and screen sharing show the original colors (tested)
        let view = NSView()
        view.wantsLayer = true
        contentView = view
    }

    /// WindowServer ignores filter changes on a live backdrop layer, so a new layer replaces the old one.
    func setLUT(_ image: CGImage) {
        guard image !== lut, let root = contentView?.layer,
              let filterClass = NSClassFromString("CAFilter") as? NSObject.Type,
              let layerClass = NSClassFromString("CABackdropLayer") as? CALayer.Type,
              let filter = filterClass.perform(NSSelectorFromString("filterWithType:"), with: "lut")?.takeUnretainedValue() as? NSObject
        else { return }
        lut = image
        filter.setValue(image, forKey: "inputColorMap")
        let layer = layerClass.init()
        layer.setValue(true, forKey: "windowServerAware")
        layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        layer.frame = root.bounds
        layer.filters = [filter]
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let old = backdrop { root.replaceSublayer(old, with: layer) } else { root.addSublayer(layer) }
        CATransaction.commit()
        backdrop = layer
    }
}

/// Keeps one FilterWindow exactly over, and just in front of, each on-screen window of the chosen apps
/// (documents, sheets, panels, menus, popovers).
final class Tracker {
    /// False if a macOS update removed the private classes the filter relies on.
    static let available: Bool = {
        guard let filterClass = NSClassFromString("CAFilter") as? NSObject.Type, NSClassFromString("CABackdropLayer") != nil,
              let types = filterClass.perform(NSSelectorFromString("filterTypes"))?.takeUnretainedValue() as? [String]
        else { return false }
        return types.contains("lut")
    }()

    var bundleIDs: Set<String> = [] { didSet { refreshPIDs() } }
    var enabled = true { didSet { tick() } }
    /// Whole-screen mode: one filter window per display with the global setting; per-app windows are paused.
    var fullScreen = false { didSet { tick() } }
    /// Color table to use for an app (bundle ID).
    var lutForApp: (String) -> CGImage = { _ in ColorTable.image(FilterSetting(filter: Filter.defaultID, intensity: 1)) }
    /// Color table of the global setting (whole-screen mode).
    var globalLUT: () -> CGImage = { ColorTable.image(FilterSetting(filter: Filter.defaultID, intensity: 1)) }

    /// Window levels of an app's own windows: normal, floating, modal panels, menus, tooltips.
    /// Leaves out the menu bar (24) and status items (25).
    private static let filteredLayers = Set(0...103).subtracting([24, 25])

    private static let ownPID = getpid()
    private var pids: [pid_t: String] = [:]
    private var overlays: [CGWindowID: FilterWindow] = [:]
    private var screenOverlays: [FilterWindow] = []
    private var timer: Timer?

    init() {
        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.refreshPIDs() }
        }
        nc.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in self?.tick() }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in self?.tick() }
    }

    func start() {
        // CGWindowList has no change notifications: poll at 60 Hz while a mouse button is down and for
        // half a second after (window drag; a click raises the app's window above its overlay, often
        // ~100 ms after mouse up, measured with Tower), 7.5 Hz otherwise.
        var count = 0
        var lastPressed = Date.distantPast
        let t = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            count += 1
            if NSEvent.pressedMouseButtons != 0 { lastPressed = Date() }
            if lastPressed.timeIntervalSinceNow > -0.5 || count % 8 == 0 { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func refreshPIDs() {
        pids = [:]
        for app in NSWorkspace.shared.runningApplications {
            if let id = app.bundleIdentifier, bundleIDs.contains(id) { pids[app.processIdentifier] = id }
        }
        tick()
    }

    /// Re-applies positions, order and color tables now (also called after a settings change).
    func tick() {
        guard Tracker.available else { return }
        if enabled && fullScreen {
            removeAll()
            return coverScreens()
        }
        screenOverlays.forEach { $0.orderOut(nil) }
        screenOverlays.removeAll()
        guard enabled, !pids.isEmpty,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return removeAll() }

        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        var seen = Set<CGWindowID>()
        // Front-to-back order: the entry just before a target window must be its overlay.
        for (i, info) in list.enumerated() {
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t, let app = pids[pid],
                  let layer = info[kCGWindowLayer as String] as? Int, Self.filteredLayers.contains(layer),
                  (info[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let wid = info[kCGWindowNumber as String] as? CGWindowID,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds), rect.width > 20, rect.height > 20
            else { continue }
            seen.insert(wid)

            let overlay = overlays[wid] ?? FilterWindow()
            overlays[wid] = overlay
            // A click makes the app raise its window above the overlay, and the filter then stays off for
            // about 1/4 s even though the overlay is back in front within 30 ms (measured with Tower).
            // So a normal window that no other window overlaps from the front gets its overlay one level up,
            // out of the app's reach. It can't cover another window there.
            let raised = layer == 0 && !list[..<i].contains { w in
                (w[kCGWindowLayer as String] as? Int) == 0 && (w[kCGWindowOwnerPID as String] as? pid_t) != Self.ownPID
                    && (w[kCGWindowAlpha as String] as? Double ?? 1) > 0
                    && ((w[kCGWindowBounds as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0) }?.intersects(rect) ?? false)
            }
            let level = raised ? layer + 1 : layer
            if overlay.level.rawValue != level { overlay.level = NSWindow.Level(rawValue: level) }
            overlay.setLUT(lutForApp(app))
            let frame = NSRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
            if overlay.frame != frame { overlay.setFrame(frame, display: false) }
            let inFront = i > 0 ? list[i - 1][kCGWindowNumber as String] as? CGWindowID : nil
            if raised {
                if !overlay.isVisible { overlay.orderFrontRegardless() }
            } else if !overlay.isVisible || inFront != CGWindowID(overlay.windowNumber) {
                overlay.order(.above, relativeTo: Int(wid))
            }
        }
        for (wid, overlay) in overlays where !seen.contains(wid) {
            overlay.orderOut(nil)
            overlays[wid] = nil
        }
    }

    /// Above menus, Dock and full-screen apps; stays put in Mission Control.
    private func coverScreens() {
        let screens = NSScreen.screens
        while screenOverlays.count < screens.count {
            let w = FilterWindow()
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
            screenOverlays.append(w)
        }
        while screenOverlays.count > screens.count { screenOverlays.removeLast().orderOut(nil) }
        let lut = globalLUT()
        for (w, screen) in zip(screenOverlays, screens) {
            w.setLUT(lut)
            if w.frame != screen.frame { w.setFrame(screen.frame, display: false) }
            if !w.isVisible { w.orderFrontRegardless() }
        }
    }

    private func removeAll() {
        overlays.values.forEach { $0.orderOut(nil) }
        overlays.removeAll()
    }
}
