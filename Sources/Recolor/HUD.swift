import SwiftUI

/// Short confirmation bubble at the bottom of the screen (like the volume HUD), shown by the shortcuts.
@MainActor
enum HUD {
    private static var panel: NSPanel?
    private static var generation = 0

    static func show(app: String, filtered: Bool, note: String?) {
        show(icon: Image(nsImage: AppInfo.icon(app)), title: AppInfo.name(app),
             subtitle: filtered ? Text("Filtered") : Text("Original colors"), note: note)
    }

    static func show(icon: Image, title: String, subtitle: Text, note: String?) {
        let view = HStack(spacing: 12) {
            icon.resizable().scaledToFit().frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.headline)
                subtitle.font(.subheadline)
                if let note { Text(verbatim: note).font(.caption).foregroundStyle(.secondary) }
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

        let host = NSHostingView(rootView: view)
        let size = host.fittingSize
        let panel = panel ?? makePanel()
        panel.contentView = host
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.screens[0]
        let area = screen.visibleFrame
        panel.setFrame(NSRect(x: area.midX - size.width / 2, y: area.minY + 100, width: size.width, height: size.height), display: true)
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        generation += 1
        let shown = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            MainActor.assumeIsolated {
                guard shown == generation else { return }
                NSAnimationContext.runAnimationGroup({ $0.duration = 0.3; panel.animator().alphaValue = 0 }) {
                    MainActor.assumeIsolated { if shown == generation { panel.orderOut(nil) } }
                }
            }
        }
    }

    private static func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = true
        p.level = .statusBar
        p.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenAuxiliary]
        panel = p
        return p
    }
}
