import XCTest

@testable import Geoflash

final class GeoflashRangeTests: XCTestCase {

    func testUnableToInitInvertedRange() {

        let invertedRange = Geoflash.Range(min: 10, max: 4)

        XCTAssertNil(invertedRange)

    }

    func testEqualRangeNil() {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        for _ in 0..<1_000 {
            let value = Double.random(in: Double(Int.min)...Double(Int.max), using: &generator)

            let result = Geoflash.Range(min: value, max: value)

            XCTAssertNil(result, "seed \(seed), value \(value)")
        }

    }

    func testUncheckedInitPreservesBounds() {

        let range = Geoflash.Range(unchecked: -12.5, max: 34.75)

        XCTAssertEqual(range.min, -12.5)
        XCTAssertEqual(range.max, 34.75)

    }

    func testConstantsValid() {

        let lat = Geoflash.lat
        let lon = Geoflash.lon

        XCTAssertTrue(lat.contains(value: 0))
        XCTAssertTrue(lon.contains(value: 0))

    }

    func testContainsIncludesBothEnds() {

        let range = Geoflash.Range(unchecked: 10, max: 20)

        XCTAssertTrue(range.contains(value: 10))
        XCTAssertTrue(range.contains(value: 20))
        XCTAssertFalse(range.contains(value: 10.nextDown))
        XCTAssertFalse(range.contains(value: 20.nextUp))
        XCTAssertFalse(range.contains(value: .nan))

    }

    func testContains() {

        let baseRange = -90...90

        let range = Geoflash.Range(min: Double(baseRange.lowerBound),
                                   max: Double(baseRange.upperBound))!

        for value in baseRange {
            XCTAssertTrue(range.contains(value: Double(value)))
        }

    }

}
