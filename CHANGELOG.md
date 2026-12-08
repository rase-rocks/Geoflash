# Changelog

## 0.2.0

Geoflash 0.2.0 adds a `Bounds` type for decoded geohashes, precise errors thrown with typed throws
and a large speed-up. It needs Swift 6.4.

### Breaking changes

- **Swift 6.4 is required.** 0.1.0 used tools version 5.10. Geoflash now builds in Swift 6 language
  mode, with minimum platforms of macOS 12, iOS 15, tvOS 15 and watchOS 9. 0.1.0 declared none.
  *What to do:* stay on 0.1.0 for an older toolchain or platform.
- **`Geoflash` is a caseless enum rather than a struct,** so `Geoflash()` no longer compiles.
  *What to do:* call the static functions on the type. No instance was ever needed.
- **Decoding a hash longer than 12 characters throws `CodingError.invalidLength`.** 0.1.0 decoded
  such hashes, then crashed on very long ones. *What to do:* keep the first 12 characters with
  `String(hash.prefix(12))`.

### Deprecated

- **`decode(geohash:maxPointDistance:)`** will be removed in a later release. Use
  `bounds(geohash:)`, then its `center` for a point or its `polygon` for the outline. Two
  differences to watch for:
  - `center` is the middle of the cell. The deprecated function returned the south-west corner,
    which is `[bounds.longitude.min, bounds.latitude.min]`.
  - `polygon` is a closed GeoJSON ring of five positions. The deprecated function returned the four
    corners without closing the ring.

### Added

- `Geoflash.Bounds`, the area a geohash covers. It offers:
  - `center`, the middle of the cell;
  - `polygon`, a closed GeoJSON linear ring running counter-clockwise;
  - `contains(latitude:longitude:)`, which agrees with encode on every edge.
- `Geoflash.bounds(geohash:)`, which decodes a hash into its `Bounds`.
- `Geoflash.CodingError` is public. It has five cases: `invalidLatitude`, `invalidLongitude`,
  `invalidPrecision`, `invalidLength` and `invalidCharacter`. `encode`, `bounds(geohash:)` and the
  deprecated `decode` throw it with typed throws, checking their arguments in a documented order.
  0.1.0's error type was internal.
- `Geoflash.Range` makes `min`, `max` and `contains(value:)` public. It conforms to `Sendable`
  and `Hashable`.
- DocC documentation, with the cell size at each precision plus a note on privacy.
- A benchmark target: `swift run -c release GeoflashBenchmarks`.

### Fixed

- Decoding a long string of valid characters no longer crashes.
- Decoding no longer walks oversized input before rejecting it. An 8 MB string took 188 ms to
  reject; it now takes 6 ns.

Encoding and decoding give the same results as 0.1.0. Property tests against a frozen copy of the
earlier algorithm check this, with samples biased onto cell edges.

### Changed

- Geoflash depends on the Swift DocC Plugin to build its documentation.

### Performance

Release build on an Apple M3 Max, 0.1.0 then 0.2.0:

| Operation | 0.1.0 | 0.2.0 |
|---|---|---|
| Encode, precision 12 | 196 ns | 67 ns |
| Decode to a point (0.1.0) or to bounds (0.2.0) | 2.4 M-BM-5s | 21 ns |
| Decode to a polygon | 2.6 M-BM-5s | 273 ns |
| Reject an 8 MB string | 188 ms | 6 ns |

0.1.0's polygon had four corners. 0.2.0's is a closed ring of five positions.

## 0.1.0

The first release.
