import Foundation
import Testing
@testable import Recolor

@Suite struct FilterListTests {
    @Test func listsTheFourFiltersInOrder() {
        #expect(Filter.all.map(\.id) == ["grayscale", "protanopia", "deuteranopia", "tritanopia"])
    }

    @Test func namesAreNotEmpty() {
        for f in Filter.all {
            #expect(!f.name.isEmpty && !f.short.isEmpty && !f.detail.isEmpty)
        }
        for m in FilterMethod.allCases { #expect(!m.name.isEmpty) }
    }

    @Test func unknownIDFallsBackToDefault() {
        #expect(Filter.exists("protanopia"))
        #expect(!Filter.exists("greenToBlue"))
        #expect(Filter.named("greenToBlue").id == Filter.defaultID)
        #expect(Filter.named("tritanopia").id == "tritanopia")
        #expect(Filter.defaultID == "deuteranopia")
    }
}

/// Apple's matrices, as read from MediaAccessibility (MADisplayFilterGetMatrix) on macOS 27.
@Suite struct AppleMethodTests {
    static let expected: [String: [Double]] = [
        "grayscale": [0.30, 0.59, 0.11, 0.30, 0.59, 0.11, 0.30, 0.59, 0.11],
        "protanopia": [1.1232846863, -0.123283886, 0, -0.120003647, 1.120002868, 0, 0.7325098937, -0.7325051386, 1.0000009907],
        "deuteranopia": [0.7643110607, 0.9881298247, -0.7524408854, -0.0719766168, 1.1307082029, -0.0587315861, 0.8301453055, -0.8926484, 1.0625030946],
        "tritanopia": [1.1332794002, 0, -0.1332794002, 0, 1.52448918, -0.52448918, 0, 0, 1],
    ]

    @Test(arguments: Array(expected.keys))
    func matchesApple(id: String) {
        let m = Self.expected[id]!
        for c in [red, green, blue, gray, (0.1, 0.9, 0.4)] as [RGB] {
            #expect(close(filter(id).apply(c, intensity: 1, method: .apple, linearLight: false), times(m, c)))
        }
    }

    @Test(arguments: Filter.all.map(\.id))
    func zeroIntensityIsIdentity(id: String) {
        for m in FilterMethod.allCases {
            #expect(close(filter(id).apply(red, intensity: 0, method: m), red))
        }
    }

    @Test(arguments: Filter.all.map(\.id))
    func intensityIsALinearBlend(id: String) {
        let f = filter(id)
        let full = f.apply(green, intensity: 1, method: .apple, linearLight: false)
        let half = f.apply(green, intensity: 0.5, method: .apple, linearLight: false)
        #expect(close(half, ((green.0 + full.0) / 2, (green.1 + full.1) / 2, (green.2 + full.2) / 2)))
    }

    @Test(arguments: Filter.all.map(\.id), [false, true])
    func keepsWhiteAndGray(id: String, linear: Bool) {
        for m in [FilterMethod.apple, .daltonize] {
            #expect(close(filter(id).apply(white, intensity: 1, method: m, linearLight: linear), white, 0.005))
            #expect(close(filter(id).apply(gray, intensity: 1, method: m, linearLight: linear), gray, 0.005))
        }
    }

    @Test func linearLightGivesADifferentButCloseResult() {
        let f = filter("deuteranopia")
        let display = f.apply(red, intensity: 1, method: .apple, linearLight: false)
        let linear = f.apply(red, intensity: 1, method: .apple, linearLight: true)
        let m = Self.expected["deuteranopia"]!
        let expected = times(m, (srgbToLinear(red.0), srgbToLinear(red.1), srgbToLinear(red.2)))
        #expect(close(linear, (linearToSRGB(expected.0), linearToSRGB(expected.1), linearToSRGB(expected.2))))
        #expect(!close(display, linear, 0.01))
    }

    @Test func linearLightReadsTheHiddenSetting() {
        #expect(Filter.linearLight == UserDefaults.standard.bool(forKey: "matrixInLinearLight"))
    }
}

@Suite struct DaltonizeMethodTests {
    @Test func grayscaleAndTritanopiaKeepApplesRecipe() {
        for id in ["grayscale", "tritanopia"] {
            let f = filter(id)
            #expect(close(f.apply(blue, intensity: 1, method: .daltonize), f.apply(blue, intensity: 1, method: .apple)))
        }
    }

    @Test(arguments: ["protanopia", "deuteranopia"])
    func differsFromApple(id: String) {
        let f = filter(id)
        #expect(!close(f.apply(red, intensity: 1, method: .daltonize), f.apply(red, intensity: 1, method: .apple), 0.05))
    }

    /// The point of a correction: red and green, as seen by the matching dichromat, are further apart after it.
    @Test(arguments: ["protanopia", "deuteranopia"], [FilterMethod.apple, .daltonize])
    func helpsTellRedFromGreen(id: String, method: FilterMethod) {
        let f = filter(id), table = id == "protanopia" ? Machado.protan : Machado.deutan
        func seen(_ c: RGB) -> RGB { simulate(c, table) }
        let before = distance(seen(red), seen(green))
        let after = distance(seen(f.apply(red, intensity: 1, method: method)), seen(f.apply(green, intensity: 1, method: method)))
        #expect(after > before * 1.2)
    }

    /// Known values (Fidaner et al. 2005 with Viénot's LMS constants).
    @Test func knownDeuteranopiaOutput() {
        let out = filter("deuteranopia").apply(red, intensity: 1, method: .daltonize, linearLight: false)
        #expect(close(out, (1, 0.42, 0.61), 0.01))
    }

    private func simulate(_ c: RGB, _ table: [[Double]]) -> RGB {
        let o = times(table[10], (srgbToLinear(c.0), srgbToLinear(c.1), srgbToLinear(c.2)))
        return (linearToSRGB(o.0), linearToSRGB(o.1), linearToSRGB(o.2))
    }
}

@Suite struct SimulateMethodTests {
    @Test(arguments: Filter.all.map(\.id))
    func fullSeverityAppliesMachadosLastMatrixInLinearLight(id: String) {
        let table = [ "grayscale": Machado.achromat, "protanopia": Machado.protan, "deuteranopia": Machado.deutan, "tritanopia": Machado.tritan][id]!
        let o = times(table[10], (srgbToLinear(red.0), srgbToLinear(red.1), srgbToLinear(red.2)))
        let expected = (linearToSRGB(o.0), linearToSRGB(o.1), linearToSRGB(o.2))
        #expect(close(filter(id).apply(red, intensity: 1, method: .simulate), expected))
    }

    @Test func intensityIsTheSeverity() {
        let f = filter("protanopia")
        let o = times(Machado.protan[3], (srgbToLinear(green.0), srgbToLinear(green.1), srgbToLinear(green.2)))
        #expect(close(f.apply(green, intensity: 0.3, method: .simulate), (linearToSRGB(o.0), linearToSRGB(o.1), linearToSRGB(o.2))))
    }

    @Test func deuteranopeSeesRedAndGreenAlike() {
        let f = filter("deuteranopia")
        let r = f.apply(red, intensity: 1, method: .simulate), g = f.apply(green, intensity: 1, method: .simulate)
        #expect(distance(r, g) < distance(red, green) / 4)
    }

    @Test func achromatopsiaIsGray() {
        let o = filter("grayscale").apply(red, intensity: 1, method: .simulate)
        #expect(abs(o.0 - o.1) < 1e-9 && abs(o.1 - o.2) < 1e-9)
    }

    @Test(arguments: Filter.all.map(\.id))
    func keepsWhite(id: String) {
        #expect(close(filter(id).apply(white, intensity: 1, method: .simulate), white, 0.005))
        #expect(close(filter(id).apply(black, intensity: 1, method: .simulate), black, 0.005))
    }
}
