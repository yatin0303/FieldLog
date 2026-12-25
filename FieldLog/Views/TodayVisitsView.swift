import SwiftUI

struct TodayVisitsView: View {
    let logVisit: () -> Void
    @Environment(VisitStore.self) private var store
    @State private var model = TodayVisitsViewModel()

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if store.today.isEmpty {
                    VStack(spacing: 12) {
                        Storefront().frame(width: 170)
                        Text("No visits yet").font(.title2.bold())
                        Text("Visits you log today will appear here.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Button("Log a visit", systemImage: "plus", action: logVisit)
                            .buttonStyle(.borderedProminent)
                            .padding(.top, 6)
                    }
                    .padding(.top, 60).frame(maxWidth: .infinity)
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            filter("All", outcome: nil)
                            filter("Orders", outcome: .order)
                            filter("Follow-ups", outcome: .followUp)
                            filter("Closed", outcome: .closed)
                            filter("Not interested", outcome: .declined)
                        }
                    }
                    .scrollIndicators(.hidden)
                    let visits = model.visits(in: store)
                    if visits.isEmpty {
                        ContentUnavailableView {
                            Label("No matching visits", systemImage: "line.3.horizontal.decrease.circle")
                        } actions: {
                            Button("Show all visits") { model.selectedOutcome = nil }
                        }
                    }
                    ForEach(visits) { visit in
                        VisitCard(visit: visit)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Color.paper)
        .navigationTitle("Today's Visits")
        .onChange(of: Calendar.current.startOfDay(for: store.day)) { model.selectedOutcome = nil }
        .refreshable { store.refresh() }
    }

    private func filter(_ name: String, outcome: Outcome?) -> some View {
        let selected = model.selectedOutcome == outcome
        let count = outcome.map { option in store.today.filter { $0.outcome == option }.count } ?? store.today.count
        return Button {
            model.selectedOutcome = outcome
        } label: {
            HStack(spacing: 6) {
                Text(name)
                Text(count, format: .number).monospacedDigit().opacity(0.8)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? Color.surface : Color.ink)
            .padding(.horizontal, 14).frame(minHeight: 44)
            .background(selected ? Color.lagoonTint : Color.surface, in: .capsule)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct VisitCard: View {
    let visit: Visit
    @Environment(SyncCoordinator.self) private var sync
    @State private var showingPhoto = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            thumbnail
            VStack(alignment: .leading, spacing: 6) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(visit.shopName).font(.headline)
                        Spacer(minLength: 8)
                        timestamp
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(visit.shopName).font(.headline)
                        timestamp
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        outcome
                        Spacer(minLength: 8)
                        syncLabel
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        outcome
                        syncLabel
                    }
                }
                if !visit.note.isEmpty {
                    Text(visit.note)
                        .font(.footnote)
                        .foregroundStyle(Color.fieldHint)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color.ink)
        .padding(14)
        .panel(cornerRadius: 22)
    }

    private var timestamp: some View {
        Text(visit.createdAt, style: .time)
            .font(.footnote)
            .foregroundStyle(Color.fieldHint)
    }

    private var outcome: some View {
        Label(visit.outcome.rawValue, systemImage: visit.outcome.icon)
            .foregroundStyle(visit.outcome.tint)
            .font(.subheadline.weight(.medium))
    }

    @ViewBuilder
    private var syncLabel: some View {
        let status = sync.status(of: visit)
        Group {
            switch status {
            case .synced:
                Label(status.rawValue, systemImage: status.icon)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(Color.fieldHint)
            case .pending:
                Label("Pending sync", systemImage: status.icon)
                    .foregroundStyle(Outcome.followUp.tint)
            case .syncing:
                Label(status.rawValue, systemImage: status.icon)
                    .foregroundStyle(Color.lagoonTint)
            case .failed:
                Label("Sync failed", systemImage: status.icon)
                    .foregroundStyle(Color.warning)
            }
        }
        .font(.caption.weight(.medium))
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let data = visit.photo, let image = UIImage(data: data) {
            Button {
                showingPhoto = true
            } label: {
                Image(uiImage: image)
                    .resizable().scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(.rect(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("View photo of \(visit.shopName)")
            .sheet(isPresented: $showingPhoto) {
                NavigationStack {
                    Image(uiImage: image)
                        .resizable().scaledToFit()
                        .accessibilityLabel("Shopfront of \(visit.shopName)")
                        .navigationTitle(visit.shopName)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            Button("Done") { showingPhoto = false }
                        }
                }
            }
        } else {
            Image(systemName: "photo")
                .font(.title2)
                .foregroundStyle(Color.fieldHint)
                .frame(width: 72, height: 72)
                .background(Color.lagoonTint.opacity(0.08), in: .rect(cornerRadius: 14))
                .accessibilityLabel("No shopfront photo")
        }
    }
}
