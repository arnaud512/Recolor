import SwiftUI

/// One tile per filter. Each tile shows a spectrum before and after the filter at 100 %
/// (the intensity slider only sets the real effect on screen).
struct FilterGrid: View {
    @Binding var setting: FilterSetting

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Filter.all, id: \.id) { f in
                FilterTile(filter: f, method: setting.method ?? .apple, selected: setting.filter == f.id)
                    .onTapGesture { setting.filter = f.id }
            }
        }
    }
}

struct FilterTile: View {
    let filter: Filter
    let method: FilterMethod
    let selected: Bool

    var body: some View {
        VStack(spacing: 3) {
            Text("before").font(.system(size: 8)).foregroundStyle(.secondary)
            SpectrumStrip { $0 }
            Text("after").font(.system(size: 8)).foregroundStyle(.secondary).padding(.top, 2)
            SpectrumStrip { filter.apply($0, intensity: 1, method: method) }
            Text(verbatim: filter.short).font(.system(size: 10, weight: selected ? .semibold : .regular))
                .lineLimit(1).minimumScaleFactor(0.7).padding(.top, 5)
            Text(verbatim: filter.detail).font(.system(size: 8.5)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(selected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 1.5))
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .help(Text(verbatim: filter.name))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: filter.name))
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Hues from red to violet, passed through `transform`.
struct SpectrumStrip: View {
    let transform: (RGB) -> RGB

    var body: some View {
        let n = 36
        let stops = (0...n).map { i -> Gradient.Stop in
            let c = transform(Self.hue(Double(i) / Double(n) * 0.75))
            return .init(color: Color(.sRGB, red: c.0, green: c.1, blue: c.2), location: Double(i) / Double(n))
        }
        Capsule().fill(LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)).frame(height: 8)
    }

    private static func hue(_ h: Double) -> RGB {
        let c = NSColor(hue: h, saturation: 0.85, brightness: 0.95, alpha: 1).usingColorSpace(.sRGB)!
        return (c.redComponent, c.greenComponent, c.blueComponent)
    }
}

struct IntensitySlider: View {
    @Binding var value: Double

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "drop").foregroundStyle(.secondary)
            Slider(value: $value, in: 0...1) { Text("Intensity") }.labelsHidden()
            Image(systemName: "drop.fill").foregroundStyle(.secondary)
            Text(verbatim: value.formatted(.percent.precision(.fractionLength(0))))
                .monospacedDigit().frame(width: 44, alignment: .trailing)
        }
    }
}
