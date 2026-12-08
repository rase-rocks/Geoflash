extension Geoflash {

    /// The area a geohash covers.
    ///
    /// Get one from ``Geoflash/bounds(geohash:)``. Each geohash covers a cell of the grid its
    /// length selects. The cells of one length tile the globe without gaps or overlaps.
    public struct Bounds: Sendable, Hashable {

        /// The latitudes the area covers.
        public let latitude: Geoflash.Range

        /// The longitudes the area covers.
        public let longitude: Geoflash.Range

        /// The centre point of the area.
        public var center: (latitude: Double, longitude: Double) {
            return (latitude: (latitude.min + latitude.max) / 2,
                    longitude: (longitude.min + longitude.max) / 2)
        }

        /// The outline of the area as a closed GeoJSON linear ring.
        ///
        /// Positions are `[longitude, latitude]`. They run counter-clockwise from the south-west
        /// corner then return to it, as [RFC 7946](https://datatracker.ietf.org/doc/html/rfc7946)
        /// requires of an exterior ring, so the ring has five positions.
        public var polygon: [[Double]] {
            return [[longitude.min, latitude.min],
                    [longitude.max, latitude.min],
                    [longitude.max, latitude.max],
                    [longitude.min, latitude.max],
                    [longitude.min, latitude.min]]
        }

        /// Returns a Boolean value indicating whether a coordinate falls inside the area.
        ///
        /// This agrees with ``Geoflash/encode(latitude:longitude:precision:)``: a coordinate is
        /// inside exactly when encoding it at this area's precision gives this area's hash.
        /// A coordinate on the southern or western edge belongs to this area. One on the
        /// northern or eastern edge belongs to the neighbouring area, except at 90° latitude or
        /// 180° longitude, where there is no neighbour. Coordinates off the globe, including
        /// NaN, are never inside.
        ///
        /// - Parameters:
        ///   - latitude: The latitude of the coordinate.
        ///   - longitude: The longitude of the coordinate.
        ///
        /// - Returns: `true` when the coordinate falls inside the area.
        public func contains(latitude: Double, longitude: Double) -> Bool {

            return Self.contains(latitude, in: self.latitude, globalMax: Geoflash.lat.max)
                && Self.contains(longitude, in: self.longitude, globalMax: Geoflash.lon.max)

        }

        /// Returns a Boolean value indicating whether `value` falls in the half-open `range`, or
        /// on its upper end when that end is also the end of the globe.
        private static func contains(
            _ value: Double,
            in range: Geoflash.Range,
            globalMax: Double
        ) -> Bool {

            return range.min <= value
                && (value < range.max || (value == globalMax && range.max == globalMax))

        }

    }

}
