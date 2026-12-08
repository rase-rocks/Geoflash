extension Geoflash {

    /// The latitudes a coordinate may take.
    static let lat = Geoflash.Range(unchecked: -90.0, max: 90.0)

    /// The longitudes a coordinate may take.
    static let lon = Geoflash.Range(unchecked: -180.0, max: 180.0)

    /// The lengths a geohash may have, which are also the precisions encode accepts.
    static let validPrecisions = 1...12

    /// The number of bits each character of a geohash holds.
    ///
    /// Each character indexes the 32 character ``alphabet``, so it holds 5 bits.
    static let bitsPerCharacter = 5

    /// The [base 32 alphabet](https://en.wikipedia.org/wiki/Base32) used for Geohash.
    ///
    /// A description of the base 32 encoding used by Geohash can be found on
    /// [Wikipedia](https://en.wikipedia.org/wiki/Geohash#Textual_representation)
    static let alphabet = Array("0123456789bcdefghjkmnpqrstuvwxyz")

    /// The ASCII byte of each ``alphabet`` character, in the same order.
    static let alphabetBytes = Array(String(alphabet).utf8)

    /// Maps every byte to its value in the ``alphabet``, or to `-1` when the byte is not an
    /// alphabet character.
    ///
    /// It has an entry for each of the 256 byte values, so any UTF-8 byte can index it.
    static let decodeTable: [Int8] = {

        var table = [Int8](repeating: -1, count: 256)

        for (value, byte) in alphabetBytes.enumerated() {
            table[Int(byte)] = Int8(value)
        }

        return table

    }()

    /// A `Dictionary` mapping each alphabet `Character` to its 0...31 value.
    ///
    /// Decoding reads the ``bitsPerCharacter`` bits of each value directly, so no intermediate
    /// string representation is required.
    static let alphabetMap = alphabet
        .enumerated()
        .reduce(into: [Character: Int]()) { $0[$1.element] = $1.offset }

}
