extension Geoflash {

    /// Decodes a hash into the latitudes and longitudes its cell covers.
    ///
    /// The bounds are exact. Every bound is a multiple of 180 or 360 divided by a power of two
    /// whose numerator stays below 2^39, so a `Double` holds it exactly. Bisection gives the same
    /// values bit for bit.
    ///
    /// - Throws: ``Geoflash/CodingError/invalidGeohash`` when `hash` is not 1 to 12 characters
    ///   from the ``alphabet``.
    static func decode(
        rangeOf hash: String
    ) throws -> (latitude: Geoflash.Range, longitude: Geoflash.Range) {

        let bytes = hash.utf8

        // Valid hashes are ASCII, so the UTF-8 count is the character count. Reading it first
        // rejects oversized input without walking it.
        guard validPrecisions.contains(bytes.count) else {
            throw CodingError.invalidGeohash
        }

        var bits: UInt64 = 0

        for byte in bytes {
            let value = decodeTable[Int(byte)]

            guard value >= 0 else {
                throw CodingError.invalidGeohash
            }

            bits = bits << bitsPerCharacter | UInt64(value)
        }

        let bitCount = bytes.count * bitsPerCharacter
        var lonIndex: UInt64 = 0
        var latIndex: UInt64 = 0
        var position = 0

        // Bits alternate longitude then latitude from the most significant end. Taking one of
        // each per pass keeps a parity branch out of the loop.
        while position < bitCount {
            lonIndex = lonIndex << 1 | (bits >> (bitCount - 1 - position) & 1)
            position += 1

            guard position < bitCount else { break }

            latIndex = latIndex << 1 | (bits >> (bitCount - 1 - position) & 1)
            position += 1
        }

        let lonStep = 360 / Double(UInt64(1) << ((bitCount + 1) / 2))
        let latStep = 180 / Double(UInt64(1) << (bitCount / 2))
        let lonMin = -180 + Double(lonIndex) * lonStep
        let latMin = -90 + Double(latIndex) * latStep

        return (
            latitude: Range(unchecked: latMin, max: latMin + latStep),
            longitude: Range(unchecked: lonMin, max: lonMin + lonStep)
        )

    }

    /// Decodes a [Geohash](https://en.wikipedia.org/wiki/Geohash) encoded string.
    ///
    /// To be a valid Geohash the `String` passed must contain only digits 0-9 and lower case
    /// letters from the set `bcdefghjkmnpqrstuvwxyz`. This is the English language alphabet,
    /// excluding the letters `a`, `i`, `l` and `o`, and must be between 1 and 12 characters long.
    ///
    /// ```swift
    /// let hash = "63tn3q5d84bp" // Talca, South America
    /// let points = try Geoflash.decode(geohash: hash)
    /// // [[-71.65901184082031, -35.43046312406659]]
    /// ```
    ///
    /// - Parameters:
    ///   - geohash: The `String` value to attempt to decode.
    ///   - maxPointDistance: The largest span, in degrees, that a decoded range may cover
    ///     before a bounding polygon is returned instead of a single point. Defaults to
    ///     `0.000001`, which yields a single point for 12 character hashes and a polygon otherwise.
    ///
    /// - Returns: An array of [GeoJSON](https://datatracker.ietf.org/doc/html/rfc7946)
    ///   encoded `[longitude, latitude]` coordinates. A single point when the decoded range is
    ///   within `maxPointDistance`, otherwise the four corners of the bounding polygon.
    ///
    /// - Throws: ``Geoflash/CodingError/invalidGeohash`` when passed an invalid geohash.
    public static func decode(
        geohash: String,
        maxPointDistance: Double = 0.000001
    ) throws -> [[Double]] {

        let range = try decode(rangeOf: geohash)

        let pointDistance = max(
            abs(range.latitude.max - range.latitude.min),
            abs(range.longitude.max - range.longitude.min)
        )

        return pointDistance <= maxPointDistance
            ? [[range.longitude.min, range.latitude.min]]
            : [[range.longitude.min, range.latitude.min],
               [range.longitude.max, range.latitude.min],
               [range.longitude.max, range.latitude.max],
               [range.longitude.min, range.latitude.max]]

    }

}
