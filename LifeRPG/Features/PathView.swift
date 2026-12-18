import SwiftUI
import SwiftData

struct PathView: View {
    let profile: LocalProfile
    @Query private var goals: [Goal]
    @Query private var revisions: [VisionRevision]
    @State private var showingVision = false
    @State private var showingGoal = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Button { showingVision = true } label: {
                    LifeCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("path.summit", systemImage: "mountain.2.fill")
                                .font(.title3.bold())
                                .foregroundStyle(LifeTheme.gold)
                            if profile.visionText.isEmpty {
                                Text("path.noVision")
                                    .foregroundStyle(LifeTheme.textSecondary)
                            } else {
                                Text(profile.visionText)
                                    .foregroundStyle(LifeTheme.textPrimary)
                            }
                            Text("path.editVision")
                                .font(.subheadline)
                                .foregroundStyle(LifeTheme.accent)
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("path.goals").font(.title3.bold())
                        Spacer()
                        Button { showingGoal = true } label: {
                            Text("path.addGoal")
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .foregroundStyle(LifeTheme.accent)
                    }
                    let active = goals.filter { !$0.isArchived }.sorted { $0.createdAt < $1.createdAt }
                    if active.isEmpty {
                        LifeCard {
                            Text("path.noGoals")
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                    } else {
                        ForEach(active) { goal in
                            LifeCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(goal.title).font(.headline)
                                    if !goal.motivation.isEmpty {
                                        Text(goal.motivation).foregroundStyle(LifeTheme.textSecondary)
                                    }
                                    if !goal.outcome.isEmpty {
                                        Text(goal.outcome).font(.subheadline)
                                            .foregroundStyle(LifeTheme.textSecondary)
                                    }
                                }
                            }
                        }
                    }
                }
                if !revisions.isEmpty {
                    (Text("path.revisions") + Text(" \(revisions.count)"))
                        .font(.footnote)
                        .foregroundStyle(LifeTheme.textSecondary)
                }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("tab.path")
        .sheet(isPresented: $showingVision) { VisionForm(profile: profile) }
        .sheet(isPresented: $showingGoal) { GoalForm() }
        .lifeScreen()
    }
}

private struct VisionForm: View {
    let profile: LocalProfile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var isEditing: Bool

    init(profile: LocalProfile) {
        self.profile = profile
        _text = State(initialValue: profile.visionText)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("path.visionPrompt").foregroundStyle(LifeTheme.textSecondary)
                    TextEditor(text: $text)
                        .scrollContentBackground(.hidden)
                        .focused($isEditing)
                        .frame(minHeight: 180)
                        .padding(12)
                        .background(LifeTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                        .contentShape(Rectangle())
                }
                .padding(16)
                .frame(maxWidth: LifeLayout.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("path.editVision")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { isEditing = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save") {
                        do {
                            try LocalStore(context: context).saveVision(text, for: profile)
                            dismiss()
                        } catch {
                            errorText = error.localizedDescription
                            showError = true
                        }
                    }
                }
            }
        }
        .alert("common.error", isPresented: $showError) {
            Button("common.ok", role: .cancel) { }
        } message: { Text(errorText) }
        .lifeScreen()
    }
}

private struct GoalForm: View {
    private enum Field: Hashable { case title, motivation, outcome }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var motivation = ""
    @State private var outcome = ""
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var focusedField: Field?

    var body: some View {
        NavigationStack {
            Form {
                TextField("path.goalTitle", text: $title)
                    .focused($focusedField, equals: .title)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .motivation }
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                TextField("path.motivation", text: $motivation, axis: .vertical)
                    .focused($focusedField, equals: .motivation)
                    .lineLimit(2...5)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                TextField("path.outcome", text: $outcome, axis: .vertical)
                    .focused($focusedField, equals: .outcome)
                    .lineLimit(2...5)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("path.addGoal")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { focusedField = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save") {
                        do {
                            try LocalStore(context: context).createGoal(title: title, motivation: motivation, outcome: outcome)
                            dismiss()
                        } catch {
                            errorText = error.localizedDescription
                            showError = true
                        }
                    }
                }
            }
        }
        .alert("common.error", isPresented: $showError) {
            Button("common.ok", role: .cancel) { }
        } message: { Text(errorText) }
        .lifeScreen()
    }
}
