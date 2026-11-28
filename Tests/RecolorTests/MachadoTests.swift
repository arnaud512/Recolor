import Testing
@testable import Recolor

@Suite struct MachadoTests {
    static let tables: [(String, [[Double]])] = [("protan", Machado.protan), ("deutan", Machado.deutan), ("tritan", Machado.tritan), ("achromat", Machado.achromat)]

    @Test(arguments: tables.map(\.1))
    func elevenMatricesOfNineValues(table: [[Double]]) {
        #expect(table.count == 11)
        #expect(table.allSatisfy { $0.count == 9 })
        #expect(table[0] == Machado.identity)
    }

    /// Each row sums to about 1, so white stays white at every severity.
    @Test(arguments: tables.map(\.1))
    func rowsSumToOne(table: [[Double]]) {
        for m in table {
            for r in 0..<3 { #expect(abs(m[r * 3] + m[r * 3 + 1] + m[r * 3 + 2] - 1) < 0.002) }
        }
    }

    /// Spot checks against Table 1 of the paper's page (severity 1.0, first and last values).
    @Test func publishedValues() {
        #expect(Machado.protan[10] == [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998])
        #expect(Machado.deutan[10] == [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881])
        #expect(Machado.tritan[10] == [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900])
        #expect(Machado.protan[5][0] == 0.458064 && Machado.deutan[5][0] == 0.547494 && Machado.tritan[5][0] == 1.017277)
    }

    @Test func achromatIsLuminanceAtFullSeverity() {
        let lum = [0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722]
        #expect(zip(Machado.achromat[10], lum).allSatisfy { abs($0 - $1) < 1e-12 })
        let half = Machado.achromat[5]
        #expect(abs(half[0] - (1 + 0.2126) / 2) < 1e-12 && abs(half[1] - 0.7152 / 2) < 1e-12)
    }

    @Test func interpolatesBetweenSeverities() {
        let m = Machado.matrix(Machado.protan, severity: 0.25)
        for j in 0..<9 { #expect(abs(m[j] - (Machado.protan[2][j] + Machado.protan[3][j]) / 2) < 1e-12) }
        #expect(Machado.matrix(Machado.protan, severity: 0) == Machado.identity)
        #expect(Machado.matrix(Machado.protan, severity: 1) == Machado.protan[10])
        #expect(Machado.matrix(Machado.deutan, severity: 0.7) == Machado.deutan[7])
    }

    @Test func clampsOutOfRangeSeverity() {
        #expect(Machado.matrix(Machado.tritan, severity: -1) == Machado.identity)
        #expect(Machado.matrix(Machado.tritan, severity: 2) == Machado.tritan[10])
    }
}
