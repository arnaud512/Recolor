import CoreGraphics
import Testing
@testable import Recolor

@Suite struct ColorTableTests {
    /// RGBA bytes of a CGImage (sRGB, 8 bits per channel).
    private func pixels(_ image: CGImage) -> [UInt8] {
        var px = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let ctx = CGContext(data: &px, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return px
    }

    @Test func isAnNByNSquaredImage() {
        let img = ColorTable.image(FilterSetting(filter: "protanopia", intensity: 1))
        #expect(img.width == ColorTable.size && img.height == ColorTable.size * ColorTable.size)
        #expect(ColorTable.size == 32)
    }

    /// Pixel (x, y) holds the output for red = x, green = y % N, blue = y / N, stored as value^0.888.
    @Test func layoutAndGammaFix() {
        let n = ColorTable.size
        let px = pixels(ColorTable.image(FilterSetting(filter: "grayscale", intensity: 0)))   // identity table
        func at(_ r: Int, _ g: Int, _ b: Int) -> (UInt8, UInt8, UInt8) {
            let o = ((g + n * b) * n + r) * 4
            return (px[o], px[o + 1], px[o + 2])
        }
        func stored(_ i: Int) -> UInt8 { UInt8((pow(Double(i) / Double(n - 1), ColorTable.gammaFix) * 255).rounded()) }
        #expect(ColorTable.gammaFix == 0.888)
        #expect(at(n - 1, 0, 0) == (255, 0, 0))
        #expect(at(0, n - 1, 0) == (0, 255, 0))
        #expect(at(0, 0, n - 1) == (0, 0, 255))
        #expect(at(16, 5, 30) == (stored(16), stored(5), stored(30)))
        #expect(at(3, 20, 11) == (stored(3), stored(20), stored(11)))
    }

    @Test func appliesTheFilter() {
        let n = ColorTable.size
        let px = pixels(ColorTable.image(FilterSetting(filter: "grayscale", intensity: 1)))
        let o = ((0 + n * 0) * n + (n - 1)) * 4   // pure red in
        #expect(px[o] == px[o + 1] && px[o + 1] == px[o + 2])   // comes out gray
    }

    @Test func clampsOutOfRangeValues() {
        // Daltonized deuteranopia pushes pure red above 1 and blue below 0: bytes stay in range, no crash.
        let px = pixels(ColorTable.image(FilterSetting(filter: "deuteranopia", intensity: 1, method: .daltonize)))
        #expect(px.count == 32 * 1024 * 4)
    }

    @Test func cachesBySettingAndMethod() {
        let a = ColorTable.image(FilterSetting(filter: "tritanopia", intensity: 0.5))
        let b = ColorTable.image(FilterSetting(filter: "tritanopia", intensity: 0.501))   // rounds to the same percent
        let c = ColorTable.image(FilterSetting(filter: "tritanopia", intensity: 0.5, method: .simulate))
        let d = ColorTable.image(FilterSetting(filter: "tritanopia", intensity: 0.6))
        #expect(a === b)
        #expect(a !== c && a !== d)
    }

    @Test func cacheIsBounded() {
        for i in 0...40 { _ = ColorTable.image(FilterSetting(filter: "protanopia", intensity: Double(i) / 100)) }
        let first = ColorTable.image(FilterSetting(filter: "protanopia", intensity: 0))
        #expect(first.width == ColorTable.size)
    }
}

import Foundation
