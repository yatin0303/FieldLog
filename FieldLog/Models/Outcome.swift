enum Outcome: String, Codable, CaseIterable {
    case order = "Order placed"
    case followUp = "Follow-up"
    case declined = "Not interested"
    case closed = "Shop closed"

    var icon: String {
        switch self {
        case .order: "bag.fill"
        case .followUp: "clock.arrow.circlepath"
        case .declined: "minus.circle.fill"
        case .closed: "lock.fill"
        }
    }
}
