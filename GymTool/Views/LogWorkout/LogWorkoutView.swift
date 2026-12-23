import SwiftUI

struct LogWorkoutView: View {
    /// Held in `@State` so the instance survives re-renders. SwiftUI re-invokes
    /// the sheet / navigationDestination closure that built this view, and a
    /// fresh view model on each pass would wipe whatever the screen had.
    @State private var viewModel: any LogWorkoutViewModelProtocol

    init(viewModel: any LogWorkoutViewModelProtocol) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            Section(viewModel.exercisesSectionTitle) {
                ForEach(viewModel.exercises) { exercise in
                    Button {
                        viewModel.didSelectExercise(id: exercise.exerciseId)
                    } label: {
                        ExerciseRow(
                            name: exercise.name,
                            details: viewModel.progressText(for: exercise),
                            isComplete: viewModel.isLogged(exercise),
                            performedOrder: viewModel.performedOrder(for: exercise)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Section(viewModel.notesSectionTitle) {
                TextField(
                    viewModel.notesPlaceholder,
                    text: .action(viewModel.notes, viewModel.didUpdateNotes),
                    axis: .vertical
                )
                .lineLimit(3...8)

                Toggle(
                    viewModel.finishedTitle,
                    isOn: .action(viewModel.isFinished, viewModel.didUpdateFinished)
                )
                .tint(Theme.secondaryAccent)
            }

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(Theme.destructive)
                }
            }

            Section {
                Button(viewModel.discardButtonTitle, role: .destructive) {
                    viewModel.didTapDiscard()
                }
                .frame(maxWidth: .infinity)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Close") { viewModel.didTapClose() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Submit") { viewModel.didTapSubmit() }
                    .disabled(!viewModel.canSubmit)
                    .fontWeight(.semibold)
            }
        }
        .alert(
            viewModel.pendingExit?.title ?? "",
            isPresented: .presented(viewModel.pendingExit != nil, onDismiss: viewModel.didCancelExit),
            presenting: viewModel.pendingExit
        ) { exit in
            TextField(
                viewModel.passcodePlaceholder,
                text: .action(viewModel.passcode, viewModel.didUpdatePasscode)
            )
            .keyboardType(.numberPad)
            Button(exit.buttonTitle, role: .destructive) { viewModel.didConfirmExit(exit) }
                .disabled(!viewModel.isPasscodeCorrect)
            Button("Cancel", role: .cancel) { viewModel.didCancelExit() }
        } message: { exit in
            Text(viewModel.exitMessage(for: exit))
        }
        .onAppear { viewModel.onAppear() }
    }
}
