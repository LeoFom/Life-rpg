import Foundation
import SwiftData

@Model
final class QuestTemplate {
    @Attribute(.unique) var id: UUID
    var title: String
    var detailText: String
    var difficultyRaw: String
    var priority: Int
    var repeatRuleRaw: String
    var weekdaysMask: Int
    var startLocalDay: String
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    var difficulty: QuestDifficulty { QuestDifficulty(rawValue: difficultyRaw) ?? .normal }
    var repeatRule: QuestRepeatRule { QuestRepeatRule(rawValue: repeatRuleRaw) ?? .daily }

    init(title: String, detailText: String, difficulty: QuestDifficulty, priority: Int,
         repeatRule: QuestRepeatRule, weekdaysMask: Int, startLocalDay: String, now: Date) {
        self.id = UUID()
        self.title = title
        self.detailText = detailText
        self.difficultyRaw = difficulty.rawValue
        self.priority = priority
        self.repeatRuleRaw = repeatRule.rawValue
        self.weekdaysMask = weekdaysMask
        self.startLocalDay = startLocalDay
        self.isArchived = false
        self.createdAt = now
        self.updatedAt = now
    }
}
