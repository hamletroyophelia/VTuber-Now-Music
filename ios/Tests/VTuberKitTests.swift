import XCTest
@testable import VTuberKit

final class VTuberKitTests: XCTestCase {
    func testTSBoards() throws {
        for index in Reference.cases.indices {
            XCTAssertEqual(try Parity.test(index), [])
        }
        XCTAssertEqual(Parity.plot(), [])
    }

    func testUTCPlaybackAndGaps() {
        XCTAssertEqual(Checks.math().failures, [])
    }

    func testSourcesAndCache() async throws {
        let log = try await Checks.sources()
        XCTAssertEqual(log.failures, [])
    }

    func testHistoricalSnapshot() async throws {
        let data = try await Library.bootstrap()
        let log = try await Checks.snapshot(data)
        XCTAssertEqual(log.failures, [])
        for index in Reference.historical.indices {
            XCTAssertEqual(try Parity.historical(index, data), [])
        }
        let channel = "UC5CwaMl1eIgY8h02uZw7u8A"
        XCTAssertFalse(data.catalogues[channel, default: []].isEmpty)
    }
}
