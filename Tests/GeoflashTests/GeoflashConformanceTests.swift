import Geoflash
import XCTest

final class GeoflashConformanceTests: XCTestCase {

    /// Fails to compile, rather than to run, if a public type loses a conformance.
    func testPublicTypesAreSendableAndHashable() {

        func requireSendable<T: Sendable>(_: T.Type) {}
        func requireHashable<T: Hashable>(_: T.Type) {}

        requireSendable(Geoflash.Range.self)
        requireSendable(Geoflash.CodingError.self)
        requireHashable(Geoflash.Range.self)
        requireHashable(Geoflash.CodingError.self)

    }

}
