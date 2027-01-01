import Foundation
import SwiftUI

/// Isolated runner for environments with the Cloud SwiftUI toolchain.
/// Never add this target, fixtures or expectations to the application.
@main
struct CheckApp: App {
    var body: some Scene { WindowGroup { CheckReport() } }
}

struct CheckReport: View {
    @State private var summary = "Starting"
    var body: some View {
        VStack {
            Text("Core verification").font(.title)
            Text(summary).font(.footnote)
        }.padding()
        .task {
            var failures = [String]()
            var total = 0
            do {
                let math = Checks.math()
                total += math.total
                failures += math.failures
                summary = "Core \(total) · \(failures.count) failures"
                try await Task.sleep(nanoseconds: 80_000_000)
                let io = try await Checks.sources()
                total += io.total
                failures += io.failures
                summary = "Sources \(total) · \(failures.count) failures"
                try await Task.sleep(nanoseconds: 80_000_000)
                let probe = Parity.plot()
                failures += probe
                for i in Reference.cases.indices {
                    let mismatch = try Parity.test(i)
                    failures += mismatch
                    summary = "TS case \(i + 1) of \(Reference.cases.count) · \(failures.count) failures"
                    try await Task.sleep(nanoseconds: 22_000_000)
                }
                let data = try await Library.bootstrap()
                summary = "Checking public programs"
                try await Task.sleep(nanoseconds: 80_000_000)
                // Draw progress between the independent real-data checks.
                // The same assertions run without a UI callback in XCTest.
                let history = try await Checks.snapshot(data) { stage in
                    summary = "Checking " + stage
                    try await Task.sleep(nanoseconds: 65_000_000)
                }
                total += history.total
                failures += history.failures
                for i in Reference.historical.indices {
                    failures += try Parity.historical(i, data)
                    summary = "Public case \(i + 1) of \(Reference.historical.count) · \(failures.count) failures"
                    try await Task.sleep(nanoseconds: 22_000_000)
                }
                summary = (failures.isEmpty ? "PASS" : "FAIL") + " · \(total) checks · \(Reference.cases.count) TS boards · \(Reference.historical.count) public boards · \(Reference.probes.flatMap { $0 }.count) cursor probes\n" +
                    failures.prefix(6).joined(separator: "\n")
            } catch {
                summary = "ERROR after \(total) · \(error)\n" + failures.prefix(3).joined(separator: "\n")
            }
        }
    }
}
