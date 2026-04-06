import Foundation

struct ParticipantSquareChance: Identifiable, Hashable {
    let square: BoardSquare
    let rowDigit: Int
    let columnDigit: Int
    let rowTeamName: String
    let columnTeamName: String
    let probability: Double

    var id: UUID { square.id }

    var formattedProbability: String {
        probability.formatted(.number.precision(.fractionLength(1))) + "%"
    }

    var watchText: String {
        "\(rowTeamName) ends in \(rowDigit), \(columnTeamName) ends in \(columnDigit)"
    }
}

struct ParticipantOddsSummary: Identifiable, Hashable {
    let participant: Participant
    let gameTitle: String
    let gameSport: GameSport
    let squareChances: [ParticipantSquareChance]

    var id: UUID { participant.id }

    var combinedProbability: Double {
        squareChances.reduce(0) { $0 + $1.probability }
    }

    var formattedCombinedProbability: String {
        combinedProbability.formatted(.number.precision(.fractionLength(1))) + "%"
    }

    var topWatchTargets: String {
        squareChances
            .prefix(3)
            .map(\.watchText)
            .joined(separator: " | ")
    }

    var notificationPreview: String {
        """
        \(participant.name), \(gameTitle) is locked.
        Watch: \(topWatchTargets)
        Estimated \(gameSport.oddsDescription) win odds: \(formattedCombinedProbability)
        No board changes are possible.
        """
    }
}

struct HistoricalOddsCalculator {
    func probability(rowDigit: Int, columnDigit: Int, sport: GameSport) -> Double {
        let digitWeights = sport.scoreDigitWeights
        let rowWeight = digitWeights[rowDigit, default: 0]
        let columnWeight = digitWeights[columnDigit, default: 0]
        return rowWeight * columnWeight / 100
    }

    func summaries(for game: SquaresGame) -> [ParticipantOddsSummary] {
        guard let configuration = game.boardConfiguration else {
            return []
        }

        return game.validatedParticipants.compactMap { participant in
            let chances = game.assignedSquares(for: participant.id).compactMap { square -> ParticipantSquareChance? in
                guard configuration.rowDigits.indices.contains(square.row),
                      configuration.columnDigits.indices.contains(square.column) else {
                    return nil
                }

                let rowDigit = configuration.rowDigits[square.row]
                let columnDigit = configuration.columnDigits[square.column]

                return ParticipantSquareChance(
                    square: square,
                    rowDigit: rowDigit,
                    columnDigit: columnDigit,
                    rowTeamName: configuration.rowTeamName,
                    columnTeamName: configuration.columnTeamName,
                    probability: probability(
                        rowDigit: rowDigit,
                        columnDigit: columnDigit,
                        sport: game.sport
                    )
                )
            }
            .sorted { $0.probability > $1.probability }

            guard !chances.isEmpty else {
                return nil
            }

            return ParticipantOddsSummary(
                participant: participant,
                gameTitle: game.title,
                gameSport: game.sport,
                squareChances: chances
            )
        }
        .sorted { $0.combinedProbability > $1.combinedProbability }
    }
}
