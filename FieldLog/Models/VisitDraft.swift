import Foundation

struct VisitDraft: Equatable {
    var shopName = ""
    var outcome: Outcome?
    var note = ""
    var photo: Data?

    var trimmedName: String {
        shopName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool { !trimmedName.isEmpty && outcome != nil }
}
