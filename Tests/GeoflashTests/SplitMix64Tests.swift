import XCTest

final class SplitMix64Tests: XCTestCase {

    func testMatchesTheReferenceSequence() {

        // The first outputs of the reference SplitMix64 for seed 0.
        var generator = SplitMix64(seed: 0)

        XCTAssertEqual(generator.next(), 0xE220_A839_7B1D_CDAF)
        XCTAssertEqual(generator.next(), 0x6E78_9E6A_A1B9_65F4)
        XCTAssertEqual(generator.next(), 0x06C4_5D18_8009_454F)

    }

    func testEqualSeedsGiveEqualSequences() {

        var first = SplitMix64(seed: 42)
        var second = SplitMix64(seed: 42)

        for _ in 0..<100 {
            XCTAssertEqual(first.next(), second.next())
        }

    }

}
