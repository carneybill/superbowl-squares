import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    private let userDefaults: UserDefaults
    private let storageKey = "superbowl-squares.games.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    var games: [SquaresGame]

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601

        if let data = userDefaults.data(forKey: storageKey),
           let decodedGames = try? decoder.decode([SquaresGame].self, from: data),
           !decodedGames.isEmpty {
            games = decodedGames.sorted { $0.gameDate < $1.gameDate }
        } else {
            games = SampleData.initialGames.sorted { $0.gameDate < $1.gameDate }
            save()
        }

        advanceCountdownsIfNeeded(referenceDate: .now)
    }

    var sortedGames: [SquaresGame] {
        games.sorted { $0.gameDate < $1.gameDate }
    }

    func game(id: UUID) -> SquaresGame? {
        games.first { $0.id == id }
    }

    func createGame(from draft: CreateGameDraft) {
        var adjustedDraft = draft
        adjustedDraft.alignCloseDate()

        let game = SquaresGame(
            title: adjustedDraft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            sport: adjustedDraft.sport,
            owner: adjustedDraft.owner,
            teamOneName: adjustedDraft.teamOneName.trimmingCharacters(in: .whitespacesAndNewlines),
            teamTwoName: adjustedDraft.teamTwoName.trimmingCharacters(in: .whitespacesAndNewlines),
            gameDate: adjustedDraft.gameDate,
            closesAt: adjustedDraft.closesAt,
            lockdownDurationMinutes: adjustedDraft.lockdownDurationMinutes,
            squarePrice: adjustedDraft.squarePrice,
            payout: adjustedDraft.payout,
            notes: adjustedDraft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        games.append(game)
        commitChanges()
    }

    func addParticipant(to gameID: UUID, draft: ParticipantDraft) {
        mutateGame(id: gameID) { game in
            game.addParticipant(
                Participant(
                    name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
                    phoneNumber: draft.phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                    status: draft.status
                )
            )
        }
    }

    func updateParticipantStatus(
        in gameID: UUID,
        participantID: UUID,
        status: ParticipantStatus
    ) {
        mutateGame(id: gameID) { game in
            game.updateParticipantStatus(participantID: participantID, status: status)
        }
    }

    func toggleSquare(
        in gameID: UUID,
        row: Int,
        column: Int,
        participantID: UUID?
    ) {
        mutateGame(id: gameID) { game in
            game.toggleSquare(row: row, column: column, participantID: participantID, referenceDate: .now)
        }
    }

    func startLockdown(_ gameID: UUID) {
        mutateGame(id: gameID) { game in
            game.startLockdown(referenceDate: .now)
        }
    }

    func advanceCountdownsIfNeeded(referenceDate: Date = .now) {
        var hasChanges = false

        for index in games.indices {
            guard games[index].countdownHasExpired(referenceDate: referenceDate) else {
                continue
            }

            var generator = SystemRandomNumberGenerator()
            games[index].finalize(using: &generator, referenceDate: referenceDate)
            hasChanges = true
        }

        if hasChanges {
            commitChanges()
        }
    }

    private func mutateGame(id: UUID, mutation: (inout SquaresGame) -> Void) {
        guard let index = games.firstIndex(where: { $0.id == id }) else {
            return
        }

        mutation(&games[index])
        commitChanges()
    }

    private func commitChanges() {
        games.sort { $0.gameDate < $1.gameDate }
        save()
    }

    private func save() {
        guard let data = try? encoder.encode(games) else {
            return
        }

        userDefaults.set(data, forKey: storageKey)
    }
}
