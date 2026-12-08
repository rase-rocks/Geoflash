extension Geoflash {

    /// The errors encoding or decoding a geohash can throw.
    ///
    /// Each function checks its arguments in a fixed order and throws for the first that fails.
    /// ``Geoflash/encode(latitude:longitude:precision:)`` checks the latitude, then the
    /// longitude, then the precision. ``Geoflash/bounds(geohash:)`` checks the length, then the
    /// characters.
    public enum CodingError: Error, Hashable {

        /// The latitude is NaN or outside -90...90.
        case invalidLatitude

        /// The longitude is NaN or outside -180...180.
        case invalidLongitude

        /// The precision is outside 1...12.
        case invalidPrecision

        /// The geohash has fewer than 1 or more than 12 UTF-8 bytes.
        ///
        /// Every alphabet character is one byte, so for a hash of alphabet characters this is
        /// its length. A hash with other characters can have 12 characters or fewer yet more
        /// than 12 bytes; it throws this error too.
        case invalidLength

        /// The geohash contains a character outside the geohash alphabet.
        case invalidCharacter

    }

}
