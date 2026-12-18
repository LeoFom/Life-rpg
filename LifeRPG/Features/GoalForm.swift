import SwiftUI
import SwiftData

struct GoalForm: View {
    private enum Field: Hashable { case title, motivation, outcome }

    let goal: Goal?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var motivation: String
    @State private var outcome: String
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var focusedField: Field?

    init(goal: Goal? = nil) {
        self.goal = goal
        _title = State(initialValue: goal?.title ?? "")
        _motivation = State(initialValue: goal?.motivation ?? "")
        _outcome = State(initialValue: goal?.outcome ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("path.goalTitle", text: $title)
                    .focused($focusedField, equals: .title)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .motivation }
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                TextField("path.motivation", text: $motivation, axis: .vertical)
                    .focused($focusedField, equals: .motivation)
                    .lineLimit(2...5)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                TextField("path.outcome", text: $outcome, axis: .vertical)
                    .focused($focusedField, equals: .outcome)
                    .lineLimit(2...5)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(LocalizedStringKey(goal == nil ? "path.addGoal" : "path.editGoal"))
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

    @MainActor
    private func save() {
        do {
            let store = LocalStore(context: context)
            if let goal {
                try store.updateGoal(goal, title: title, motivation: motivation, outcome: outcome)
            } else {
                try store.createGoal(title: title, motivation: motivation, outcome: outcome)
            }
            dismiss()
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
