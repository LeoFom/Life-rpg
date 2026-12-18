import SwiftUI
import SwiftData

struct QuestRow: View {
    let quest: Quest
    let onToggle: @MainActor () -> Void

    var body: some View {
        Button {
            onToggle()
        } label: {
            LifeCard {
                HStack(spacing: 12) {
                    Image(systemName: quest.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 28))
                        .foregroundStyle(LifeTheme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title).font(.headline)
                        if !quest.detailText.isEmpty {
                            Text(quest.detailText)
                                .font(.subheadline)
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                        if let due = quest.dueAt {
                            Text(due, style: .date)
                                .font(.caption)
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 4)
                    Text("+\(RewardPolicyV1.questXP(quest.difficulty))")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(LifeTheme.accent)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(quest.title) + Text(", ") + Text(LocalizedStringKey(quest.isCompleted ? "quest.undo" : "quest.complete")))
    }
}

struct QuestsView: View {
    @Environment(\.modelContext) private var context
    @Query private var quests: [Quest]
    @State private var showingNewQuest = false
    @State private var errorText = ""
    @State private var showError = false
    @State private var notice: String?

    private var open: [Quest] { quests.filter { !$0.isCompleted }.sorted { $0.createdAt > $1.createdAt } }
    private var done: [Quest] { quests.filter { $0.isCompleted }.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if quests.isEmpty {
                    LifeCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("quest.empty").foregroundStyle(LifeTheme.textSecondary)
                            Button { showingNewQuest = true } label: {
                                Text("quest.add")
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .foregroundStyle(LifeTheme.accent)
                        }
                    }
                } else {
                    if !open.isEmpty {
                        Text("quest.open").font(.title3.bold())
                        ForEach(open) { quest in QuestRow(quest: quest) { toggle(quest) } }
                    }
                    if !done.isEmpty {
                        Text("quest.completed").font(.title3.bold())
                        ForEach(done) { quest in QuestRow(quest: quest) { toggle(quest) } }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("tab.quests")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("quest.add", systemImage: "plus") { showingNewQuest = true }
            }
        }
        .sheet(isPresented: $showingNewQuest) { QuestForm() }
        .alert("common.error", isPresented: $showError) {
            Button("common.ok", role: .cancel) { }
        } message: { Text(errorText) }
        .overlay(alignment: .top) {
            if let notice {
                Text(notice)
                    .font(.subheadline.bold().monospacedDigit())
                    .padding(12)
                    .background(LifeTheme.surfaceRaised, in: Capsule())
                    .padding(.top, 8)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .lifeScreen()
    }

    @MainActor
    private func toggle(_ quest: Quest) {
        do {
            let store = LocalStore(context: context)
            if quest.isCompleted { try store.undoQuest(quest) }
            else if let grant = try store.completeQuest(quest) {
                notice = "+\(grant.xp) EXP · +\(grant.gold) Gold"
                if grant.wasCapped { notice = "\(notice ?? "") · \(String(localized: "quest.dailyCap"))" }
            }
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}

struct QuestForm: View {
    private enum Field: Hashable { case title, detail }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var detail = ""
    @State private var difficulty: QuestDifficulty = .normal
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var focusedField: Field?

    var body: some View {
        NavigationStack {
            Form {
                TextField("quest.title", text: $title)
                    .focused($focusedField, equals: .title)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .detail }
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                TextField("quest.detail", text: $detail, axis: .vertical)
                    .focused($focusedField, equals: .detail)
                    .lineLimit(2...5)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                Picker("quest.difficulty", selection: $difficulty) {
                    ForEach(QuestDifficulty.allCases) { option in
                        Text(LocalizedStringKey(option.titleKey)).tag(option)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("quest.new")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { focusedField = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save") {
                        do {
                            try LocalStore(context: context).createQuest(title: title, detail: detail, difficulty: difficulty)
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
