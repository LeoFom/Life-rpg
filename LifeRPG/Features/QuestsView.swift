import SwiftUI
import SwiftData

struct QuestsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.timeZone) private var timeZone
    @Query private var quests: [Quest]
    @Query private var templates: [QuestTemplate]
    @Query private var occurrences: [QuestOccurrence]
    @State private var showingNewQuest = false
    @State private var editingTemplate: QuestTemplate?
    @State private var todayKey = LocalDay.key(for: .now, in: .current)
    @State private var errorText = ""
    @State private var showError = false
    @State private var notice: String?

    private var open: [Quest] {
        quests.filter { !$0.isCompleted }.sorted { $0.createdAt > $1.createdAt }
    }

    private var done: [Quest] {
        quests.filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    private var today: [QuestOccurrence] {
        occurrences.filter { $0.localDay == todayKey && !$0.isCompleted }
            .sorted { $0.priority > $1.priority }
    }

    private var earlier: [QuestOccurrence] {
        occurrences.filter { $0.localDay < todayKey && !$0.isCompleted }
            .sorted { $0.localDay > $1.localDay }
    }

    private var completedRepeats: [QuestOccurrence] {
        occurrences.filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    private var activeSchedules: [QuestTemplate] {
        templates.filter { !$0.isArchived }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if quests.isEmpty && occurrences.isEmpty && activeSchedules.isEmpty {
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
                }

                if !today.isEmpty {
                    Text("quest.todayRepeats").font(.title3.bold())
                    ForEach(today) { occurrence in
                        RecurringQuestRow(occurrence: occurrence) { toggle(occurrence) }
                    }
                }
                if !open.isEmpty {
                    Text("quest.open").font(.title3.bold())
                    ForEach(open) { quest in
                        QuestRow(quest: quest) { toggle(quest) }
                    }
                }
                if !activeSchedules.isEmpty {
                    Text("quest.schedules").font(.title3.bold())
                    ForEach(activeSchedules) { template in
                        Button { editingTemplate = template } label: {
                            LifeCard {
                                HStack(spacing: 12) {
                                    Image(systemName: "repeat")
                                        .foregroundStyle(LifeTheme.accent)
                                        .frame(minWidth: 44, minHeight: 44)
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(template.title).font(.headline)
                                        Text(LocalizedStringKey(template.repeatRule.titleKey))
                                            .font(.subheadline)
                                            .foregroundStyle(LifeTheme.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(LifeTheme.textSecondary)
                                        .accessibilityHidden(true)
                                }
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(template.title) + Text(", ") + Text("quest.editSchedule"))
                    }
                }
                if !earlier.isEmpty {
                    Text("quest.earlier").font(.title3.bold())
                    ForEach(earlier) { occurrence in
                        RecurringQuestRow(occurrence: occurrence, showDate: true) { toggle(occurrence) }
                    }
                }
                if !done.isEmpty || !completedRepeats.isEmpty {
                    Text("quest.completed").font(.title3.bold())
                    ForEach(done) { quest in QuestRow(quest: quest) { toggle(quest) } }
                    ForEach(completedRepeats) { occurrence in
                        RecurringQuestRow(occurrence: occurrence, showDate: true) { toggle(occurrence) }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("tab.quests")
        .task(id: scenePhase) { @MainActor in
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                refreshRecurring()
                try? await Task.sleep(for: .seconds(60))
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("quest.add", systemImage: "plus") { showingNewQuest = true }
            }
        }
        .sheet(isPresented: $showingNewQuest) { QuestForm() }
        .sheet(item: $editingTemplate) { QuestForm(template: $0) }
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
            else if let grant = try store.completeQuest(quest, zone: timeZone) { show(grant) }
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }

    @MainActor
    private func toggle(_ occurrence: QuestOccurrence) {
        do {
            let store = LocalStore(context: context)
            if occurrence.isCompleted { try store.undoOccurrence(occurrence) }
            else if let grant = try store.completeOccurrence(occurrence, zone: timeZone) { show(grant) }
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }

    @MainActor
    private func show(_ grant: RewardGrant) {
        notice = "+\(grant.xp) EXP · +\(grant.gold) Gold"
        if grant.wasCapped { notice = "\(notice ?? "") · \(String(localized: "quest.dailyCap"))" }
    }

    @MainActor
    private func refreshRecurring() {
        do {
            let now = Date.now
            try LocalStore(context: context).ensureOccurrences(on: now, zone: timeZone)
            todayKey = LocalDay.key(for: now, in: timeZone)
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
