import XCTest

@testable import Geoflash

final class GeoflashDecodeTests: XCTestCase {

    func testInvalidGeohashes() {

        let cases: [(hash: String, error: Geoflash.CodingError)] = [
            ("", .invalidLength),
            ("u4pruydqqvjk0", .invalidLength),
            (String(repeating: "b", count: 200), .invalidLength),
            ("notahash", .invalidCharacter),
            ("u4aruydqqvj", .invalidCharacter),
            ("U4PRUYDQQVJK", .invalidCharacter),
            ("u4pr ydqqvjk", .invalidCharacter),
            ("ééééé", .invalidCharacter)
        ]

        for (hash, error) in cases {
            assertThrows(error, try Geoflash.bounds(geohash: hash), hash.debugDescription)
        }

    }

    func testLengthIsCheckedBeforeCharacters() {

        // Thirteen characters, one of them invalid.
        assertThrows(.invalidLength, try Geoflash.bounds(geohash: "u4aruydqqvjk0"))

        // Seven two byte characters are fourteen UTF-8 bytes.
        assertThrows(.invalidLength, try Geoflash.bounds(geohash: "ééééééé"))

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

    /// Asserts that decode succeeds exactly when `hash` is valid, otherwise throws the error the
    /// checks give in order.
    ///
    /// A hash is valid when it has 1 to 12 characters, every one of them from the alphabet. An
    /// invalid hash throws `invalidLength` when it has fewer than 1 or more than 12 UTF-8 bytes,
    /// otherwise `invalidCharacter`.
    private func assertDecodeAgreesWithOracle(
        _ hash: String,
        seed: UInt64,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {

        let isValid = Geoflash.validPrecisions.contains(hash.count)
            && hash.allSatisfy { Geoflash.alphabet.contains($0) }
        let message = "seed \(seed), hash \(hash.debugDescription)"

        do {
            _ = try Geoflash.bounds(geohash: hash)

            XCTAssertTrue(isValid, message, file: file, line: line)
        } catch {
            let expected: Geoflash.CodingError = Geoflash.validPrecisions.contains(hash.utf8.count)
                ? .invalidCharacter
                : .invalidLength

            XCTAssertFalse(isValid, message, file: file, line: line)
            XCTAssertEqual(error, expected, message, file: file, line: line)
        }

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

        assertThrows(.invalidLength, try Geoflash.bounds(geohash: longValidHash))

    }

    func testBoundaryLengths() throws {

        let validHash = "u4pruydqqvjk"
        XCTAssertEqual(validHash.count, 12)
        XCTAssertNoThrow(try Geoflash.bounds(geohash: validHash))

        let tooLongHash = validHash + "0"
        XCTAssertEqual(tooLongHash.count, 13)
        assertThrows(.invalidLength, try Geoflash.bounds(geohash: tooLongHash))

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
