import SwiftUI

@main
struct RecolorApp: App {
    @State private var model = Model()

    var body: some Scene {
        MenuBarExtra {
            PanelView().environment(model)
        } label: {
            Image(nsImage: StatusIcon.image(model.iconState))
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView().environment(model)
        }
    }
}

/// Menu bar icon: two crossing circles (as in the app icon). Template image.
/// Off: struck through. At least one app filtered: left circle filled. Whole screen: both filled.
enum StatusIcon {
    enum State { case off, on, apps, wholeScreen }

    static func image(_ state: State) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 16), flipped: false) { _ in
            NSColor.black.set()
            let a = NSBezierPath(ovalIn: NSRect(x: 1.5, y: 2.5, width: 11, height: 11))
            let b = NSBezierPath(ovalIn: NSRect(x: 7.5, y: 2.5, width: 11, height: 11))
            if state == .wholeScreen {
                // Two discs, with a thin transparent gap where the right one overlaps the left one.
                let fa = NSBezierPath(ovalIn: NSRect(x: 0.8, y: 1.8, width: 12.4, height: 12.4))
                let fb = NSBezierPath(ovalIn: NSRect(x: 6.8, y: 1.8, width: 12.4, height: 12.4))
                fa.fill()
                NSGraphicsContext.current?.compositingOperation = .destinationOut
                fb.lineWidth = 2.4
                fb.stroke()
                NSGraphicsContext.current?.compositingOperation = .sourceOver
                fb.fill()
            } else {
                if state == .apps { a.fill() }
                for c in [a, b] { c.lineWidth = 1.4; c.stroke() }
            }
            if state == .off {
                let slash = NSBezierPath()
                slash.move(to: NSPoint(x: 3, y: 15))
                slash.line(to: NSPoint(x: 17, y: 1))
                NSGraphicsContext.current?.compositingOperation = .destinationOut
                slash.lineWidth = 3.4
                slash.stroke()
                NSGraphicsContext.current?.compositingOperation = .sourceOver
                slash.lineWidth = 1.4
                slash.stroke()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
