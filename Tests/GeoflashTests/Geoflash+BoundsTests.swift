import XCTest

@testable import Geoflash

final class GeoflashBoundsTests: XCTestCase {

    /// A cell from latitude 10 to 20 and longitude 30 to 50.
    let cell = Geoflash.Bounds(latitude: Geoflash.Range(unchecked: 10, max: 20),
                               longitude: Geoflash.Range(unchecked: 30, max: 50))

    func testCenterIsTheMidpointOfBothRanges() {

        let center = cell.center

        XCTAssertEqual(center.latitude, 15)
        XCTAssertEqual(center.longitude, 40)

    }

    func testPolygonIsAClosedRingOfFivePositions() {

        let polygon = cell.polygon

        XCTAssertEqual(polygon.count, 5)
        XCTAssertEqual(polygon.first, polygon.last)
        XCTAssertEqual(polygon.first, [30, 10], "The ring starts at the south-west corner")
        XCTAssertTrue(polygon.allSatisfy { $0.count == 2 })

    }

    func testPolygonRunsCounterClockwise() {

        // The shoelace formula gives a positive signed area for a counter-clockwise ring, with
        // longitude as x and latitude as y.
        let polygon = cell.polygon
        let doubledArea = zip(polygon, polygon.dropFirst())
            .map { $0[0] * $1[1] - $1[0] * $0[1] }
            .reduce(0, +)

        XCTAssertEqual(doubledArea, 2 * 10 * 20)

    }

    func testContainsTheInteriorAndTheSouthWestEdges() {

        XCTAssertTrue(cell.contains(latitude: 15, longitude: 40))
        XCTAssertTrue(cell.contains(latitude: 10, longitude: 30))
        XCTAssertTrue(cell.contains(latitude: 10, longitude: 40))
        XCTAssertTrue(cell.contains(latitude: 15, longitude: 30))
        XCTAssertTrue(cell.contains(latitude: 20.nextDown, longitude: 50.nextDown))

    }

    func testExcludesTheNorthEastEdgesAndTheOutside() {

        XCTAssertFalse(cell.contains(latitude: 20, longitude: 40))
        XCTAssertFalse(cell.contains(latitude: 15, longitude: 50))
        XCTAssertFalse(cell.contains(latitude: 20, longitude: 50))
        XCTAssertFalse(cell.contains(latitude: 10.nextDown, longitude: 40))
        XCTAssertFalse(cell.contains(latitude: 15, longitude: 30.nextDown))
        XCTAssertFalse(cell.contains(latitude: .nan, longitude: 40))
        XCTAssertFalse(cell.contains(latitude: 15, longitude: .nan))

    }

    func testIncludesTheEdgesOfTheGlobe() {

        let northEast = Geoflash.Bounds(latitude: Geoflash.Range(unchecked: 45, max: 90),
                                        longitude: Geoflash.Range(unchecked: 90, max: 180))

        XCTAssertTrue(northEast.contains(latitude: 90, longitude: 180))
        XCTAssertTrue(northEast.contains(latitude: 90, longitude: 135))
        XCTAssertTrue(northEast.contains(latitude: 60, longitude: 180))
        XCTAssertFalse(northEast.contains(latitude: 90.nextUp, longitude: 135))
        XCTAssertFalse(northEast.contains(latitude: 60, longitude: 180.nextUp))
        XCTAssertFalse(northEast.contains(latitude: .infinity, longitude: 135))

    }

}
