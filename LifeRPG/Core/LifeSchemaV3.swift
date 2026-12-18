import SwiftData

enum LifeSchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(3, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [LocalProfile.self, VisionRevision.self, Goal.self, Quest.self, RewardEvent.self,
         QuestTemplate.self, QuestOccurrence.self, Milestone.self]
    }
}
