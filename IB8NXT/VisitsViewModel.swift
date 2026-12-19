import Foundation
import Observation

@MainActor
@Observable
final class VisitsViewModel {
    private let store: VisitStore
    private let defaults: UserDefaults
    private(set) var syncSaveFailed = false

    var offline: Bool {
        didSet {
            defaults.set(offline, forKey: "simulateOffline")
            sync()
        }
    }

    convenience init() {
        self.init(store: VisitStore())
    }

    init(store: VisitStore, defaults: UserDefaults = .standard) {
        self.store = store
        self.defaults = defaults
        offline = defaults.bool(forKey: "simulateOffline")
    }

    var loadFailed: Bool { store.loadFailed }
    var pendingCount: Int { store.visits.count { !$0.synced } }

    func visits(on date: Date) -> [Visit] {
        store.visits.filter {
            Calendar.autoupdatingCurrent.isDate($0.date, inSameDayAs: date)
        }
    }

    func reload() {
        store.reload()
        sync()
    }

    func add(_ visit: Visit) throws {
        try store.add(visit)
        sync()
    }

    func runSyncLoop() async {
        while !Task.isCancelled {
            sync()
            do { try await Task.sleep(for: .seconds(5)) }
            catch { return }
        }
    }

    func sync() {
        do {
            try store.sync(send: LocalEndpoint(offline: offline).send)
            syncSaveFailed = false
        } catch {
            syncSaveFailed = true
        }
    }
}
