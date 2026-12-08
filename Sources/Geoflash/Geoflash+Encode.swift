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
    /// - Parameters:
    ///   - latitude: The latitude to be encoded (-90...90 valid values).
    ///   - longitude: The longitude to be encoded (-180...180 valid values).
    ///   - precision: The count of characters to be included in the result (1...12 valid).
    ///
    /// - Returns: The Geohash encoded string.
    ///
    /// - Throws: ``Geoflash/CodingError/invalidEncodeArguments`` when the latitude, longitude
    ///   or precision falls outside its valid range.
    public static func encode(
        latitude: Double,
        longitude: Double,
        precision: Int = 12
    ) throws -> String {

        guard
            lat.contains(value: latitude),
            lon.contains(value: longitude),
            validPrecisions.contains(precision)
        else { throw CodingError.invalidEncodeArguments }

        var latMin = lat.min
        var latMax = lat.max
        var lonMin = lon.min
        var lonMax = lon.max
        var bits: UInt64 = 0
        let bitCount = precision * bitsPerCharacter
        var position = 0

        // Each pass takes one longitude bit then one latitude bit, so no parity branch sits in
        // the loop. Ternaries rather than if/else let the compiler emit conditional moves: the
        // bits of a random location are unpredictable, so branches would mispredict. A
        // coordinate equal to the midpoint takes the upper half.
        while position < bitCount {
            let lonMean = (lonMin + lonMax) / 2
            let isUpperLon = longitude >= lonMean

            bits = bits << 1 | (isUpperLon ? 1 : 0)
            lonMin = isUpperLon ? lonMean : lonMin
            lonMax = isUpperLon ? lonMax : lonMean
            position += 1

            guard position < bitCount else { break }

            let latMean = (latMin + latMax) / 2
            let isUpperLat = latitude >= latMean

            bits = bits << 1 | (isUpperLat ? 1 : 0)
            latMin = isUpperLat ? latMean : latMin
            latMax = isUpperLat ? latMax : latMean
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
