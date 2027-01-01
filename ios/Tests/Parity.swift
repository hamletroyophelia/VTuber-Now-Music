import Foundation
#if canImport(VTuberKit)
@testable import VTuberKit
#endif

enum Parity {
    private struct Input: Decodable {
        let id: String
        let points: [[Int]]
        let monthly: [Report]
    }

    private struct Report: Decodable {
        let day: Day
        let value: [Count]
        init(from decoder: Decoder) throws {
            var row = try decoder.unkeyedContainer()
            day = try row.decode(Day.self)
            value = try row.decode([Count].self)
        }
    }

    private struct Expected: Decodable {
        let field: Metric
        let period: Int
        let recent, growth: Bool
        let dates, frames: [Day]
        let peak: Count
        let checks: [Frame]
    }

    private struct Frame: Decodable {
        let day: Day
        let previous: Day?
        let rows: [String]
    }

    private static let input = try! JSONDecoder().decode([Input].self, from: Data(Reference.entries.utf8))
    private static let artists = input.map {
        Artist(id: $0.id, name: $0.id, alias: "", official: $0.id, chart: "", spotify: "", color: "", avatar: "")
    }
    private static let archive: Archive = {
        var value = Archive()
        for entry in input {
            var samples = Series()
            for p in entry.points {
                let report = entry.monthly.first { $0.day == p[0] }
                samples[p[0]] = Reading(Count(p[1]), monthly: report?.value[1], reportedTotal: report?.value[0])
            }
            for field in Metric.allCases { value.merge(samples, id: entry.id, metric: field) }
        }
        return value
    }()

    static func test(_ index: Int) throws -> [String] {
        try compare(Reference.cases[index], label: "synthetic #\(index)", archive, artists)
    }

    static func historical(_ index: Int, _ snapshot: Archive) throws -> [String] {
        try compare(Reference.historical[index], label: "public #\(index)", snapshot, Library.people)
    }

    private static func compare(_ json: String, label: String, _ archive: Archive, _ artists: [Artist]) throws -> [String] {
        let ref = try JSONDecoder().decode(Expected.self, from: Data(json.utf8))
        let filter = Filter(metric: ref.field, growth: ref.growth, recent: ref.recent, weekly: ref.period == 7)
        let board = Board(filter, archive, artists)
        var problems = [String]()
        if board.dates != ref.dates { problems.append("dates") }
        if board.frames != ref.frames { problems.append("frames") }
        if board.peak != ref.peak { problems.append("peak \(board.peak)/\(ref.peak)") }
        for frame in ref.checks {
            let rows = board.placed(on: frame.day, after: frame.previous)
            let values = rows.map { place -> String in
                let row = place.row
                let change = row.change.map { String($0) } ?? "x"
                return "\(row.id),\(row.total),\(change),\(row.score),\(place.movement),\(row.pending ? 1 : 0)"
            }
            if values != frame.rows {
                let first = zip(values, frame.rows).first { $0 != $1 }
                problems.append("day \(frame.day) \(first?.0 ?? String(values.count)) / \(first?.1 ?? String(frame.rows.count))")
                break
            }
        }
        return problems.map { label + " " + $0 }
    }

    static func plot() -> [String] {
        let series = archive.series("_", .views)
        let trend = Trend(series, through: nil, recent: false)
        let measured = Reference.fractions.compactMap { trend.nearest(to: $0) }
        return Reference.probes.allSatisfy { measured == $0 } ? [] : ["trend probes"]
    }
}
