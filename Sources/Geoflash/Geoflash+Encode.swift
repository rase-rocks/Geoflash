extension Geoflash {

    /// Encode latitude/longitude as [Geohash](https://en.wikipedia.org/wiki/Geohash).
    ///
    /// ```swift
    /// let hash = try Geoflash.encode(latitude: 38.897, longitude: -77.036)
    /// // dqcjr0bp7n74
    ///
    /// let short = try Geoflash.encode(latitude: 38.897, longitude: -77.036, precision: 5)
    /// // dqcjr
    /// ```
    ///
    /// A geohash reveals the location it encodes to within its cell. Choose the coarsest
    /// precision the task needs before you store or send one.
    ///
    /// - Parameters:
    ///   - latitude: The latitude to be encoded (-90...90 valid values).
    ///   - longitude: The longitude to be encoded (-180...180 valid values).
    ///   - precision: The number of characters in the hash, 1...12. Each extra character makes
    ///     the cell smaller: at the equator 12 characters cover about 3.73 cm × 1.86 cm.
    ///
    /// - Returns: The Geohash encoded string.
    ///
    /// - Throws: ``Geoflash/CodingError/invalidLatitude``,
    ///   ``Geoflash/CodingError/invalidLongitude`` or ``Geoflash/CodingError/invalidPrecision``
    ///   for the first argument outside its valid range, checked in that order.
    public static func encode(
        latitude: Double,
        longitude: Double,
        precision: Int = 12
    ) throws(CodingError) -> String {

        guard lat.contains(value: latitude) else { throw .invalidLatitude }
        guard lon.contains(value: longitude) else { throw .invalidLongitude }
        guard validPrecisions.contains(precision) else { throw .invalidPrecision }

        // Each axis keeps its lower bound with half its width, rather than both bounds. The
        // midpoint is then one add, while halving the width runs beside the chain of dependent
        // steps instead of inside it. Every value is a multiple of the width over a power of
        // two, so the arithmetic is exact and matches (min + max) / 2 bit for bit.
        var latMin = lat.min
        var lonMin = lon.min
        var latHalf = (lat.max - lat.min) / 2
        var lonHalf = (lon.max - lon.min) / 2
        var bits: UInt64 = 0
        let bitCount = precision * bitsPerCharacter
        var position = 0

        // Each pass takes one longitude bit then one latitude bit, so no parity branch sits in
        // the loop. Ternaries rather than if/else let the compiler emit conditional moves: the
        // bits of a random location are unpredictable, so branches would mispredict. A
        // coordinate equal to the midpoint takes the upper half.
        while position < bitCount {
            let lonMean = lonMin + lonHalf
            let isUpperLon = longitude >= lonMean

            bits = bits << 1 | (isUpperLon ? 1 : 0)
            lonMin = isUpperLon ? lonMean : lonMin
            lonHalf /= 2
            position += 1

            guard position < bitCount else { break }

            let latMean = latMin + latHalf
            let isUpperLat = latitude >= latMean

            bits = bits << 1 | (isUpperLat ? 1 : 0)
            latMin = isUpperLat ? latMean : latMin
            latHalf /= 2
            position += 1
        }

        let characterMask: UInt64 = (1 << bitsPerCharacter) - 1

        // Writing ASCII bytes straight into the string's storage skips building a [Character].
        return String(unsafeUninitializedCapacity: precision) { buffer in
            for index in 0..<precision {
                let shift = (precision - 1 - index) * bitsPerCharacter

                buffer[index] = alphabetBytes[Int(bits >> shift & characterMask)]
            }

            return precision
        }

    }

}
