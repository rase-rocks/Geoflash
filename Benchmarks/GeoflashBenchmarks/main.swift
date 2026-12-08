// Times the public API. Run it in a release build:
//
//     swift run -c release GeoflashBenchmarks
//
// ContinuousClock needs macOS 13, iOS 16, tvOS 16 or watchOS 9, so the benchmarks sit behind an
// availability check.

if #available(macOS 13, iOS 16, tvOS 16, watchOS 9, *) {
    runBenchmarks()
} else {
    print("The benchmarks need ContinuousClock: macOS 13, iOS 16, tvOS 16 or watchOS 9.")
}
