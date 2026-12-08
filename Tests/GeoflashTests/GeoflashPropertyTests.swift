import Foundation
import XCTest

@testable import Geoflash

/// Checks properties of Geoflash over seeded random samples.
///
/// One test compares encode and decode with ``ReferenceGeohash``, so it guards rewrites: any
/// change in output fails it. Another checks that `Bounds.contains` agrees with encode. Set
/// `GEOFLASH_PROPERTY_SAMPLES` in the environment for a deeper run than the default.
final class GeoflashPropertyTests: XCTestCase {

    /// The number of samples each test draws.
    private static let sampleCount = ProcessInfo.processInfo
        .environment["GEOFLASH_PROPERTY_SAMPLES"]
        .flatMap { Int($0) } ?? 20_000

    /// The number of failing samples a test reports before it stops.
    private static let failureLimit = 10

    func testEncodeAndDecodeMatchTheReference() {

        checkSamples { generator in
            let sample = Sample.random(using: &generator)
            let problems = problems(with: sample)

            return problems.isEmpty
                ? nil
                : "\(sample): " + problems.joined(separator: "; ")
        }

    }

    func testContainsAgreesWithEncode() {

        // A point near a cell must be inside it exactly when encoding the point at the cell's
        // precision gives the cell's hash. Points off the globe are never inside: encode
        // rejects them.
        checkSamples { generator in
            let sample = Sample.random(using: &generator)

            do {
                let hash = try Geoflash.encode(latitude: sample.latitude,
                                               longitude: sample.longitude,
                                               precision: sample.precision)
                let bounds = try Geoflash.bounds(geohash: hash)
                let latitude = nearbyValue(around: bounds.latitude, using: &generator)
                let longitude = nearbyValue(around: bounds.longitude, using: &generator)
                let isInside = bounds.contains(latitude: latitude, longitude: longitude)
                let isInCell = (try? Geoflash.encode(latitude: latitude,
                                                     longitude: longitude,
                                                     precision: sample.precision)) == hash

                guard isInside != isInCell else { return nil }

                return "cell \(hash), latitude \(latitude), longitude \(longitude): "
                    + "contains says \(isInside), encode says \(isInCell)"
            } catch {
                return "\(sample) threw \(error)"
            }
        }

    }

    /// Draws ``sampleCount`` seeded samples then reports each one that `check` finds failing.
    ///
    /// Every failure names the seed, so it can be replayed. The test stops after
    /// ``failureLimit`` failures.
    ///
    /// - Parameter check: Draws a sample from the generator then returns a description of how
    ///   it fails, or `nil` when it passes.
    private func checkSamples(_ check: (inout SplitMix64) -> String?) {

        let seed = UInt64.random(in: .min ... .max)
        var generator = SplitMix64(seed: seed)
        var failureCount = 0

        for index in 0..<Self.sampleCount {
            guard let failure = check(&generator) else { continue }

            XCTFail("seed \(seed), sample \(index), \(failure)")
            failureCount += 1

            guard failureCount < Self.failureLimit else { break }
        }

    }

    /// Returns a value on or near `range`.
    ///
    /// Six in ten are an end of the range or one ulp either side of an end, where cell
    /// membership changes. The rest are uniform within one width of the range, so they land in
    /// the range or in a neighbour, sometimes off the globe.
    private func nearbyValue<T: RandomNumberGenerator>(
        around range: Geoflash.Range,
        using generator: inout T
    ) -> Double {

        let width = range.max - range.min

        switch Int.random(in: 0..<10, using: &generator) {
        case 0:
            return range.min
        case 1:
            return range.max
        case 2:
            return range.min.nextDown
        case 3:
            return range.min.nextUp
        case 4:
            return range.max.nextDown
        case 5:
            return range.max.nextUp
        default:
            return Double.random(in: (range.min - width)...(range.max + width), using: &generator)
        }

    }

    /// Returns a description of each property that `sample` breaks.
    private func problems(with sample: Sample) -> [String] {

        var problems: [String] = []

        do {
            let hash = try Geoflash.encode(latitude: sample.latitude,
                                           longitude: sample.longitude,
                                           precision: sample.precision)
            let referenceHash = ReferenceGeohash.encode(latitude: sample.latitude,
                                                        longitude: sample.longitude,
                                                        precision: sample.precision)

            if hash != referenceHash {
                problems.append("encode gave \(hash), the reference \(referenceHash)")
            }

            let isAlphabetOnly = hash.allSatisfy { Geoflash.alphabet.contains($0) }

            if hash.count != sample.precision || !isAlphabetOnly {
                problems.append("\(hash) is not \(sample.precision) alphabet characters")
            }

            let bounds = try Geoflash.bounds(geohash: hash)
            let (latitude, longitude) = (bounds.latitude, bounds.longitude)
            let reference = ReferenceGeohash.decode(hash)

            if !isIdentical(latitude, reference.latitude)
                || !isIdentical(longitude, reference.longitude) {
                problems.append("decode gave \(describe(latitude)), \(describe(longitude)), "
                    + "the reference \(reference.latitude), \(reference.longitude)")
            }

            if !latitude.contains(value: sample.latitude)
                || !longitude.contains(value: sample.longitude) {
                problems.append("\(describe(latitude)), \(describe(longitude)) "
                    + "does not contain the sample")
            }

            let cornerHash = try Geoflash.encode(latitude: latitude.min,
                                                 longitude: longitude.min,
                                                 precision: sample.precision)

            if cornerHash != hash {
                problems.append("the south-west corner encodes to \(cornerHash), not \(hash)")
            }
        } catch {
            problems.append("threw \(error)")
        }

        return problems

    }

    /// Returns a Boolean value indicating whether both bounds match bit for bit.
    ///
    /// Comparing bit patterns tells `-0.0` from `0.0`, which `==` does not.
    private func isIdentical(
        _ range: Geoflash.Range,
        _ reference: (min: Double, max: Double)
    ) -> Bool {

        return range.min.bitPattern == reference.min.bitPattern
            && range.max.bitPattern == reference.max.bitPattern

    }

    private func describe(_ range: Geoflash.Range) -> String {
        return "(min: \(range.min), max: \(range.max))"
    }

}

/// A valid coordinate and precision to encode.
private struct Sample: CustomStringConvertible {

    let latitude: Double

    let longitude: Double

    let precision: Int

    var description: String {
        return "latitude \(latitude), longitude \(longitude), precision \(precision)"
    }

    /// Returns a random sample.
    ///
    /// Nine in ten are uniform over the globe. The rest sit exactly on a cell edge or one ulp
    /// below it, where a rewrite is most likely to differ. The edge comes from a grid no finer
    /// than the sample's precision, so it is also an edge of the cell being encoded.
    static func random<T: RandomNumberGenerator>(using generator: inout T) -> Sample {

        let precision = Int.random(in: 1...12, using: &generator)

        guard Int.random(in: 0..<10, using: &generator) == 0 else {
            return Sample(latitude: Double.random(in: -90...90, using: &generator),
                          longitude: Double.random(in: -180...180, using: &generator),
                          precision: precision)
        }

        let bitCount = Int.random(in: 1...precision, using: &generator) * 5

        // Longitude takes the first bit of each pair, so it gets the extra bit of an odd count.
        return Sample(latitude: edge(in: -90...90,
                                     cellCount: 1 << (bitCount / 2),
                                     using: &generator),
                      longitude: edge(in: -180...180,
                                      cellCount: 1 << ((bitCount + 1) / 2),
                                      using: &generator),
                      precision: precision)

    }

    /// Returns a random edge of a grid that splits `bounds` into `cellCount` cells, or the value
    /// one ulp below that edge when that value is still inside `bounds`.
    ///
    /// Each edge is a multiple of a power of two fraction of the span, so it is exact.
    private static func edge<T: RandomNumberGenerator>(
        in bounds: ClosedRange<Double>,
        cellCount: Int,
        using generator: inout T
    ) -> Double {

        let step = (bounds.upperBound - bounds.lowerBound) / Double(cellCount)
        let index = Int.random(in: 0...cellCount, using: &generator)
        let edge = bounds.lowerBound + Double(index) * step

        return edge > bounds.lowerBound && Bool.random(using: &generator)
            ? edge.nextDown
            : edge

    }

}
