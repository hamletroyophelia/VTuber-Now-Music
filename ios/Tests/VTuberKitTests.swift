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
        for index in Reference.historical.indices {
            XCTAssertEqual(try Parity.historical(index, data), [])
        }
        let people = Library.people
        XCTAssertEqual(people.count, 76)
        XCTAssertEqual(Set(people.map(\.id)).count, people.count)
        let channel = "UC5CwaMl1eIgY8h02uZw7u8A"
        let day = try XCTUnwrap(UTC.day("2026-12-27"))
        XCTAssertEqual(data.series(channel, .listeners)[day]?.value, 1_018_525)
        XCTAssertEqual(data.series(channel, .originals)[day]?.value, 603_843_398)
        XCTAssertFalse(data.catalogues[channel, default: []].isEmpty)
    }
}
