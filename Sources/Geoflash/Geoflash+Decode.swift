extension Geoflash {

    /// Decodes a [Geohash](https://en.wikipedia.org/wiki/Geohash) into the area it covers.
    ///
    /// A valid geohash has 1 to 12 characters, each a digit 0-9 or a lower case letter from
    /// `bcdefghjkmnpqrstuvwxyz`: the English alphabet without `a`, `i`, `l` and `o`.
    ///
    /// ```swift
    /// let bounds = try Geoflash.bounds(geohash: "63tn3q") // Talca, South America
    /// // bounds.center: (latitude: -35.42816162109375, longitude: -71.6583251953125)
    /// // bounds.polygon: a closed GeoJSON ring of five [longitude, latitude] positions
    /// ```
    ///
    /// The bounds are exact. Every bound is a multiple of 180 or 360 divided by a power of two
    /// whose numerator stays below 2^39, so a `Double` holds it exactly.
    ///
    /// - Parameter geohash: The geohash to decode.
    ///
    /// - Returns: The latitudes and longitudes the geohash covers.
    ///
    /// - Throws: ``Geoflash/CodingError/invalidGeohash`` when `geohash` is not valid.
    public static func bounds(geohash: String) throws -> Bounds {

        let bytes = geohash.utf8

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

        // Bits alternate longitude then latitude from the most significant end. Longitude bits
        // therefore sit at positions with the parity of bitCount - 1, latitude bits at the
        // other parity. Shifting an axis onto the even positions lets one compaction gather
        // its bits in order, replacing a loop of one pass a bit.
        let lonIndex = compactEvenBits(bits >> ((bitCount & 1) ^ 1))
        let latIndex = compactEvenBits(bits >> (bitCount & 1))

        let lonStep = 360 / Double(UInt64(1) << ((bitCount + 1) / 2))
        let latStep = 180 / Double(UInt64(1) << (bitCount / 2))
        let lonMin = -180 + Double(lonIndex) * lonStep
        let latMin = -90 + Double(latIndex) * latStep

        return Bounds(latitude: Range(unchecked: latMin, max: latMin + latStep),
                      longitude: Range(unchecked: lonMin, max: lonMin + lonStep))

    }

    /// Gathers the bits at the even positions of `value` into the low half, keeping their order.
    ///
    /// Bit 2n of `value` becomes bit n of the result; the odd bits are dropped. This is the
    /// standard Morton code de-interleave.
    static func compactEvenBits(_ value: UInt64) -> UInt64 {

        var bits = value & 0x5555_5555_5555_5555
        bits = (bits | bits >> 1) & 0x3333_3333_3333_3333
        bits = (bits | bits >> 2) & 0x0F0F_0F0F_0F0F_0F0F
        bits = (bits | bits >> 4) & 0x00FF_00FF_00FF_00FF
        bits = (bits | bits >> 8) & 0x0000_FFFF_0000_FFFF
        bits = (bits | bits >> 16) & 0x0000_0000_FFFF_FFFF
        return bits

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

        let range = try bounds(geohash: geohash)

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
