import Geoflash
import XCTest

final class GeoflashEncodeTests: XCTestCase {

    let talcaLatitude = -35.43046303643829
    let talcaLongitude = -71.65901184082031

    func testOutOfRangeLatitudeThrows() {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        for _ in 0..<1_000 {
            let latitude = randomValue(outside: -90...90, using: &generator)

            XCTAssertThrowsError(try Geoflash.encode(latitude: latitude, longitude: 0),
                                 "seed \(seed), latitude \(latitude)")
        }

    }

    func testOutOfRangeLongitudeThrows() {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        for _ in 0..<1_000 {
            let longitude = randomValue(outside: -180...180, using: &generator)

            XCTAssertThrowsError(try Geoflash.encode(latitude: 0, longitude: longitude),
                                 "seed \(seed), longitude \(longitude)")
        }

    }

    func testOutOfRangePrecisionThrows() {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        for _ in 0..<1_000 {
            let precision = Bool.random(using: &generator)
                ? Int.random(in: Int.min...0, using: &generator)
                : Int.random(in: 13...Int.max, using: &generator)

            XCTAssertThrowsError(try Geoflash.encode(latitude: talcaLatitude,
                                                     longitude: talcaLongitude,
                                                     precision: precision),
                                 "seed \(seed), precision \(precision)")
        }

    }

    func testEdgeCaseArgumentsThrow() {

        // Each case breaks one argument and keeps the others valid, so every check is
        // tested on its own. The parentheses matter: -90.0.nextDown is -(90.0.nextDown),
        // which is a valid latitude.
        let cases: [(latitude: Double, longitude: Double, precision: Int)] = [
            (.nan, 0, 12),
            (.infinity, 0, 12),
            (-.infinity, 0, 12),
            (90.0.nextUp, 0, 12),
            ((-90.0).nextDown, 0, 12),
            (0, .nan, 12),
            (0, .infinity, 12),
            (0, -.infinity, 12),
            (0, 180.0.nextUp, 12),
            (0, (-180.0).nextDown, 12),
            (0, 0, 0),
            (0, 0, 13),
            (0, 0, .min),
            (0, 0, .max)
        ]

        for (latitude, longitude, precision) in cases {
            XCTAssertThrowsError(try Geoflash.encode(latitude: latitude,
                                                     longitude: longitude,
                                                     precision: precision),
                                 "\(latitude), \(longitude), precision \(precision)")
        }

    }

    func testExtremeCoordinates() throws {

        let cases: [(latitude: Double, longitude: Double, hash: String)] = [
            (90, 180, "zzzzzzzzzzzz"),
            (-90, -180, "000000000000"),
            (90, -180, "bpbpbpbpbpbp"),
            (-90, 180, "pbpbpbpbpbpb"),
            (-0.0, -0.0, "s00000000000")
        ]

        for (latitude, longitude, hash) in cases {
            XCTAssertEqual(try Geoflash.encode(latitude: latitude, longitude: longitude),
                           hash,
                           "\(latitude), \(longitude)")
        }

    }

    func testKnownExample() throws {

        let lat = 57.64911063015461
        let lon = 10.40743969380855

        let expected = "u4pruydqqvj"

        let result = try Geoflash.encode(latitude: lat,
                                         longitude: lon,
                                         precision: 11)

        XCTAssertEqual(result, expected)

    }

    func testKnownValueEncodesAtEachPrecision() throws {

        let lat = 57.64911063015461
        let lon = 10.40743969380855

        let expected = "u4pruydqqvjk"

        for i in 1...expected.count {
            let result = try Geoflash.encode(latitude: lat,
                                             longitude: lon,
                                             precision: i)

            XCTAssertEqual(result, String(expected.prefix(i)), "precision \(i)")
        }

    }

    func testKnownExamplePrecision() throws {

        try [
            (precision: 12, expectedPoints: 1),
            (precision: 11, expectedPoints: 4),
            (precision: 6, expectedPoints: 4)
        ].forEach { test in

            let talca = try Geoflash.encode(latitude: talcaLatitude,
                                            longitude: talcaLongitude,
                                            precision: test.precision)

            let points = try Geoflash.decode(geohash: talca)

            XCTAssertEqual(points.count,
                           test.expectedPoints, "Precision \(test.precision)")

        }

    }

    /// Returns a random value below or above `bounds`, at most a million away from zero.
    private func randomValue<T: RandomNumberGenerator>(
        outside bounds: ClosedRange<Double>,
        using generator: inout T
    ) -> Double {

        return Bool.random(using: &generator)
            ? Double.random(in: -1_000_000...bounds.lowerBound.nextDown, using: &generator)
            : Double.random(in: bounds.upperBound.nextUp...1_000_000, using: &generator)

    }

}
