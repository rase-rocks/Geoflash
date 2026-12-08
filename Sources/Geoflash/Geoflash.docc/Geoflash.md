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

### Precision

The precision is the number of characters in a hash. Each character adds 5 bits, shared
between longitude and latitude, so each one makes the cell smaller. Widths are at the equator;
they shrink with the cosine of the latitude. Heights barely change with latitude.

| Precision | Width | Height |
|---|---|---|
| 1 | 5,009 km | 5,001 km |
| 2 | 1,252 km | 625 km |
| 3 | 157 km | 156 km |
| 4 | 39.1 km | 19.5 km |
| 5 | 4.89 km | 4.88 km |
| 6 | 1.22 km | 610 m |
| 7 | 153 m | 153 m |
| 8 | 38.2 m | 19.1 m |
| 9 | 4.78 m | 4.77 m |
| 10 | 1.19 m | 59.6 cm |
| 11 | 14.9 cm | 14.9 cm |
| 12 | 3.73 cm | 1.86 cm |

### Privacy

A geohash reveals a location to within its cell. At the default precision of 12 that cell is
about 3.73 cm × 1.86 cm, small enough to single out a person standing in it. Hashes that share a
prefix also reveal that their locations are close to each other.

Before you store or send a hash, cut it to the coarsest precision the task needs. Pass a lower
precision to encode, or keep a prefix of a hash you already have: a prefix is the hash of the
larger cell that contains the original.

```swift
let area = try Geoflash.encode(latitude: 38.897, longitude: -77.036, precision: 6)
// dqcjr0, a cell about 950 m wide by 610 m tall at this latitude

let sameArea = String("dqcjr0bp7n74".prefix(6))
// dqcjr0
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
