import SwiftData

enum LifeSchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [LocalProfile.self, VisionRevision.self, Goal.self, Quest.self, RewardEvent.self,
         QuestTemplate.self, QuestOccurrence.self]
    }
}
