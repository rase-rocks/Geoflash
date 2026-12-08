# ``Geoflash``

A performance oriented Geohash implementation built on `Double` primitives.

## Overview

Geoflash encodes a latitude and longitude into a short
[Geohash](https://en.wikipedia.org/wiki/Geohash) string. It decodes a Geohash into the area it
covers, with the centre of that area and its outline as a
[GeoJSON](https://datatracker.ietf.org/doc/html/rfc7946) polygon. It is intended as a compact
base implementation that integrates into richer types as an extension, rather than a general
purpose geodesy framework.

### Encoding

```swift
let hash = try Geoflash.encode(latitude: 38.897, longitude: -77.036)
// dqcjr0bp7n74

let short = try Geoflash.encode(latitude: 38.897, longitude: -77.036, precision: 5)
// dqcjr
```

### Decoding

``Geoflash/bounds(geohash:)`` returns the area a hash covers. A longer hash covers a smaller
area.

```swift
let bounds = try Geoflash.bounds(geohash: "63tn3q") // Talca, South America

bounds.center
// (latitude: -35.42816162109375, longitude: -71.6583251953125)

bounds.polygon
// a closed ring of five [longitude, latitude] positions

bounds.contains(latitude: -35.428, longitude: -71.658)
// true
```

## Topics

### Encoding and decoding

- ``Geoflash/encode(latitude:longitude:precision:)``
- ``Geoflash/bounds(geohash:)``

### Supporting types

- ``Geoflash/Bounds``
- ``Geoflash/Range``
- ``Geoflash/CodingError``

### Deprecated

- ``Geoflash/decode(geohash:maxPointDistance:)``
