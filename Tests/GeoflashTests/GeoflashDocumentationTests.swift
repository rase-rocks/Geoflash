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

}
