import SwiftUI
import SwiftData

struct QuestForm: View {
    private enum Field: Hashable { case title, detail }

    let template: QuestTemplate?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.timeZone) private var timeZone
    @State private var title: String
    @State private var detail: String
    @State private var difficulty: QuestDifficulty
    @State private var repeatRule: QuestRepeatRule
    @State private var selectedDays: Set<Int>
    @State private var errorText = ""
    @State private var showError = false
    @State private var confirmingStop = false
    @FocusState private var focusedField: Field?

    init(template: QuestTemplate? = nil) {
        self.template = template
        _title = State(initialValue: template?.title ?? "")
        _detail = State(initialValue: template?.detailText ?? "")
        _difficulty = State(initialValue: template?.difficulty ?? .normal)
        _repeatRule = State(initialValue: template?.repeatRule ?? .once)
        _selectedDays = State(initialValue: template.map {
            RecurringQuestSchedule.days(from: $0.weekdaysMask)
        } ?? RecurringQuestSchedule.defaultWeekdays)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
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

                Section {
                    Picker("quest.repeatRule", selection: $repeatRule) {
                        ForEach(QuestRepeatRule.allCases.filter { template == nil || $0 != .once }) { rule in
                            Text(LocalizedStringKey(rule.titleKey)).tag(rule)
                        }
                    }
                    if repeatRule == .weekdays {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72))], spacing: 8) {
                            ForEach(RecurringQuestSchedule.orderedWeekdays, id: \.self) { day in
                                Button { toggleDay(day) } label: {
                                    HStack(spacing: 4) {
                                        Text(LocalizedStringKey(RecurringQuestSchedule.weekdayKey(day)))
                                        if selectedDays.contains(day) {
                                            Image(systemName: "checkmark").accessibilityHidden(true)
                                        }
                                    }
                                    .font(.subheadline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(selectedDays.contains(day) ? LifeTheme.onAccent : LifeTheme.textPrimary)
                                    .background(selectedDays.contains(day) ? LifeTheme.accent : LifeTheme.surfaceRaised,
                                        in: RoundedRectangle(cornerRadius: 8))
                                    .contentShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(selectedDays.contains(day) ? .isSelected : [])
                            }
                        }
                    }
                } footer: {
                    if template != nil { Text("quest.futureOnly") }
                }

                if template != nil {
                    Section {
                        Button("quest.stopRepeating", role: .destructive) { confirmingStop = true }
                            .confirmationDialog("quest.stopRepeatingPrompt", isPresented: $confirmingStop) {
                                Button("quest.stopRepeating", role: .destructive, action: stopRepeating)
                            }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(LocalizedStringKey(template == nil ? "quest.new" : "quest.editSchedule"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { focusedField = nil }
                }
                ToolbarItem(placement: .confirmationAction) { Button("common.save", action: save) }
            }
        }
        .alert("common.error", isPresented: $showError) {
            Button("common.ok", role: .cancel) { }
        } message: { Text(errorText) }
        .lifeScreen()
    }

    private func toggleDay(_ day: Int) {
        if selectedDays.contains(day) { selectedDays.remove(day) }
        else { selectedDays.insert(day) }
    }

    @MainActor
    private func save() {
        do {
            let store = LocalStore(context: context)
            if let template {
                try store.updateRecurringTemplate(template, title: title, detail: detail,
                    difficulty: difficulty, repeatRule: repeatRule, weekdays: selectedDays)
            } else if repeatRule == .once {
                try store.createQuest(title: title, detail: detail, difficulty: difficulty)
            } else {
                try store.createRecurringTemplate(title: title, detail: detail,
                    difficulty: difficulty, repeatRule: repeatRule, weekdays: selectedDays,
                    zone: timeZone)
            }
            dismiss()
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }

    @MainActor
    private func stopRepeating() {
        guard let template else { return }
        do {
            try LocalStore(context: context).archiveRecurringTemplate(template)
            dismiss()
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
