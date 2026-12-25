import SwiftUI

struct HomeView: View {
    @Environment(VisitStore.self) private var store
    @Environment(SyncCoordinator.self) private var sync
    @State private var model = HomeViewModel()
    @State private var confirmingDiscard = false
    @State private var showSaved = false
    @FocusState private var editing: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(store.day, format: .dateTime.weekday(.wide).day().month(.wide))
                        .font(.title3.bold())
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    if model.hasChanges {
                        Button("Discard") { confirmingDiscard = true }
                            .font(.subheadline)
                            .disabled(model.loadingPhoto)
                            .confirmationDialog("Discard this visit?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
                                Button("Discard draft", role: .destructive, action: model.discardDraft)
                            }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Shop name \(Text("*").foregroundStyle(Color.warning))")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityLabel("Shop name, required")
                    TextField("Shop name", text: $model.draft.shopName,
                              prompt: Text("Enter shop name").foregroundStyle(Color.fieldHint))
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done).focused($editing)
                        .padding(13).panel()
                }
                OutcomePicker(outcome: $model.draft.outcome)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Note").font(.subheadline.weight(.semibold))
                    TextField("Note", text: $model.draft.note,
                              prompt: Text("Add a note about the visit").foregroundStyle(Color.fieldHint), axis: .vertical)
                        .lineLimit(2...5).focused($editing)
                        .padding(13).panel()
                }
                ShopPhotoPicker(model: model)
                Button("Save visit", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!model.canSave)
                    .accessibilityHint(model.canSave ? "Log this visit" : "Enter a shop name and choose an outcome.")
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 20).padding(.vertical, 10)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background(Color.paper)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { editing = false }
            }
        }
        .overlay(alignment: .bottom) {
            if showSaved {
                Label("Visit saved successfully", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).padding().foregroundStyle(Color.paper)
                    .background(Color.ink, in: .capsule)
                    .padding(.bottom, 14)
                    .allowsHitTesting(false)
            }
        }
        .onDisappear { showSaved = false }
        .task(id: model.savedID) {
            guard model.savedID != nil, showSaved else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { showSaved = false }
        }
        .sensoryFeedback(.success, trigger: model.savedID)
        .alert("Visit details", isPresented: Binding(
            get: { model.error != nil },
            set: { if !$0 { model.error = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: { Text(model.error ?? "") }
    }

    private func save() {
        editing = false
        let previous = model.savedID
        model.save(in: store, sync: sync)
        showSaved = previous != model.savedID
        if showSaved { AccessibilityNotification.Announcement("Visit saved successfully").post() }
    }
}

private struct OutcomePicker: View {
    @Binding var outcome: Outcome?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Outcome \(Text("*").foregroundStyle(Color.warning))")
                .font(.subheadline.weight(.semibold))
                .accessibilityLabel("Outcome, required")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize >= .xxLarge ? 1 : 2), spacing: 10) {
                ForEach(Outcome.allCases, id: \.self) { option in
                    let selected = outcome == option
                    Button {
                        outcome = option
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: option.icon)
                                .font(.body.weight(.medium))
                                .foregroundStyle(option.tint)
                                .frame(width: 32, height: 32)
                                .background(option.tint.opacity(0.11), in: .circle)
                            Text(option.rawValue).font(.subheadline.weight(.medium))
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: 15)
                                .fill(Color.surface)
                                .fill(option.tint.opacity(selected ? 0.16 : 0.05))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 15)
                                .strokeBorder(selected ? option.tint : Color.line, lineWidth: selected ? 2 : 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }
}
