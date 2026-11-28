@testable import Recolor

let white: RGB = (1, 1, 1)
let black: RGB = (0, 0, 0)
let gray: RGB = (0.5, 0.5, 0.5)
let red: RGB = (1, 0.27, 0.23)      // macOS system red
let green: RGB = (0.2, 0.78, 0.35)  // macOS system green
let blue: RGB = (0, 0.48, 1)

func close(_ a: RGB, _ b: RGB, _ tolerance: Double = 1e-6) -> Bool {
    abs(a.0 - b.0) <= tolerance && abs(a.1 - b.1) <= tolerance && abs(a.2 - b.2) <= tolerance
}

func distance(_ a: RGB, _ b: RGB) -> Double {
    ((a.0 - b.0) * (a.0 - b.0) + (a.1 - b.1) * (a.1 - b.1) + (a.2 - b.2) * (a.2 - b.2)).squareRoot()
}

func filter(_ id: String) -> Filter { Filter.named(id) }

/// Row-major 3×3 matrix times a color.
func times(_ m: [Double], _ c: RGB) -> RGB {
    (m[0] * c.0 + m[1] * c.1 + m[2] * c.2, m[3] * c.0 + m[4] * c.1 + m[5] * c.2, m[6] * c.0 + m[7] * c.1 + m[8] * c.2)
}

func srgbToLinear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
func linearToSRGB(_ v: Double) -> Double { let v = min(1, max(0, v)); return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }

import Foundation
