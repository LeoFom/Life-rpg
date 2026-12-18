enum QuestRepeatRule: String, CaseIterable, Identifiable {
    case once
    case daily
    case weekdays

    var id: String { rawValue }
    var titleKey: String { "quest.repeat.\(rawValue)" }
}
