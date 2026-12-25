import Observation

@MainActor
@Observable
final class TodayVisitsViewModel {
    var selectedOutcome: Outcome?

    func visits(in store: VisitStore) -> [Visit] {
        guard let selectedOutcome else { return store.today }
        return store.today.filter { $0.outcome == selectedOutcome }
    }
}
