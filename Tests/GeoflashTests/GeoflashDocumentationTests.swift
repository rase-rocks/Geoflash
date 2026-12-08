import Foundation
import Geoflash
import XCTest

final class GeoflashDocumentationTests: XCTestCase {

    func testEncodingExample() throws {

        let hash = try Geoflash.encode(latitude: 38.897,
                                       longitude: -77.036)

        XCTAssertEqual(hash, "dqcjr0bp7n74")

    }

    func testEncodingWithPrecisionExample() throws {

        let hash = try Geoflash.encode(latitude: 38.897,
                                       longitude: -77.036,
                                       precision: 5)

        XCTAssertEqual(hash, "dqcjr")

    }

    func testBoundsExample() throws {

        let bounds = try Geoflash.bounds(geohash: "63tn3q") // Talca, South America

        XCTAssertEqual(bounds.center.latitude, -35.42816162109375)
        XCTAssertEqual(bounds.center.longitude, -71.6583251953125)

        let expected = [
            [-71.663818359375, -35.430908203125],
            [-71.65283203125, -35.430908203125],
            [-71.65283203125, -35.4254150390625],
            [-71.663818359375, -35.4254150390625],
            [-71.663818359375, -35.430908203125]
        ]

        XCTAssertEqual(bounds.polygon, expected)
        XCTAssertTrue(bounds.contains(latitude: -35.428, longitude: -71.658))

    }

    func testLongerHashBoundsExample() throws {

        let bounds = try Geoflash.bounds(geohash: "63tn3q5d84bp")

        XCTAssertEqual(bounds.center.latitude, -35.43046304024756)
        XCTAssertEqual(bounds.center.longitude, -71.65901167318225)

    }

    @available(*, deprecated)
    func testDecodingExample() throws {

        let hash = "63tn3q5d84bp" // Talca, South America
        let points = try Geoflash.decode(geohash: hash)

        XCTAssertEqual(points, [[-71.65901184082031, -35.43046312406659]])

    }

    @available(*, deprecated)
    func testDecodingMaxPointDistanceExample() throws {

        let hash = "63tn3q"
        let points = try Geoflash.decode(geohash: hash)

        let expected = [
            [-71.663818359375, -35.430908203125],
            [-71.65283203125, -35.430908203125],
            [-71.65283203125, -35.4254150390625],
            [-71.663818359375, -35.4254150390625]
        ]

        XCTAssertEqual(points, expected)

    }

    func testErrorExample() {

        do {
            let hash = try Geoflash.encode(latitude: 91, longitude: 0)

            XCTFail("Expected an error, got \(hash)")
        } catch {
            // Typed throws make the switch exhaustive without a default case.
            switch error {
            case .invalidLatitude:
                break
            case .invalidLongitude, .invalidPrecision, .invalidLength, .invalidCharacter:
                XCTFail("Expected invalidLatitude, got \(error)")
            }
        }

    }

    func testPrivacyExample() throws {

        let area = try Geoflash.encode(latitude: 38.897, longitude: -77.036, precision: 6)
        let sameArea = String("dqcjr0bp7n74".prefix(6))

        XCTAssertEqual(area, "dqcjr0")
        XCTAssertEqual(sameArea, area)

        // About 950 m wide by 610 m tall at this latitude.
        let bounds = try Geoflash.bounds(geohash: area)
        let metresPerDegree = 40_075_017.0 / 360
        let latitude = bounds.center.latitude * .pi / 180
        let width = (bounds.longitude.max - bounds.longitude.min) * metresPerDegree
            * cos(latitude)

        XCTAssertEqual(width, 950, accuracy: 5)

    }

    func testPrecisionTableMatchesCellSizes() throws {

        // The width and height in metres that the README and DocC give for each precision.
        let documented: [(width: Double, height: Double)] = [
            (5_009_000, 5_001_000),
            (1_252_000, 625_000),
            (157_000, 156_000),
            (39_100, 19_500),
            (4_890, 4_880),
            (1_220, 610),
            (153, 153),
            (38.2, 19.1),
            (4.78, 4.77),
            (1.19, 0.596),
            (0.149, 0.149),
            (0.0373, 0.0186)
        ]

        // Widths are along the equator. Heights are along a meridian.
        let equator = 40_075_017.0
        let meridian = 40_007_863.0

        for (index, size) in documented.enumerated() {
            let precision = index + 1
            let bounds = try Geoflash.bounds(geohash: String(repeating: "s", count: precision))
            let width = (bounds.longitude.max - bounds.longitude.min) / 360 * equator
            let height = (bounds.latitude.max - bounds.latitude.min) / 360 * meridian

            // Three significant figures are within half a percent.
            XCTAssertEqual(width, size.width, accuracy: size.width * 0.005,
                           "width at precision \(precision)")
            XCTAssertEqual(height, size.height, accuracy: size.height * 0.005,
                           "height at precision \(precision)")
        }

    }

}
