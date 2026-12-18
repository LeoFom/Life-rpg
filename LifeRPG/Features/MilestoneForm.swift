import SwiftUI
import SwiftData

struct MilestoneForm: View {
    let goal: Goal
    let milestone: Milestone?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var titleFocused: Bool

    init(goal: Goal, milestone: Milestone? = nil) {
        self.goal = goal
        self.milestone = milestone
        _title = State(initialValue: milestone?.title ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("path.milestoneTitle", text: $title)
                    .focused($titleFocused)
                    .submitLabel(.done)
                    .onSubmit { titleFocused = false }
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(LocalizedStringKey(milestone == nil ? "path.addMilestone" : "path.editMilestone"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { titleFocused = false }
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
            if let milestone { try store.updateMilestone(milestone, title: title) }
            else { try store.createMilestone(for: goal, title: title) }
            dismiss()
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
