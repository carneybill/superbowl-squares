import SwiftUI

struct CreateGameView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss

    @State private var draft = CreateGameDraft()

    private var currencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    private var payoutDefaultSummary: String {
        draft.sport.defaultPayoutStructure.summaryText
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

                Section("Matchup") {
                    TextField("First team name", text: $draft.teamOneName)
                    TextField("Second team name", text: $draft.teamTwoName)

                    if draft.hasNamedTeams {
                        Text("Matchup: \(draft.matchupText)")
                            .font(.subheadline.weight(.semibold))
                    }

                    Text("The owner identifies the two teams here. When the board locks, the app randomizes which team lands on rows and which lands on columns.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
                        "Cost per square",
                        value: $draft.squarePrice,
                        format: .currency(code: currencyCode)
                    )
                    .keyboardType(.decimalPad)

                    Text("The owner sets the cost per square for this game.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Payouts") {
                    ForEach(Array(draft.payout.checkpoints.indices), id: \.self) { index in
                        Stepper(value: payoutPercentageBinding(for: index), in: 0...100) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(draft.payout.checkpoints[index].title)

                                Text("\(draft.payout.checkpoints[index].percentage)%")
                                    .font(.footnote.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    HStack {
                        Text("Total")
                            .fontWeight(.semibold)

                        Spacer()

                        Text("\(draft.payout.totalPercentage)%")
                            .font(.body.monospacedDigit().weight(.semibold))
                            .foregroundStyle(draft.payout.isValid ? .green : .red)
                    }

                    if !draft.payout.isValid {
                        Text("Payout percentages must add up to 100% before you can create the game.")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    Button("Reset to \(draft.sport.rawValue) Defaults") {
                        draft.resetPayoutToSportDefault()
                    }

                    Text("\(draft.sport.rawValue) starts with \(payoutDefaultSummary). The owner can change these percentages as long as the total stays at 100%.")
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
            .onChange(of: draft.sport) { _, _ in
                draft.resetPayoutToSportDefault()
            }
        }
    }

    private func payoutPercentageBinding(for index: Int) -> Binding<Int> {
        Binding(
            get: {
                draft.payout.checkpoints[index].percentage
            },
            set: { newValue in
                draft.payout.checkpoints[index].percentage = min(100, max(0, newValue))
            }
        )
    }
}
