import XCTest

@testable import Geoflash

final class GeoflashDecodeTests: XCTestCase {

    func testInvalidGeohashes() {

        let invalidHashes = [
            "",
            "notahash",
            "u4aruydqqvj"
        ]

        for invalidHash in invalidHashes {
            XCTAssertThrowsError(try Geoflash.bounds(geohash: invalidHash), invalidHash)
            XCTAssertThrowsError(try Geoflash.decode(geohash: invalidHash), invalidHash)
        }

    }

    func testFuzzing() {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        for _ in 0..<1_000 {
            let hash = String.random(in: 0..<1_000, using: &generator)

            assertDecodeAgreesWithOracle(hash, seed: seed)
        }

    }

    func testFuzzingNearValidHashes() {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        // Random strings are almost never valid hashes. These sit around the valid lengths
        // and are mostly alphabet characters with the odd intruder, so decode is asked to
        // accept about as often as it is asked to reject.
        for _ in 0..<1_000 {
            let length = Int.random(in: 0..<16, using: &generator)
            let chars = (0..<length).compactMap { _ in
                Int.random(in: 0..<20, using: &generator) == 0
                    ? String.allCharacters.randomElement(using: &generator)
                    : Geoflash.alphabet.randomElement(using: &generator)
            }

            assertDecodeAgreesWithOracle(String(chars), seed: seed)
        }

    }

    /// Asserts that decode succeeds exactly when `hash` is valid.
    ///
    /// A hash is valid when it has 1 to 12 characters, every one of them from the alphabet.
    private func assertDecodeAgreesWithOracle(
        _ hash: String,
        seed: UInt64,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {

        let isValid = Geoflash.validPrecisions.contains(hash.count)
            && hash.allSatisfy { Geoflash.alphabet.contains($0) }
        let decodesToPoints = (try? Geoflash.decode(geohash: hash)) != nil
        let decodesToBounds = (try? Geoflash.bounds(geohash: hash)) != nil
        let message = "seed \(seed), hash \(hash.debugDescription)"

        XCTAssertEqual(decodesToPoints, isValid, message, file: file, line: line)
        XCTAssertEqual(decodesToBounds, isValid, message, file: file, line: line)

    }

    func testCompactEvenBitsKeepsEvenBitsInOrder() {

        XCTAssertEqual(Geoflash.compactEvenBits(0x5555_5555_5555_5555), 0xFFFF_FFFF)
        XCTAssertEqual(Geoflash.compactEvenBits(0xAAAA_AAAA_AAAA_AAAA), 0)
        XCTAssertEqual(Geoflash.compactEvenBits(1 << 62), 1 << 31)

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)

        for _ in 0..<1_000 {
            let value = generator.next()
            var expected: UInt64 = 0

            for bit in 0..<32 {
                expected |= (value >> (2 * bit) & 1) << bit
            }

            XCTAssertEqual(Geoflash.compactEvenBits(value), expected, "seed \(seed), \(value)")
        }

    }

    func testLongButValidHashThrows() {

        // A hash composed entirely of valid alphabet characters but far longer than the
        // maximum precision must be rejected rather than subdividing until the range
        // collapses below Double precision (which previously trapped on a force unwrap).
        let longValidHash = String(repeating: "b", count: 200)

        XCTAssertThrowsError(try Geoflash.decode(geohash: longValidHash))
        XCTAssertThrowsError(try Geoflash.bounds(geohash: longValidHash))

    }

    func testBoundaryLengths() throws {

        let validHash = "u4pruydqqvjk"
        XCTAssertEqual(validHash.count, 12)
        XCTAssertNoThrow(try Geoflash.decode(geohash: validHash))

        let tooLongHash = validHash + "0"
        XCTAssertEqual(tooLongHash.count, 13)
        XCTAssertThrowsError(try Geoflash.decode(geohash: tooLongHash))

    }

    func testKnownValueBounds() throws {

        // Test hash taken from
        // https://github.com/nh7a/Geohash/blob/master/Tests/GeohashTests/GeohashTests.swift
        let knownHash = "u4pruydqqvj"

        let bounds = try Geoflash.bounds(geohash: knownHash)

        XCTAssertEqual(bounds.latitude.min, 57.649109959602356)
        XCTAssertEqual(bounds.latitude.max, 57.649111300706863)

        XCTAssertEqual(bounds.longitude.min, 10.407439023256302)
        XCTAssertEqual(bounds.longitude.max, 10.407440364360809)

    }

}
