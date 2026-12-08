import Geoflash

/// Runs every benchmark then prints a checksum of all their results.
///
/// Each benchmark runs five times over the same seeded inputs and reports its best time per
/// operation. Every result is folded into the checksum, so the optimiser cannot delete the work.
/// The checksum depends only on the results, so it stays the same across rewrites that give the
/// same output.
@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
func runBenchmarks() {

    #if DEBUG
    print("This is a debug build. Run with -c release for meaningful numbers.\n")
    #endif

    let inputCount = 1_000_000
    var generator = SplitMix64(seed: 0x6765_6F66_6C61_7368)
    let coordinates = (0..<inputCount).map { _ in
        (latitude: Double.random(in: -90...90, using: &generator),
         longitude: Double.random(in: -180...180, using: &generator))
    }
    let hashes = coordinates.map {
        try! Geoflash.encode(latitude: $0.latitude, longitude: $0.longitude)
    }

    // One grapheme of 8 MB: a valid character followed by four million combining acute
    // accents, each two bytes in UTF-8. It has a count of 1, so only its characters are
    // invalid.
    let oversizedHash = "b" + String(repeating: "\u{0301}", count: 4_000_000)

    var checksum = 0

    checksum &+= benchmark("encode, precision 12", operationCount: inputCount) {
        var sum = 0

        for coordinate in coordinates {
            let hash = try? Geoflash.encode(latitude: coordinate.latitude,
                                            longitude: coordinate.longitude)

            sum &+= Int(hash?.utf8.last ?? 0)
        }

        return sum
    }

    checksum &+= benchmark("decode to bounds", operationCount: inputCount) {
        var sum = 0

        for hash in hashes {
            let bounds = try? Geoflash.bounds(geohash: hash)

            sum &+= Int(truncatingIfNeeded: bounds?.latitude.max.bitPattern ?? 0)
        }

        return sum
    }

    checksum &+= benchmark("decode to a point", operationCount: inputCount) {
        var sum = 0

        for hash in hashes {
            let points = try? Geoflash.decode(geohash: hash)

            sum &+= Int(truncatingIfNeeded: points?.first?.first?.bitPattern ?? 0)
        }

        return sum
    }

    checksum &+= benchmark("decode to a polygon", operationCount: inputCount) {
        var sum = 0

        for hash in hashes {
            let points = try? Geoflash.decode(geohash: hash, maxPointDistance: -1)

            sum &+= Int(truncatingIfNeeded: points?.last?.last?.bitPattern ?? 0)
        }

        return sum
    }

    // These fold in a count of acceptances, which is zero, rather than of rejections, so the
    // calibrated repeat count stays out of the checksum.
    let rejectionCount = calibratedOperationCount(checksum: &checksum) {
        (try? Geoflash.decode(geohash: oversizedHash)) == nil ? 0 : 1
    }

    checksum &+= benchmark("reject an 8 MB grapheme", operationCount: rejectionCount) {
        var sum = 0

        for _ in 0..<rejectionCount {
            sum &+= (try? Geoflash.decode(geohash: oversizedHash)) == nil ? 0 : 1
        }

        return sum
    }

    print("\nchecksum \(checksum)")

}

/// Times `body`, which performs `operationCount` operations, then prints the best time per
/// operation over `runs` runs.
///
/// - Returns: The sum of every value `body` returned, to fold into the checksum.
@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
func benchmark(
    _ name: String,
    operationCount: Int,
    runs: Int = 5,
    _ body: () -> Int
) -> Int {

    let clock = ContinuousClock()
    var best: Duration?
    var checksum = 0

    for _ in 0..<runs {
        var result = 0
        let elapsed = clock.measure { result = body() }

        checksum &+= result
        best = min(best ?? elapsed, elapsed)
    }

    let perOperation = nanoseconds(best ?? .zero) / Double(operationCount)
    let padding = String(repeating: " ", count: max(0, 28 - name.count))

    print(name + padding + format(nanoseconds: perOperation))

    return checksum

}

/// Returns how many times to repeat `body` so that one run takes about 50 milliseconds.
///
/// A slow operation then runs once per run, while a fast one runs often enough to time. The
/// trial call's result goes into `checksum` so the optimiser cannot delete it.
@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
func calibratedOperationCount(checksum: inout Int, _ body: () -> Int) -> Int {

    var result = 0
    let elapsed = ContinuousClock().measure { result = body() }
    let count = 50_000_000 / max(nanoseconds(elapsed), 1)

    checksum &+= result

    return Int(min(max(count, 1), 1_000_000))

}

@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
func nanoseconds(_ duration: Duration) -> Double {

    let (seconds, attoseconds) = duration.components

    return Double(seconds) * 1e9 + Double(attoseconds) / 1e9

}

/// Formats a time to one decimal place in nanoseconds, microseconds or milliseconds.
func format(nanoseconds: Double) -> String {

    let rounded = { (value: Double) in (value * 10).rounded() / 10 }

    if nanoseconds < 1_000 {
        return "\(rounded(nanoseconds)) ns"
    } else if nanoseconds < 1_000_000 {
        return "\(rounded(nanoseconds / 1_000)) µs"
    } else {
        return "\(rounded(nanoseconds / 1_000_000)) ms"
    }

}
