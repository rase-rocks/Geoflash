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
    /// - Throws: ``Geoflash/CodingError/invalidLength`` when `geohash` has fewer than 1 or more
    ///   than 12 UTF-8 bytes, otherwise ``Geoflash/CodingError/invalidCharacter`` when one of its
    ///   characters is outside the alphabet.
    public static func bounds(geohash: String) throws(CodingError) -> Bounds {

        let bytes = geohash.utf8

        // Valid hashes are ASCII, so the UTF-8 count is the character count. Reading it first
        // rejects oversized input without walking it.
        guard validPrecisions.contains(bytes.count) else {
            throw .invalidLength
        }

        var bits: UInt64 = 0

        for byte in bytes {
            let value = decodeTable[Int(byte)]

            guard value >= 0 else {
                throw .invalidCharacter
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

    /// Decodes a [Geohash](https://en.wikipedia.org/wiki/Geohash) into a point or the corners of
    /// the area it covers.
    ///
    /// Use ``bounds(geohash:)`` instead, with its ``Bounds/center`` for a point or its
    /// ``Bounds/polygon`` for the outline. The point this returns is the south-west corner rather
    /// than the centre. Its four corners do not close the ring, so they are not a valid GeoJSON
    /// polygon.
    ///
    /// ```swift
    /// let hash = "63tn3q5d84bp" // Talca, South America
    /// let points = try Geoflash.decode(geohash: hash)
    /// // [[-71.65901184082031, -35.43046312406659]]
    /// ```
    ///
    /// - Parameters:
    ///   - geohash: The geohash to decode. ``bounds(geohash:)`` describes a valid one.
    ///   - maxPointDistance: The largest span, in degrees, that the area may cover on either
    ///     axis before the corners are returned instead of a single point. The default of
    ///     `0.000001` gives a single point for 12 character hashes and the corners otherwise.
    ///     Positive infinity always gives a single point. NaN, zero, negative values and
    ///     negative infinity always give the corners.
    ///
    /// - Returns: `[longitude, latitude]` positions: the south-west corner alone when the area
    ///   spans no more than `maxPointDistance` on both axes, otherwise the four corners running
    ///   counter-clockwise from the south-west.
    ///
    /// - Throws: The errors ``bounds(geohash:)`` throws.
    @available(*, deprecated, message: "Use bounds(geohash:) with its center or polygon.")
    public static func decode(
        geohash: String,
        maxPointDistance: Double = 0.000001
    ) throws(CodingError) -> [[Double]] {

        let area = try bounds(geohash: geohash)

        let pointDistance = max(
            abs(area.latitude.max - area.latitude.min),
            abs(area.longitude.max - area.longitude.min)
        )

        return pointDistance <= maxPointDistance
            ? [[area.longitude.min, area.latitude.min]]
            : [[area.longitude.min, area.latitude.min],
               [area.longitude.max, area.latitude.min],
               [area.longitude.max, area.latitude.max],
               [area.longitude.min, area.latitude.max]]

    }

}
