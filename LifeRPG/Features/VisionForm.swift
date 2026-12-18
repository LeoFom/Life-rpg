import SwiftUI
import SwiftData

struct VisionForm: View {
    let profile: LocalProfile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var isEditing: Bool

    init(profile: LocalProfile) {
        self.profile = profile
        _text = State(initialValue: profile.visionText)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("path.visionPrompt").foregroundStyle(LifeTheme.textSecondary)
                    TextEditor(text: $text)
                        .scrollContentBackground(.hidden)
                        .focused($isEditing)
                        .frame(minHeight: 180)
                        .padding(12)
                        .background(LifeTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                        .contentShape(Rectangle())
                }
                .padding(16)
                .frame(maxWidth: LifeLayout.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("path.editVision")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { isEditing = false }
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
            try LocalStore(context: context).saveVision(text, for: profile)
            dismiss()
        } catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
