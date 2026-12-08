import Geoflash
import XCTest

/// Asserts that `expression` throws `expected`.
///
/// The expression must throw `Geoflash.CodingError` through typed throws, so a call that
/// throws `any Error` does not compile. That makes every use a compile-time check of the typed
/// throws too.
///
/// - Parameters:
///   - expected: The error `expression` must throw.
///   - expression: The expression to evaluate.
///   - message: A description to add to a failure.
///   - file: The file the assertion is in.
///   - line: The line the assertion is on.
func assertThrows<T>(
    _ expected: Geoflash.CodingError,
    _ expression: @autoclosure () throws(Geoflash.CodingError) -> T,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {

    do {
        let value = try expression()

        XCTFail("Expected \(expected) but got \(value). \(message())", file: file, line: line)
    } catch {
        XCTAssertEqual(error, expected, message(), file: file, line: line)
    }

}
