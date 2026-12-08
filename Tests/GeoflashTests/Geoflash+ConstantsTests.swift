import XCTest

@testable import Geoflash

final class GeoflashConstantsTests: XCTestCase {

    func testAllCharsMapToTheirIndex() {

        for (index, char) in Geoflash.alphabet.enumerated() {
            let result = Geoflash.alphabetMap[char]

            XCTAssertEqual(result, index)
        }

    }

    func testAlphabetCoversTheFiveBitRange() {
        XCTAssertEqual(Geoflash.alphabet.count, 1 << Geoflash.bitsPerCharacter)
    }

    func testAlphabetBytesMatchTheAlphabet() {

        XCTAssertEqual(Geoflash.alphabetBytes.count, Geoflash.alphabet.count)

        for (byte, char) in zip(Geoflash.alphabetBytes, Geoflash.alphabet) {
            XCTAssertEqual(byte, char.asciiValue, "\(char)")
        }

    }

    func testDecodeTableMapsAlphabetBytesToTheirIndex() {

        XCTAssertEqual(Geoflash.decodeTable.count, 256)

        for (index, byte) in Geoflash.alphabetBytes.enumerated() {
            XCTAssertEqual(Geoflash.decodeTable[Int(byte)], Int8(index), "byte \(byte)")
        }

    }

    func testDecodeTableRejectsEveryOtherByte() {

        let alphabetBytes = Set(Geoflash.alphabetBytes)
        let otherBytes = (0...255).filter { !alphabetBytes.contains(UInt8($0)) }

        XCTAssertEqual(otherBytes.count, 224)

        for byte in otherBytes {
            XCTAssertEqual(Geoflash.decodeTable[byte], -1, "byte \(byte)")
        }

    }

}
