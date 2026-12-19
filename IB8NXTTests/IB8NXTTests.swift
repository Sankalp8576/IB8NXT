import Foundation
import Testing
import UIKit
@testable import IB8NXT

@MainActor
struct VisitStoreTests {
    @Test func retriesOnlyPendingVisitsAcrossRestarts() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let store = VisitStore(file: file)
        let first = Visit(date: .distantPast, shop: "Market", outcome: .closed, note: "Monday")
        let second = Visit(shop: "Bakery", outcome: .order, note: "")
        try store.add(first)
        try store.add(second)
        try store.sync { visit in
            if visit.id == first.id { throw URLError(.notConnectedToInternet) }
        }

        let reopened = VisitStore(file: file)
        #expect(reopened.visits.map(\.synced) == [true, false])
        #expect(reopened.visits.last?.note == "Monday")
        var sent: [UUID] = []
        try reopened.sync { sent.append($0.id) }
        try VisitStore(file: file).sync { sent.append($0.id) }
        #expect(sent == [first.id])
        #expect(VisitStore(file: file).visits.map(\.synced) == [true, true])
    }

    @Test func photoSurvivesOfflineRetryAndIsDeliveredOnce() throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appending(path: "visits.json")
        let store = VisitStore(file: file)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4))
            .jpegData(withCompressionQuality: 0.75) { context in
                context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
            }
        let visit = Visit(shop: "Market", outcome: .order, note: "", photo: photo)
        try store.add(visit)
        let inbox = directory.appending(path: "inbox")
        try store.sync(send: LocalEndpoint(offline: true, directory: inbox).send)

        let reopened = VisitStore(file: file)
        #expect(reopened.visits.first?.synced == false)
        #expect(reopened.visits.first?.photo == photo)
        let endpoint = LocalEndpoint(offline: false, directory: inbox)
        try reopened.sync(send: endpoint.send)
        try reopened.sync { _ in Issue.record("Delivered visit was sent again") }
        let receipt = inbox.appending(path: visit.id.uuidString + ".json")
        let delivered = try JSONDecoder().decode(Visit.self, from: Data(contentsOf: receipt))
        #expect(delivered.photo == photo)
        #expect(VisitStore(file: file).visits.first?.synced == true)
    }

    @Test func unreadableLogIsPreserved() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let bytes = Data("invalid".utf8)
        try bytes.write(to: file)
        let store = VisitStore(file: file)
        #expect(store.loadFailed)
        #expect(throws: CocoaError.self) {
            try store.add(Visit(shop: "Shop", outcome: .closed, note: ""))
        }
        #expect(try Data(contentsOf: file) == bytes)
    }

    @Test func formValidatesAndPreservesDraftOnFailure() {
        let form = VisitFormViewModel()
        form.shop = "  "
        form.outcome = .order
        #expect(!form.canSave)
        form.shop = "  Market  "
        #expect(form.canSave)
        let saved = form.submit { _ in throw CocoaError(.fileWriteOutOfSpace) }
        #expect(!saved)
        #expect(form.saveFailed)
        #expect(form.shop == "  Market  ")
        let retried = form.submit { visit in
            #expect(visit.shop == "Market")
        }
        #expect(retried)
        #expect(!form.saveFailed)
    }

    @Test func dailyListCountsPendingAcrossDays() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let store = VisitStore(file: file)
        let model = VisitsViewModel(store: store)
        let today = Visit(shop: "Market", outcome: .order, note: "")
        try store.add(Visit(date: .distantPast, shop: "Bakery", outcome: .closed, note: ""))
        try store.add(today)
        #expect(model.visits(on: today.date).map(\.id) == [today.id])
        #expect(model.pendingCount == 2)
    }
}
