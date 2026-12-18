import Foundation
import SwiftData

enum LifeSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [LocalProfile.self, VisionRevision.self, Goal.self, Quest.self, RewardEvent.self]
    }
}

enum LifeMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [LifeSchemaV1.self, LifeSchemaV2.self, LifeSchemaV3.self]
    }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: LifeSchemaV1.self, toVersion: LifeSchemaV2.self),
         .lightweight(fromVersion: LifeSchemaV2.self, toVersion: LifeSchemaV3.self)]
    }
}

@Model
final class LocalProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var visionText: String
    var onboardingStep: Int
    var onboardingFinished: Bool
    var summitConfirmedAt: Date?
    var createdAt: Date

    init(id: UUID = UUID(), name: String, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.visionText = ""
        self.onboardingStep = 2
        self.onboardingFinished = false
        self.summitConfirmedAt = nil
        self.createdAt = createdAt
    }
}

@Model
final class VisionRevision {
    @Attribute(.unique) var id: UUID
    var profileID: UUID
    var text: String
    var changedAt: Date

    init(profileID: UUID, text: String, changedAt: Date = .now) {
        self.id = UUID()
        self.profileID = profileID
        self.text = text
        self.changedAt = changedAt
    }
}

@Model
final class Goal {
    @Attribute(.unique) var id: UUID
    var title: String
    var motivation: String
    var outcome: String
    var createdAt: Date
    var isArchived: Bool

    init(title: String, motivation: String = "", outcome: String = "", createdAt: Date = .now) {
        self.id = UUID()
        self.title = title
        self.motivation = motivation
        self.outcome = outcome
        self.createdAt = createdAt
        self.isArchived = false
    }
}

enum QuestDifficulty: String, CaseIterable, Identifiable {
    case easy, normal, hard
    var id: String { rawValue }
    var titleKey: String { "difficulty.\(rawValue)" }
}

@Model
final class Quest {
    @Attribute(.unique) var id: UUID
    var title: String
    var detailText: String
    var difficultyRaw: String
    var priority: Int
    var createdAt: Date
    var dueAt: Date?
    var completedAt: Date?
    var isCompleted: Bool
    var completionNumber: Int
    var lastRewardKey: String?

    var difficulty: QuestDifficulty { QuestDifficulty(rawValue: difficultyRaw) ?? .normal }

    init(title: String, detailText: String = "", difficulty: QuestDifficulty = .normal, priority: Int = 0, dueAt: Date? = nil) {
        self.id = UUID()
        self.title = title
        self.detailText = detailText
        self.difficultyRaw = difficulty.rawValue
        self.priority = priority
        self.createdAt = .now
        self.dueAt = dueAt
        self.completedAt = nil
        self.isCompleted = false
        self.completionNumber = 0
        self.lastRewardKey = nil
    }
}

@Model
final class RewardEvent {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var sourceKey: String
    var kind: String
    var occurredAt: Date
    var localDay: String
    var timeZoneID: String
    var ruleVersion: Int
    var xpDelta: Int
    var goldDelta: Int
    var questID: UUID?

    init(sourceKey: String, kind: String, occurredAt: Date, localDay: String, timeZoneID: String, ruleVersion: Int, xpDelta: Int, goldDelta: Int, questID: UUID? = nil) {
        self.id = UUID()
        self.sourceKey = sourceKey
        self.kind = kind
        self.occurredAt = occurredAt
        self.localDay = localDay
        self.timeZoneID = timeZoneID
        self.ruleVersion = ruleVersion
        self.xpDelta = xpDelta
        self.goldDelta = goldDelta
        self.questID = questID
    }
}
