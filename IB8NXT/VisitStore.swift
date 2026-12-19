import Foundation
import Observation

@MainActor
@Observable
final class VisitStore {
    private(set) var visits: [Visit] = []
    private(set) var loadFailed = false
    private let file: URL

    init(file: URL = URL.applicationSupportDirectory.appending(path: "visits.json")) {
        self.file = file
        reload()
    }

    func reload() {
        do {
            visits = try JSONDecoder().decode([Visit].self, from: Data(contentsOf: file))
            loadFailed = false
        } catch CocoaError.fileReadNoSuchFile {
            loadFailed = false
        } catch {
            // Never replace an unreadable log with an empty one.
            loadFailed = true
        }
    }

    func add(_ visit: Visit) throws {
        try commit([visit] + visits)
    }

    private func commit(_ updated: [Visit]) throws {
        guard !loadFailed else { throw CocoaError(.fileReadUnknown) }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try JSONEncoder().encode(updated).write(to: file, options: .atomic)
        visits = updated
    }

    // Include yesterday's outstanding work even though the list only shows today.
    func sync(send: (Visit) throws -> Void) throws {
        var updated = visits
        var changed = false
        for index in updated.indices where !updated[index].synced {
            do {
                try send(updated[index])
                updated[index].synced = true
                changed = true
            } catch {
                continue
            }
        }
        if changed { try commit(updated) }
    }
}

struct LocalEndpoint {
    let offline: Bool
    var directory = URL.applicationSupportDirectory.appending(path: "StubInbox")

    func send(_ visit: Visit) throws {
        guard !offline else { throw URLError(.notConnectedToInternet) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // Replaying after a crash overwrites the same receipt.
        let receipt = directory.appending(path: visit.id.uuidString + ".json")
        try JSONEncoder().encode(visit).write(to: receipt, options: .atomic)
    }
}
