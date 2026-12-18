import SwiftUI
import SwiftData

struct HomeView: View {
    let profile: LocalProfile
    let showQuests: () -> Void
    let showPath: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.timeZone) private var timeZone
    @Query private var quests: [Quest]
    @Query private var occurrences: [QuestOccurrence]
    @Query private var goals: [Goal]
    @Query private var milestones: [Milestone]
    @Query private var events: [RewardEvent]
    @State private var showingNewQuest = false
    @State private var notice: String?
    @State private var errorText = ""
    @State private var showError = false
    @State private var todayKey = LocalDay.key(for: .now, in: .current)

    private var wallet: Wallet { Wallet(events: events) }
    private var progress: LevelProgress {
        LevelCurve.progress(totalXP: wallet.totalXP, summitConfirmed: profile.summitConfirmedAt != nil)
    }
    private var priorities: [TodayQuest] {
        let singles = quests.filter { !$0.isCompleted }.map { TodayQuest.oneOff($0) }
        let repeating = occurrences.filter { $0.localDay == todayKey && !$0.isCompleted }
            .map { TodayQuest.recurring($0) }
        return Array((singles + repeating).sorted { a, b in
            if a.priority != b.priority { return a.priority > b.priority }
            return a.sortDate < b.sortDate
        }.prefix(3))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroCard
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("home.priorities").font(.title3.bold())
                        Spacer()
                        Button(action: showQuests) {
                            Text("home.allQuests")
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .foregroundStyle(LifeTheme.accent)
                    }
                    if priorities.isEmpty {
                        LifeCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("home.noQuests")
                                    .foregroundStyle(LifeTheme.textSecondary)
                                Button { showingNewQuest = true } label: {
                                    Text("quest.add")
                                        .frame(minHeight: 44)
                                        .contentShape(Rectangle())
                                }
                                .foregroundStyle(LifeTheme.accent)
                            }
                        }
                    } else {
                        ForEach(priorities) { item in
                            switch item {
                            case .oneOff(let quest):
                                QuestRow(quest: quest) { complete(quest) }
                            case .recurring(let occurrence):
                                RecurringQuestRow(occurrence: occurrence) { complete(occurrence) }
                            }
                        }
                    }
                }
                if let goal = goals.first(where: { !$0.isArchived }) {
                    let goalProgress = GoalProgress(goalID: goal.id, milestones: milestones)
                    Button(action: showPath) {
                        LifeCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("home.activeGoal")
                                    .font(.footnote)
                                    .foregroundStyle(LifeTheme.textSecondary)
                                Text(goal.title).font(.headline)
                                if !goal.outcome.isEmpty {
                                    Text(goal.outcome).font(.subheadline)
                                        .foregroundStyle(LifeTheme.textSecondary)
                                }
                                if goalProgress.total > 0 {
                                    ProgressView(value: goalProgress.fraction)
                                        .tint(LifeTheme.accent)
                                        .accessibilityLabel(Text("path.goalProgress"))
                                        .accessibilityValue("\(goalProgress.completed) / \(goalProgress.total)")
                                    Text("\(goalProgress.completed) / \(goalProgress.total)")
                                        .font(.footnote.monospacedDigit())
                                        .foregroundStyle(LifeTheme.textSecondary)
                                }
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                PrimaryAction(title: "quest.add") { showingNewQuest = true }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("tab.home")
        .task(id: scenePhase) { @MainActor in
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                refreshRecurring()
                try? await Task.sleep(for: .seconds(60))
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

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.name).font(.title2.bold())
                    Text(LocalizedStringKey(LevelCurve.rankKey(for: progress.level)))
                        .foregroundStyle(LifeTheme.textSecondary)
                }
                Spacer()
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(LifeTheme.accent)
                    .accessibilityHidden(true)
            }
            HStack(alignment: .firstTextBaseline) {
                Text("LVL \(progress.level)")
                    .font(.system(size: 38, weight: .bold, design: .rounded).monospacedDigit())
                Spacer()
                Text("\(wallet.gold) Gold")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(LifeTheme.gold)
            }
            ProgressView(value: progress.fraction)
                .tint(LifeTheme.accent)
                .accessibilityLabel(Text("home.xpProgress"))
                .accessibilityValue("\(progress.currentXP) / \(progress.requiredXP) EXP")
            if progress.readyForSummit {
                Text("home.readyForSummit").foregroundStyle(LifeTheme.gold)
            } else {
                Text("\(progress.currentXP) / \(progress.requiredXP) EXP")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(LifeTheme.textSecondary)
            }
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Color(red: 23/255, green: 37/255, blue: 41/255), LifeTheme.surface],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    @MainActor
    private func complete(_ quest: Quest) {
        do {
            if let grant = try LocalStore(context: context).completeQuest(quest) {
                notice = "+\(grant.xp) EXP · +\(grant.gold) Gold"
                if grant.wasCapped { notice = "\(notice ?? "") · \(String(localized: "quest.dailyCap"))" }
            }
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }

    @MainActor
    private func complete(_ occurrence: QuestOccurrence) {
        do {
            if let grant = try LocalStore(context: context).completeOccurrence(occurrence, zone: timeZone) {
                notice = "+\(grant.xp) EXP · +\(grant.gold) Gold"
                if grant.wasCapped { notice = "\(notice ?? "") · \(String(localized: "quest.dailyCap"))" }
            }
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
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
