import CoreGraphics
import Foundation

typealias RGB = (Double, Double, Double)

/// How color-blindness filters recolor the screen.
enum FilterMethod: String, Codable, CaseIterable {
    /// Apple's fixed recipe (Accessibility > Display > Color filters).
    case apple
    /// Fidaner et al. 2005: simulate the color-blind view (Viénot LMS model), take what was lost,
    /// and add it back to green and blue. Colors already seen well change less.
    case daltonize
    /// Machado et al. 2009: shows what a color-blind person sees (intensity = severity). Not a correction.
    case simulate

    var name: String {
        switch self {
        case .apple: String(localized: "Apple")
        case .daltonize: String(localized: "Daltonization")
        case .simulate: String(localized: "Simulation")
        }
    }
}

/// A color filter: RGB → RGB on 0…1 sRGB values, per method.
/// Intensity k blends with the original: out = in + k × (filter(in) − in).
struct Filter {
    let id: String
    let name: String
    let short: String
    /// Second line under the short name (type of color blindness).
    let detail: String
    let apple: [Double]
    /// Daltonization matrix; nil = same as Apple (grayscale, and blue-yellow where the method fails).
    let daltonize: [Double]?
    /// Simulation matrices by severity (Machado), applied to linear RGB.
    let simulation: [[Double]]

    /// Hidden setting `matrixInLinearLight`: apply Apple/daltonization matrices to linear light (to compare with Apple's own filter).
    static var linearLight: Bool { UserDefaults.standard.bool(forKey: "matrixInLinearLight") }

    func apply(_ c: RGB, intensity k: Double, method: FilterMethod, linearLight: Bool = Filter.linearLight) -> RGB {
        if method == .simulate {
            let m = Machado.matrix(simulation, severity: k)
            let o = Self.product(m, (toLinear(c.0), toLinear(c.1), toLinear(c.2)))
            return (toSRGB(o.0), toSRGB(o.1), toSRGB(o.2))
        }
        let m = method == .daltonize ? (daltonize ?? apple) : apple
        let o = Self.multiply(m, c, linear: linearLight)
        return (c.0 + k * (o.0 - c.0), c.1 + k * (o.1 - c.1), c.2 + k * (o.2 - c.2))
    }

    /// Rows = output R, G, B. Applied to display (sRGB) values, or to linear light.
    private static func multiply(_ m: [Double], _ c: RGB, linear: Bool) -> RGB {
        let out = product(m, linear ? (toLinear(c.0), toLinear(c.1), toLinear(c.2)) : c)
        return linear ? (toSRGB(out.0), toSRGB(out.1), toSRGB(out.2)) : out
    }

    private static func product(_ m: [Double], _ c: RGB) -> RGB {
        (m[0] * c.0 + m[1] * c.1 + m[2] * c.2, m[3] * c.0 + m[4] * c.1 + m[5] * c.2, m[6] * c.0 + m[7] * c.1 + m[8] * c.2)
    }

    /// Apple's matrices at 100 %, read from MADisplayFilterCreate…(1.0) / MADisplayFilterGetMatrix on macOS 27.
    /// Apple's intensity is exactly the linear blend above (checked from 0 to 1 by 0.05).
    static let all: [Filter] = [
        Filter(id: "grayscale", name: String(localized: "Grayscale"), short: String(localized: "Gray"), detail: String(localized: "monochrome"),
               apple: [0.30, 0.59, 0.11, 0.30, 0.59, 0.11, 0.30, 0.59, 0.11], daltonize: nil, simulation: Machado.achromat),
        Filter(id: "protanopia", name: String(localized: "Red/Green filter (Protanopia)"), short: String(localized: "Red/Green"), detail: String(localized: "protanopia"),
               apple: [1.1232846863, -0.123283886, 0, -0.120003647, 1.120002868, 0, 0.7325098937, -0.7325051386, 1.0000009907],
               daltonize: daltonizeMatrix(simulation: [0, 2.02344, -2.52581, 0, 1, 0, 0, 0, 1]), simulation: Machado.protan),
        Filter(id: "deuteranopia", name: String(localized: "Green/Red filter (Deuteranopia)"), short: String(localized: "Green/Red"), detail: String(localized: "deuteranopia"),
               apple: [0.7643110607, 0.9881298247, -0.7524408854, -0.0719766168, 1.1307082029, -0.0587315861, 0.8301453055, -0.8926484, 1.0625030946],
               daltonize: daltonizeMatrix(simulation: [1, 0, 0, 0.494207, 0, 1.24827, 0, 0, 1]), simulation: Machado.deutan),
        Filter(id: "tritanopia", name: String(localized: "Blue/Yellow filter (Tritanopia)"), short: String(localized: "Blue/Yellow"), detail: String(localized: "tritanopia"),
               apple: [1.1332794002, 0, -0.1332794002, 0, 1.52448918, -0.52448918, 0, 0, 1],
               // Viénot's simulation only holds for red-green: tested, it turned blue into green
               // (standard shift) or green into navy (shift to red/green). Apple's recipe only.
               daltonize: nil, simulation: Machado.tritan),
    ]

    static let defaultID = "deuteranopia"
    static func exists(_ id: String) -> Bool { all.contains { $0.id == id } }
    static func named(_ id: String) -> Filter { all.first { $0.id == id } ?? all.first { $0.id == defaultID }! }

    /// D = I + E × (I − S), with S = LMS→RGB × simulation × RGB→LMS (Viénot/Fidaner constants)
    /// and E sending the lost color to green and blue.
    private static func daltonizeMatrix(simulation: [Double]) -> [Double] {
        let rgbToLMS = [17.8824, 43.5161, 4.11935, 3.45565, 27.1554, 3.86714, 0.0299566, 0.184309, 1.46709]
        let lmsToRGB = [0.0809444479, -0.130504409, 0.116721066, -0.0102485335, 0.0540193266, -0.113614708,
                        -0.000365296938, -0.00412161469, 0.693511405]
        let identity: [Double] = [1, 0, 0, 0, 1, 0, 0, 0, 1]
        let shift: [Double] = [0, 0, 0, 0.7, 1, 0, 0.7, 0, 1]
        let seen = product(lmsToRGB, product(simulation, rgbToLMS))
        let lost = zip(identity, seen).map { $0 - $1 }
        return zip(identity, product(shift, lost)).map { $0 + $1 }
    }

    private static func product(_ a: [Double], _ b: [Double]) -> [Double] {   // 3×3 × 3×3
        (0..<9).map { i in let r = i / 3, c = i % 3; return (0..<3).reduce(0) { $0 + a[r * 3 + $1] * b[$1 * 3 + c] } }
    }
}

// MARK: - Color table for the private CoreAnimation filter "lut"

/// Format found by probing on macOS 27: an N × N² sRGB image where
/// pixel (x, y) = output color for input (red = x, green = y % N, blue = y / N).
enum ColorTable {
    static let size = 32
    /// The filter reads table values with an extra gamma of about 1.126.
    /// Storing v^0.888 gives an exact identity on greys (measured, ±1/255).
    static let gammaFix = 0.888

    private static var cache: [String: CGImage] = [:]
    private static let lock = NSLock()

    /// Cached by filter, method and intensity (rounded to 1 %), at most about 30 tables.
    static func image(_ setting: FilterSetting) -> CGImage {
        let id = setting.filter, method = setting.method ?? .apple
        let k = (setting.intensity * 100).rounded() / 100
        let key = "\(id)@\(k)@\(method.rawValue)"
        lock.lock()
        defer { lock.unlock() }
        if let hit = cache[key] { return hit }
        if cache.count > 30 { cache.removeAll() }
        let f = Filter.named(id)
        let img = make { f.apply($0, intensity: k, method: method) }
        cache[key] = img
        return img
    }

    private static func make(_ map: (RGB) -> RGB) -> CGImage {
        let n = size, s = Double(n - 1)
        var px = [UInt8](repeating: 255, count: n * n * n * 4)
        func byte(_ v: Double) -> UInt8 { UInt8((pow(min(1, max(0, v)), gammaFix) * 255).rounded()) }
        for b in 0..<n { for g in 0..<n { for r in 0..<n {
            let (R, G, B) = map((Double(r) / s, Double(g) / s, Double(b) / s))
            let o = ((g + n * b) * n + r) * 4
            px[o] = byte(R); px[o + 1] = byte(G); px[o + 2] = byte(B)
        }}}
        let ctx = CGContext(data: &px, width: n, height: n * n, bitsPerComponent: 8, bytesPerRow: n * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return ctx.makeImage()!
    }
}

// MARK: - Colour maths

private func toLinear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
private func toSRGB(_ v: Double) -> Double { let v = min(1, max(0, v)); return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }
