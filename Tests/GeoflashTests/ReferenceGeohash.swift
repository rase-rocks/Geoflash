/// A frozen copy of the bisection encode and decode that Geoflash used at commit `3cc7b58`.
///
/// The property tests compare Geoflash with it, so a faster rewrite must give the same results
/// bit for bit. It works on plain `Double` values and shares nothing with the module, so later
/// changes to Geoflash cannot change it. Keep it slow and obvious: do not optimise it.
enum ReferenceGeohash {

    /// The geohash base 32 alphabet.
    static let alphabet = Array("0123456789bcdefghjkmnpqrstuvwxyz")

    /// Encodes a coordinate by bisection.
    ///
    /// The arguments must be valid: latitude in -90...90, longitude in -180...180, precision in
    /// 1...12.
    static func encode(latitude: Double, longitude: Double, precision: Int) -> String {

        var latMin = -90.0
        var latMax = 90.0
        var lonMin = -180.0
        var lonMax = 180.0
        var hash: [Character] = []
        var isEven = true
        var char = 0
        var count = 0

        // Bits alternate longitude then latitude. A coordinate below the midpoint takes the
        // lower half; one equal to it or above takes the upper half and sets the bit.
        while hash.count < precision {
            if isEven {
                let mean = (lonMin + lonMax) / 2

                if longitude < mean {
                    lonMax = mean
                } else {
                    lonMin = mean
                    char |= 0b10000 >> count
                }
            } else {
                let mean = (latMin + latMax) / 2

                if latitude < mean {
                    latMax = mean
                } else {
                    latMin = mean
                    char |= 0b10000 >> count
                }
            }

            isEven.toggle()
            count += 1

            if count == 5 {
                hash.append(alphabet[char])
                char = 0
                count = 0
            }
        }

        return String(hash)

    }

    /// Decodes a hash by bisection into the latitudes and longitudes its cell covers.
    ///
    /// The hash must be valid: 1 to 12 characters, all from ``alphabet``. The original fell back
    /// to the unsplit range when a range could no longer split. That cannot happen within 12
    /// characters, so this copy leaves it out.
    static func decode(
        _ hash: String
    ) -> (latitude: (min: Double, max: Double), longitude: (min: Double, max: Double)) {

        var latMin = -90.0
        var latMax = 90.0
        var lonMin = -180.0
        var lonMax = 180.0
        var isEven = true

        for char in hash {
            guard let value = alphabet.firstIndex(of: char) else {
                preconditionFailure("\(char) is not in the geohash alphabet")
            }

            for shift in stride(from: 4, through: 0, by: -1) {
                let isUpper = (value >> shift) & 1 == 1

                if isEven {
                    let mean = (lonMin + lonMax) / 2

                    if isUpper {
                        lonMin = mean
                    } else {
                        lonMax = mean
                    }
                } else {
                    let mean = (latMin + latMax) / 2

                    if isUpper {
                        latMin = mean
                    } else {
                        latMax = mean
                    }
                }

                isEven.toggle()
            }
        }

        return (latitude: (min: latMin, max: latMax), longitude: (min: lonMin, max: lonMax))

    }

}
