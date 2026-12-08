import Geoflash
import XCTest

/// Pins the output of the deprecated `decode(geohash:maxPointDistance:)` until it is removed.
///
/// Each test is deprecated too, because calls from inside a deprecated declaration do not warn.
final class GeoflashDeprecatedDecodeTests: XCTestCase {

    @available(*, deprecated)
    func testThrowsExactlyWhenBoundsThrows() {

        let hashes = ["", "notahash", "u4aruydqqvj", "u4pruydqqvjk0", "u4pruydqqvjk", "0", "zz"]

        for hash in hashes {
            let decodes = (try? Geoflash.decode(geohash: hash)) != nil
            let boundsDecodes = (try? Geoflash.bounds(geohash: hash)) != nil

            XCTAssertEqual(decodes, boundsDecodes, hash)
        }

    }

    @available(*, deprecated)
    func testReturnsTheSouthWestCornerOrTheFourCorners() throws {

        let bounds = try Geoflash.bounds(geohash: "63tn3q")
        let (south, north) = (bounds.latitude.min, bounds.latitude.max)
        let (west, east) = (bounds.longitude.min, bounds.longitude.max)

        XCTAssertEqual(try Geoflash.decode(geohash: "63tn3q", maxPointDistance: 1),
                       [[west, south]])
        XCTAssertEqual(try Geoflash.decode(geohash: "63tn3q"),
                       [[west, south], [east, south], [east, north], [west, north]])

    }

    @available(*, deprecated)
    func testDefaultGivesAPointOnlyAtPrecision12() throws {

        let talcaLatitude = -35.43046303643829
        let talcaLongitude = -71.65901184082031

        for (precision, expectedCount) in [(12, 1), (11, 4), (6, 4), (1, 4)] {
            let hash = try Geoflash.encode(latitude: talcaLatitude,
                                           longitude: talcaLongitude,
                                           precision: precision)

            XCTAssertEqual(try Geoflash.decode(geohash: hash).count,
                           expectedCount,
                           "precision \(precision)")
        }

    }

    @available(*, deprecated)
    func testMaxPointDistanceEdgeValues() throws {

        let hash = "u4pruydqqvjk"

        let cases: [(maxPointDistance: Double, expectedCount: Int)] = [
            (.infinity, 1),
            (.nan, 4),
            (0, 4),
            (-1, 4),
            (-.infinity, 4)
        ]

        for (maxPointDistance, expectedCount) in cases {
            let points = try Geoflash.decode(geohash: hash, maxPointDistance: maxPointDistance)

            XCTAssertEqual(points.count, expectedCount, "maxPointDistance \(maxPointDistance)")
        }

    }

}
