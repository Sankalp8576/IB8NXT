import Foundation

enum Outcome: String, Codable, CaseIterable {
    case order, followUp, closed, declined

    var title: LocalizedStringResource {
        switch self {
        case .order: "Order placed"
        case .followUp: "Follow up"
        case .closed: "Shop closed"
        case .declined: "Not interested"
        }
    }
}

struct Visit: Identifiable, Codable {
    var id = UUID()
    var date = Date()
    let shop: String
    let outcome: Outcome
    let note: String
    var photo: Data?
    var synced = false
}
