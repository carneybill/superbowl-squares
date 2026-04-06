import MessageUI
import SwiftUI

struct GameDetailView: View {
    @Environment(AppModel.self) private var appModel

    let gameID: UUID

    @State private var selectedParticipantID: UUID?
    @State private var showingAddParticipant = false
    @State private var showingLockdownComposer = false
    @State private var currentTime = Date.now

    private let oddsCalculator = HistoricalOddsCalculator()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            AppBackground()

            if let game = appModel.game(id: gameID) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        summaryCard(for: game)

                        if game.isEditable {
                            assignmentCard(for: game)
                        }

                        messagingCard(for: game)
                        participantsCard(for: game)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Board")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.white)

                            SquaresBoardView(game: game, selectedParticipantID: selectedParticipantID) { row, column in
                                appModel.toggleSquare(
                                    in: gameID,
                                    row: row,
                                    column: column,
                                    participantID: selectedParticipantID
                                )
                            }
                        }

                        if game.status == .locked {
                            participantUpdatesCard(for: game)
                        }
                    }
                    .padding(20)
                }
                .navigationTitle(game.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Add Player") {
                            showingAddParticipant = true
                        }
                        .disabled(!game.isEditable)
                    }
                }
                .sheet(isPresented: $showingAddParticipant) {
                    AddParticipantView(gameID: gameID)
                }
                .sheet(isPresented: $showingLockdownComposer) {
                    if let refreshedGame = appModel.game(id: gameID) {
                        TextMessageComposerView(
                            recipients: refreshedGame.participantPhoneNumbers,
                            messageBody: refreshedGame.lockdownMessageText(referenceDate: currentTime)
                        )
                    }
                }
                .onAppear {
                    currentTime = .now
                    appModel.advanceCountdownsIfNeeded(referenceDate: currentTime)
                    syncSelectedParticipant(with: game)
                }
                .onReceive(ticker) { date in
                    currentTime = date
                    appModel.advanceCountdownsIfNeeded(referenceDate: date)
                }
                .onChange(of: game.participants.map(\.id)) { _, _ in
                    syncSelectedParticipant(with: game)
                }
                .onChange(of: game.status) { oldStatus, newStatus in
                    guard oldStatus != .countdown, newStatus == .countdown else {
                        return
                    }

                    guard MFMessageComposeViewController.canSendText(),
                          !game.participantPhoneNumbers.isEmpty else {
                        return
                    }

                    showingLockdownComposer = true
                }
            } else {
                ContentUnavailableView("Game missing", systemImage: "exclamationmark.triangle")
            }
        }
    }

    private func summaryCard(for game: SquaresGame) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(game.teamOneName) vs \(game.teamTwoName)")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)

                    HStack(spacing: 8) {
                        SportBadge(title: game.sport.rawValue)
                        StatusBadge(title: "Owner", tint: .blue)
                    }

                    Text(game.owner.displayName)
                        .foregroundStyle(.white.opacity(0.82))

                    Text(game.owner.phoneNumber)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.62))
                }

                Spacer()

                StatusBadge(
                    title: game.status.rawValue,
                    tint: statusTint(for: game.status)
                )
            }

            HStack(spacing: 12) {
                MetricChip(label: "Filled", value: "\(game.filledSquareCount)")
                MetricChip(label: "Open", value: "\(game.openSquareCount)")
                MetricChip(label: "Pot", value: game.totalPot.formatted(.currency(code: "USD")))
            }

            HStack(spacing: 12) {
                MetricChip(label: game.sport.startLabel, value: game.gameDate.formatted(date: .abbreviated, time: .omitted))
                MetricChip(label: "Latest Lock", value: game.closesAt.formatted(date: .abbreviated, time: .shortened))
                MetricChip(label: "Validated", value: "\(game.validatedParticipants.count)")
            }

            Text("Cost per square: \(game.squarePrice.formatted(.currency(code: "USD")))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.82))

            PayoutBreakdownView(payout: game.payout)

            switch game.status {
            case .open:
                Text("The board stays editable until the owner starts lockdown or the 100th square is claimed. Once lockdown begins, the board freezes and no edits are allowed.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))

                Button {
                    appModel.startLockdown(gameID)
                } label: {
                    Label("Start Lockdown Countdown", systemImage: "lock.shield.fill")
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(!game.canStartLockdown)

            case .countdown:
                VStack(alignment: .leading, spacing: 8) {
                    Text("The board is frozen. Randomization will run at \(game.scheduledLockDate.formatted(date: .abbreviated, time: .shortened)).")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.82))

                    Text("Countdown remaining: \(game.formattedCountdown(referenceDate: currentTime))")
                        .font(.title3.monospacedDigit().weight(.bold))
                        .foregroundStyle(.yellow)
                }

                TextMessageButton(
                    recipients: game.participantPhoneNumbers,
                    messageBody: game.lockdownMessageText(referenceDate: currentTime)
                ) {
                    Label("Text Lockdown Countdown", systemImage: "message.fill")
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)

            case .locked:
                Text("This board is locked. Team placement and digits are final, and no one can change squares, roster state, or board settings anymore.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.82))
            }
        }
        .appCardStyle()
    }

    private func assignmentCard(for game: SquaresGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Square Assignment")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)

            if game.participants.isEmpty {
                Text("Add at least one participant before assigning squares.")
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                Picker("Current participant", selection: participantSelectionBinding(for: game)) {
                    Text("Clear mode").tag(Optional<UUID>.none)

                    ForEach(game.participants) { participant in
                        Text("\(participant.name) • \(participant.status.rawValue)")
                            .tag(Optional(participant.id))
                    }
                }
                .pickerStyle(.menu)
                .tint(.white)

                Text("Tap an empty square to assign it. If the last open square is claimed, lockdown starts immediately and the board freezes.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .appCardStyle()
    }

    private func messagingCard(for game: SquaresGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(cardTitle(for: game.status))
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)

            switch game.status {
            case .open:
                Text(game.inviteURL.absoluteString)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.white.opacity(0.72))

                HStack(spacing: 10) {
                    TextMessageButton(
                        recipients: game.participantPhoneNumbers,
                        messageBody: game.shareInviteText
                    ) {
                        Label("Text Invite Link", systemImage: "message.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)

                    ShareLink(item: game.shareInviteText) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                }

            case .countdown:
                Text("Every participant should receive the same lockdown countdown so they know the board is frozen and when randomization will happen.")
                    .foregroundStyle(.white.opacity(0.78))

                TextMessageButton(
                    recipients: game.participantPhoneNumbers,
                    messageBody: game.lockdownMessageText(referenceDate: currentTime)
                ) {
                    Label("Resend Countdown", systemImage: "timer")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)

            case .locked:
                Text("The board is finalized. Use the validated-player section below to send each participant the score endings they should watch.")
                    .foregroundStyle(.white.opacity(0.78))

                ShareLink(item: game.lockedBoardMessageText) {
                    Label("Share Lock Notice", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }
        }
        .appCardStyle()
    }

    private func participantsCard(for game: SquaresGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Participants")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)

                Spacer()

                if game.isEditable {
                    Button {
                        showingAddParticipant = true
                    } label: {
                        Label("Add", systemImage: "plus")
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                } else {
                    Text("Roster locked")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }

            if game.participants.isEmpty {
                Text("No participants yet.")
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                ForEach(game.participants) { participant in
                    ParticipantRow(
                        participant: participant,
                        squareCount: game.assignedSquares(for: participant.id).count,
                        messageBody: participantMessage(for: participant, in: game),
                        isEditable: game.isEditable
                    ) { newStatus in
                        appModel.updateParticipantStatus(
                            in: gameID,
                            participantID: participant.id,
                            status: newStatus
                        )
                    }
                }
            }
        }
        .appCardStyle()
    }

    private func participantUpdatesCard(for game: SquaresGame) -> some View {
        let summaries = oddsCalculator.summaries(for: game)

        return VStack(alignment: .leading, spacing: 12) {
            Text("Validated Player Updates")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)

            Text("The percentage below is a weighted \(game.sport.rawValue.lowercased()) score-ending estimate. It is intentionally heuristic until the app is backed by a real historical dataset.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.72))

            if summaries.isEmpty {
                Text("No validated participants have assigned squares yet.")
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                ForEach(summaries) { summary in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(summary.participant.name)
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(.white)

                                Text("Estimated win chance: \(summary.formattedCombinedProbability)")
                                    .foregroundStyle(.white.opacity(0.8))
                            }

                            Spacer()

                            TextMessageButton(
                                recipients: [summary.participant.phoneNumber],
                                messageBody: summary.notificationPreview
                            ) {
                                Label("Text Update", systemImage: "message")
                            }
                            .buttonStyle(.bordered)
                            .tint(.white)
                        }

                        ForEach(summary.squareChances) { chance in
                            HStack {
                                Text(chance.watchText)
                                    .foregroundStyle(.white.opacity(0.85))

                                Spacer()

                                Text(chance.formattedProbability)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.yellow)
                            }
                        }
                    }
                    .padding(14)
                    .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
        .appCardStyle()
    }

    private func participantSelectionBinding(for game: SquaresGame) -> Binding<UUID?> {
        Binding(
            get: {
                if let selectedParticipantID,
                   game.participants.contains(where: { $0.id == selectedParticipantID }) {
                    return selectedParticipantID
                }

                return game.participants.first?.id
            },
            set: { newValue in
                selectedParticipantID = newValue
            }
        )
    }

    private func syncSelectedParticipant(with game: SquaresGame) {
        if let selectedParticipantID,
           game.participants.contains(where: { $0.id == selectedParticipantID }) {
            return
        }

        selectedParticipantID = game.participants.first?.id
    }

    private func participantMessage(for participant: Participant, in game: SquaresGame) -> String {
        switch game.status {
        case .open:
            return personalizedInvite(for: participant, in: game)
        case .countdown:
            return """
            Hi \(participant.name),

            \(game.lockdownMessageText(referenceDate: currentTime))
            """
        case .locked:
            if let summary = oddsCalculator.summaries(for: game).first(where: { $0.participant.id == participant.id }) {
                return summary.notificationPreview
            }

            return """
            Hi \(participant.name),

            \(game.lockedBoardMessageText)
            """
        }
    }

    private func personalizedInvite(for participant: Participant, in game: SquaresGame) -> String {
        """
        Hi \(participant.name),

        \(game.owner.displayName) invited you to "\(game.title)" for \(game.matchupText).
        Sport: \(game.sport.rawValue)
        Owner: \(game.ownerDisplayText)
        Cost per square: \(game.squarePrice.formatted(.currency(code: "USD")))
        Payouts: \(game.payoutSummaryText)
        If the board fills, a \(game.lockdownDurationMinutes)-minute lockdown countdown starts before numbers are randomized.
        Latest owner lock: \(game.closesAt.formatted(date: .abbreviated, time: .shortened))
        Join here: \(game.inviteURL.absoluteString)
        """
    }

    private func cardTitle(for status: GameStatus) -> String {
        switch status {
        case .open:
            return "Invites"
        case .countdown:
            return "Lockdown Broadcast"
        case .locked:
            return "Board Locked"
        }
    }

    private func statusTint(for status: GameStatus) -> Color {
        switch status {
        case .open:
            return .yellow
        case .countdown:
            return .orange
        case .locked:
            return .green
        }
    }
}

private struct ParticipantRow: View {
    let participant: Participant
    let squareCount: Int
    let messageBody: String
    let isEditable: Bool
    let onStatusChange: (ParticipantStatus) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(participant.name)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)

                    Text(participant.phoneNumber)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                }

                Spacer()

                StatusBadge(
                    title: participant.status.rawValue,
                    tint: participant.status == .validated ? .green : .yellow
                )
            }

            HStack(spacing: 10) {
                Text("\(squareCount) squares")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.82))

                Spacer()

                if isEditable {
                    Button(participant.status == .validated ? "Mark Invited" : "Validate") {
                        onStatusChange(participant.status == .validated ? .invited : .validated)
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                } else {
                    Text("Frozen")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.65))
                }

                TextMessageButton(
                    recipients: [participant.phoneNumber],
                    messageBody: messageBody
                ) {
                    Label("Text", systemImage: "message")
                }
                .buttonStyle(.borderedProminent)
                .tint(participant.status == .validated ? .green : .blue)
            }
        }
        .padding(14)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct AddParticipantView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss

    let gameID: UUID

    @State private var draft = ParticipantDraft()

    var body: some View {
        NavigationStack {
            Form {
                Section("Participant") {
                    TextField("Name", text: $draft.name)
                    TextField("Phone number", text: $draft.phoneNumber)
                        .keyboardType(.phonePad)
                }

                Section("Status") {
                    Picker("Status", selection: $draft.status) {
                        ForEach(ParticipantStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Add Participant")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        appModel.addParticipant(to: gameID, draft: draft)
                        dismiss()
                    }
                    .disabled(!draft.isValid)
                }
            }
        }
    }
}
