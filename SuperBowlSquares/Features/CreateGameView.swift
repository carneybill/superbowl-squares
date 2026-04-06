import SwiftUI

struct CreateGameView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss

    @State private var draft = CreateGameDraft()

    private var currencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    TextField("Game name", text: $draft.title)
                    Picker("Sport", selection: $draft.sport) {
                        ForEach(GameSport.allCases) { sport in
                            Text(sport.rawValue).tag(sport)
                        }
                    }
                    TextField("Owner name", text: $draft.ownerName)
                    TextField("Owner phone", text: $draft.ownerPhoneNumber)
                        .keyboardType(.phonePad)

                    Text("Each game has exactly one owner record. That owner is the game controller for lockdown and board finalization.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Teams") {
                    TextField("Team one", text: $draft.teamOneName)
                    TextField("Team two", text: $draft.teamTwoName)
                }

                Section("Timing") {
                    DatePicker(
                        draft.sport.startLabel,
                        selection: $draft.gameDate,
                        in: Date.now...,
                        displayedComponents: [.date, .hourAndMinute]
                    )

                    DatePicker(
                        "Latest owner lock",
                        selection: $draft.closesAt,
                        in: Date.now...draft.gameDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )

                    Stepper(
                        value: $draft.lockdownDurationMinutes,
                        in: 1...120
                    ) {
                        Text("Lockdown countdown: \(draft.lockdownDurationMinutes) min")
                    }

                    Text("When the board fills, it freezes and starts this countdown before the team/number randomization runs. The owner can also start the countdown early before game time.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Pricing") {
                    TextField(
                        "Square price",
                        value: $draft.squarePrice,
                        format: .currency(code: currencyCode)
                    )
                    .keyboardType(.decimalPad)

                    Text("Payout checkpoints update automatically for the selected sport.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Payouts") {
                    PayoutBreakdownView(payout: draft.payout)

                    Text(draft.payout.summaryText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Notes") {
                    TextField("Notes for players", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("New Game")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Create") {
                        appModel.createGame(from: draft)
                        dismiss()
                    }
                    .disabled(!draft.isValid)
                }
            }
            .onChange(of: draft.gameDate) { _, _ in
                draft.alignCloseDate()
            }
        }
    }
}
