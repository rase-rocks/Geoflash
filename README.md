# Geoflash | Performance oriented Geohash implementation

## Background

> Geohash is a public domain geocode system invented in 2008 by Gustavo Niemeyer and (similar work in 1966) G.M. Morton, which encodes a geographic location into a short string of letters and digits. It is a hierarchical spatial data structure which subdivides space into buckets of grid shape, which is one of the many applications of what is known as a Z-order curve, and generally space-filling curves.

[Wikipedia](https://en.wikipedia.org/wiki/Geohash)

## About Geoflash

Geoflash is a performance oriented Swift implementation of the `geohash` algorithm. It is designed to perform well while remaining a small, focused base implementation.

### Things Geoflash is

+ A base implementation using `Double` primitives for arguments to be easily integrated into other types as extensions

### Things Geoflash is not

+ A general purpose geodesy framework

## Documentation

API reference documentation is provided as a DocC catalog. Build it with the
[Swift DocC Plugin](https://github.com/apple/swift-docc-plugin):

```sh
swift package generate-documentation --target Geoflash
```

## Installation

Via Swift Package Manager

## Usage

The unit tests demonstrate proper usage for common scenarios and are repeated below for quick skim read purposes.

### Encoding as Geohash

To hash a location simply pass the latitude and longitude as `Double` to the `encode(latitude:longitude)` static function.

```swift
let hash = try Geoflash.encode(latitude: 38.897, longitude: -77.036)
// dqcjr0bp7n74
```

Optionally a precision argument can be passed to limit the length of the hash and correspondingly limit the precision should the hash be decoded. The default for precision is `12`.

```swift
let hash = try Geoflash.encode(latitude: 38.897, longitude: -77.036, precision: 5)
// dqcjr
```

### Decoding a Geohash

`bounds(geohash:)` decodes a hash into the area it covers. Its `center` is the middle of the area. Its `polygon` is the outline as a closed [GeoJSON](https://datatracker.ietf.org/doc/html/rfc7946) linear ring of `[longitude, latitude]` positions, running counter-clockwise from the south-west corner back to it.

```swift
let bounds = try Geoflash.bounds(geohash: "63tn3q") // Talca, South America

bounds.center
// (latitude: -35.42816162109375, longitude: -71.6583251953125)

bounds.polygon
// [[-71.663818359375, -35.430908203125], [-71.65283203125, -35.430908203125],
//  [-71.65283203125, -35.4254150390625], [-71.663818359375, -35.4254150390625],
//  [-71.663818359375, -35.430908203125]]
```

`contains(latitude:longitude:)` tells whether a coordinate falls inside the area. It agrees with encode: a coordinate on the southern or western edge belongs to the area, while one on the northern or eastern edge belongs to its neighbour.

```swift
bounds.contains(latitude: -35.428, longitude: -71.658)
// true
```

A longer hash covers a smaller area.

```swift
let bounds = try Geoflash.bounds(geohash: "63tn3q5d84bp")

bounds.center
// (latitude: -35.43046304024756, longitude: -71.65901167318225)
```

`decode(geohash:maxPointDistance:)` is deprecated. It returns the south-west corner rather than the centre. Its four corners are not a closed GeoJSON ring either. Use `bounds(geohash:)` with its `center` or `polygon` instead.

## Precision

The precision is the number of characters in a hash. Each character adds 5 bits, shared between longitude and latitude, so each one makes the cell smaller. Widths are at the equator; they shrink with the cosine of the latitude. Heights barely change with latitude.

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

## Privacy

A geohash reveals a location to within its cell. At the default precision of 12 that cell is about 3.73 cm × 1.86 cm, small enough to single out a person standing in it. Hashes that share a prefix also reveal that their locations are close to each other.

Before you store or send a hash, cut it to the coarsest precision the task needs. Pass a lower precision to encode, or keep a prefix of a hash you already have: a prefix is the hash of the larger cell that contains the original.

```swift
let area = try Geoflash.encode(latitude: 38.897, longitude: -77.036, precision: 6)
// dqcjr0, a cell about 950 m wide by 610 m tall at this latitude

let sameArea = String("dqcjr0bp7n74".prefix(6))
// dqcjr0
```
