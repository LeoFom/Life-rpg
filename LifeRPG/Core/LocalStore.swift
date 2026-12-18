import Foundation
import SwiftData

enum StoreFailure: LocalizedError {
    case emptyName
    case emptyTitle
    case missingProfile
    case missingReward
    case emptyWeekdays
    case invalidRepeatRule

    var errorDescription: String? {
        switch self {
        case .emptyName: "Enter a hero name."
        case .emptyTitle: "Enter a title."
        case .missingProfile: "The local profile is unavailable."
        case .missingReward: "The original reward could not be found."
        case .emptyWeekdays: String(localized: "quest.chooseDays")
        case .invalidRepeatRule: String(localized: "quest.invalidSchedule")
        }
    }
}

struct RewardGrant {
    let xp: Int
    let gold: Int
    let wasCapped: Bool
}

@MainActor
struct LocalStore {
    let context: ModelContext

    private func commit(_ work: () throws -> Void) throws {
        do { try context.transaction(block: work) }
        catch {
            context.rollback()
            throw error
        }
    }

    func createProfile(name: String) throws {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyName }
        guard try context.fetch(FetchDescriptor<LocalProfile>()).isEmpty else { return }
        try commit { context.insert(LocalProfile(name: clean)) }
    }

    func saveVision(_ text: String, for profile: LocalProfile) throws {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        try commit {
            if clean != profile.visionText {
                profile.visionText = clean
                if !clean.isEmpty {
                    context.insert(VisionRevision(profileID: profile.id, text: clean))
                }
            }
            profile.onboardingStep = max(profile.onboardingStep, 3)
        }
    }

    func advancePastFirstQuest(profile: LocalProfile) throws {
        try commit { profile.onboardingStep = max(profile.onboardingStep, 4) }
    }

    func saveFirstQuest(_ title: String, for profile: LocalProfile) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        try commit {
            if !clean.isEmpty {
                context.insert(Quest(title: clean))
            }
            profile.onboardingStep = max(profile.onboardingStep, 4)
        }
    }

    func finishOnboarding(profile: LocalProfile) throws {
        guard !profile.onboardingFinished else { return }
        let key = "onboarding:\(profile.id.uuidString)"
        let now = Date()
        let zone = TimeZone.current
        try commit {
            let events = try context.fetch(FetchDescriptor<RewardEvent>())
            if !events.contains(where: { $0.sourceKey == key }) {
                context.insert(RewardEvent(sourceKey: key, kind: "onboarding", occurredAt: now,
                    localDay: LocalDay.key(for: now, in: zone), timeZoneID: zone.identifier,
                    ruleVersion: RewardPolicyV1.version, xpDelta: 50, goldDelta: 5))
            }
            profile.onboardingFinished = true
            profile.onboardingStep = 5
        }
    }

    func createQuest(title: String, detail: String = "", difficulty: QuestDifficulty = .normal,
                     priority: Int = 0, dueAt: Date? = nil) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        try commit {
            context.insert(Quest(title: clean, detailText: detail.trimmingCharacters(in: .whitespacesAndNewlines),
                                 difficulty: difficulty, priority: priority, dueAt: dueAt))
        }
    }

    func completeQuest(_ quest: Quest, now: Date = .now, zone: TimeZone = .current) throws -> RewardGrant? {
        guard !quest.isCompleted else { return nil }
        let day = LocalDay.key(for: now, in: zone)
        let sourceKey = "quest:\(quest.id.uuidString):\(quest.completionNumber + 1)"
        let events = try context.fetch(FetchDescriptor<RewardEvent>())
        if events.contains(where: { $0.sourceKey == sourceKey }) { return nil }
        let used = events.filter { $0.localDay == day && ($0.kind == "quest" || $0.kind == "questUndo") }
            .reduce(0) { $0 + $1.xpDelta }
        let base = RewardPolicyV1.questXP(quest.difficulty)
        let award = min(base, max(0, RewardPolicyV1.dailyQuestCap - used))
        let gold = RewardPolicyV1.gold(forAwardedXP: award)
        try commit {
            quest.isCompleted = true
            quest.completedAt = now
            quest.completionNumber += 1
            quest.lastRewardKey = sourceKey
            context.insert(RewardEvent(sourceKey: sourceKey, kind: "quest", occurredAt: now,
                localDay: day, timeZoneID: zone.identifier, ruleVersion: RewardPolicyV1.version,
                xpDelta: award, goldDelta: gold, questID: quest.id))
        }
        return RewardGrant(xp: award, gold: gold, wasCapped: award < base)
    }

    func undoQuest(_ quest: Quest, now: Date = .now) throws {
        guard quest.isCompleted, let sourceKey = quest.lastRewardKey else { return }
        let events = try context.fetch(FetchDescriptor<RewardEvent>())
        guard let original = events.first(where: { $0.sourceKey == sourceKey }) else { throw StoreFailure.missingReward }
        let undoKey = "undo:\(sourceKey)"
        try commit {
            if !events.contains(where: { $0.sourceKey == undoKey }) {
                context.insert(RewardEvent(sourceKey: undoKey, kind: "questUndo", occurredAt: now,
                    localDay: original.localDay, timeZoneID: original.timeZoneID,
                    ruleVersion: original.ruleVersion, xpDelta: -original.xpDelta,
                    goldDelta: -original.goldDelta, questID: quest.id))
            }
            quest.isCompleted = false
            quest.completedAt = nil
            quest.lastRewardKey = nil
        }
    }

    func createRecurringTemplate(title: String, detail: String, difficulty: QuestDifficulty,
                                 repeatRule: QuestRepeatRule, weekdays: Set<Int>,
                                 now: Date = .now, zone: TimeZone = .current) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        guard repeatRule != .once else { throw StoreFailure.invalidRepeatRule }
        guard repeatRule != .weekdays || !weekdays.isEmpty else { throw StoreFailure.emptyWeekdays }
        let day = LocalDay.key(for: now, in: zone)
        let template = QuestTemplate(title: clean,
            detailText: detail.trimmingCharacters(in: .whitespacesAndNewlines),
            difficulty: difficulty, priority: 0, repeatRule: repeatRule,
            weekdaysMask: RecurringQuestSchedule.mask(for: weekdays), startLocalDay: day, now: now)
        try commit {
            context.insert(template)
            if RecurringQuestSchedule.matches(template, on: now, in: zone) {
                context.insert(QuestOccurrence(template: template, localDay: day,
                    timeZoneID: zone.identifier, now: now))
            }
        }
    }

    func updateRecurringTemplate(_ template: QuestTemplate, title: String, detail: String,
                                 difficulty: QuestDifficulty, repeatRule: QuestRepeatRule,
                                 weekdays: Set<Int>, now: Date = .now) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        guard repeatRule != .once else { throw StoreFailure.invalidRepeatRule }
        guard repeatRule != .weekdays || !weekdays.isEmpty else { throw StoreFailure.emptyWeekdays }
        try commit {
            template.title = clean
            template.detailText = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            template.difficultyRaw = difficulty.rawValue
            template.repeatRuleRaw = repeatRule.rawValue
            template.weekdaysMask = RecurringQuestSchedule.mask(for: weekdays)
            template.updatedAt = now
        }
    }

    func archiveRecurringTemplate(_ template: QuestTemplate, now: Date = .now) throws {
        try commit {
            template.isArchived = true
            template.updatedAt = now
        }
    }

    func ensureOccurrences(on date: Date = .now, zone: TimeZone = .current) throws {
        let day = LocalDay.key(for: date, in: zone)
        let templates = try context.fetch(FetchDescriptor<QuestTemplate>())
        let existing = try context.fetch(FetchDescriptor<QuestOccurrence>())
        let keys = Set(existing.map(\.occurrenceKey))
        let due = templates.filter {
            RecurringQuestSchedule.matches($0, on: date, in: zone)
                && !keys.contains("repeat:\($0.id.uuidString):\(day)")
        }
        guard !due.isEmpty else { return }
        try commit {
            for template in due {
                context.insert(QuestOccurrence(template: template, localDay: day,
                    timeZoneID: zone.identifier, now: date))
            }
        }
    }

    func completeOccurrence(_ occurrence: QuestOccurrence, now: Date = .now,
                            zone: TimeZone = .current) throws -> RewardGrant? {
        guard !occurrence.isCompleted else { return nil }
        let sourceKey = "occurrence:\(occurrence.id.uuidString):\(occurrence.completionNumber + 1)"
        let events = try context.fetch(FetchDescriptor<RewardEvent>())
        guard !events.contains(where: { $0.sourceKey == sourceKey }) else { return nil }
        let day = LocalDay.key(for: now, in: zone)
        let used = events.filter { $0.localDay == day && ($0.kind == "quest" || $0.kind == "questUndo") }
            .reduce(0) { $0 + $1.xpDelta }
        let base = RewardPolicyV1.questXP(occurrence.difficulty)
        let award = min(base, max(0, RewardPolicyV1.dailyQuestCap - used))
        let gold = RewardPolicyV1.gold(forAwardedXP: award)
        try commit {
            occurrence.isCompleted = true
            occurrence.completedAt = now
            occurrence.completionNumber += 1
            occurrence.lastRewardKey = sourceKey
            context.insert(RewardEvent(sourceKey: sourceKey, kind: "quest", occurredAt: now,
                localDay: day, timeZoneID: zone.identifier, ruleVersion: RewardPolicyV1.version,
                xpDelta: award, goldDelta: gold, questID: occurrence.id))
        }
        return RewardGrant(xp: award, gold: gold, wasCapped: award < base)
    }

    func undoOccurrence(_ occurrence: QuestOccurrence, now: Date = .now) throws {
        guard occurrence.isCompleted, let sourceKey = occurrence.lastRewardKey else { return }
        let events = try context.fetch(FetchDescriptor<RewardEvent>())
        guard let original = events.first(where: { $0.sourceKey == sourceKey }) else {
            throw StoreFailure.missingReward
        }
        let undoKey = "undo:\(sourceKey)"
        try commit {
            if !events.contains(where: { $0.sourceKey == undoKey }) {
                context.insert(RewardEvent(sourceKey: undoKey, kind: "questUndo", occurredAt: now,
                    localDay: original.localDay, timeZoneID: original.timeZoneID,
                    ruleVersion: original.ruleVersion, xpDelta: -original.xpDelta,
                    goldDelta: -original.goldDelta, questID: occurrence.id))
            }
            occurrence.isCompleted = false
            occurrence.completedAt = nil
            occurrence.lastRewardKey = nil
        }
    }

    func createGoal(title: String, motivation: String, outcome: String) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        try commit { context.insert(Goal(title: clean, motivation: motivation, outcome: outcome)) }
    }

    func updateGoal(_ goal: Goal, title: String, motivation: String, outcome: String) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        try commit {
            goal.title = clean
            goal.motivation = motivation.trimmingCharacters(in: .whitespacesAndNewlines)
            goal.outcome = outcome.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    func archiveGoal(_ goal: Goal) throws {
        try commit { goal.isArchived = true }
    }

    func restoreGoal(_ goal: Goal) throws {
        try commit { goal.isArchived = false }
    }

    func createMilestone(for goal: Goal, title: String, now: Date = .now) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        try commit { context.insert(Milestone(goalID: goal.id, title: clean, now: now)) }
    }

    func updateMilestone(_ milestone: Milestone, title: String, now: Date = .now) throws {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw StoreFailure.emptyTitle }
        try commit {
            milestone.title = clean
            milestone.updatedAt = now
        }
    }

    func toggleMilestone(_ milestone: Milestone, now: Date = .now) throws {
        guard !milestone.isArchived else { return }
        try commit {
            milestone.isCompleted.toggle()
            milestone.completedAt = milestone.isCompleted ? now : nil
            milestone.updatedAt = now
        }
    }

    func archiveMilestone(_ milestone: Milestone, now: Date = .now) throws {
        try commit {
            milestone.isArchived = true
            milestone.updatedAt = now
        }
    }

    func restoreMilestone(_ milestone: Milestone, now: Date = .now) throws {
        try commit {
            milestone.isArchived = false
            milestone.updatedAt = now
        }
    }
}
