import Foundation

enum SampleData {
    static var initialGames: [SquaresGame] {
        [footballOpenGame, basketballOpenGame, hockeyCountdownGame, baseballLockedGame]
    }

    static var footballOpenGame: SquaresGame {
        var game = SquaresGame(
            title: "Office Football Pool",
            sport: .football,
            owner: sampleOwner,
            teamOneName: "Chiefs",
            teamTwoName: "Eagles",
            gameDate: Calendar.current.date(byAdding: .day, value: 20, to: .now) ?? .now,
            closesAt: Calendar.current.date(byAdding: .day, value: 19, to: .now) ?? .now,
            lockdownDurationMinutes: 10,
            squarePrice: 25,
            payout: GameSport.football.defaultPayoutStructure,
            notes: "Football starts with 1st quarter, 2nd quarter, 3rd quarter, and final score payout checkpoints."
        )

        let participants = [
            Participant(name: "Jordan Lee", phoneNumber: "(555) 010-0101", status: .validated),
            Participant(name: "Sam Carter", phoneNumber: "(555) 010-0102", status: .invited),
            Participant(name: "Avery Kim", phoneNumber: "(555) 010-0103", status: .validated)
        ]

        participants.forEach { game.addParticipant($0) }
        assignSampleSquares(
            [
                (0, 0, "Jordan Lee"),
                (0, 1, "Jordan Lee"),
                (1, 1, "Sam Carter"),
                (2, 7, "Avery Kim"),
                (6, 3, "Avery Kim"),
                (8, 8, "Jordan Lee")
            ],
            to: &game
        )

        return game
    }

    static var basketballOpenGame: SquaresGame {
        var game = SquaresGame(
            title: "Playoff Hoops Board",
            sport: .basketball,
            owner: sampleOwner,
            teamOneName: "Celtics",
            teamTwoName: "Lakers",
            gameDate: Calendar.current.date(byAdding: .day, value: 16, to: .now) ?? .now,
            closesAt: Calendar.current.date(byAdding: .day, value: 15, to: .now) ?? .now,
            lockdownDurationMinutes: 8,
            squarePrice: 15,
            payout: GameSport.basketball.defaultPayoutStructure,
            notes: "Basketball defaults weight later checkpoints a bit more."
        )

        let participants = [
            Participant(name: "Chris Nolan", phoneNumber: "(555) 010-0201", status: .validated),
            Participant(name: "Mia Torres", phoneNumber: "(555) 010-0202", status: .validated),
            Participant(name: "Nina Patel", phoneNumber: "(555) 010-0203", status: .invited)
        ]

        participants.forEach { game.addParticipant($0) }
        assignSampleSquares(
            [
                (0, 2, "Chris Nolan"),
                (0, 3, "Chris Nolan"),
                (4, 4, "Mia Torres"),
                (4, 5, "Nina Patel"),
                (5, 6, "Mia Torres"),
                (7, 1, "Chris Nolan")
            ],
            to: &game
        )

        return game
    }

    static var hockeyCountdownGame: SquaresGame {
        let lockdownStartedAt = Date.now.addingTimeInterval(-300)

        var game = SquaresGame(
            title: "Rinkside Squares",
            sport: .hockey,
            owner: sampleOwner,
            teamOneName: "Rangers",
            teamTwoName: "Bruins",
            gameDate: Calendar.current.date(byAdding: .day, value: 12, to: .now) ?? .now,
            closesAt: Calendar.current.date(byAdding: .day, value: 11, to: .now) ?? .now,
            lockdownDurationMinutes: 10,
            squarePrice: 10,
            payout: GameSport.hockey.defaultPayoutStructure,
            notes: "This hockey board is full and currently in lockdown."
        )

        let participants = [
            Participant(name: "Jordan Lee", phoneNumber: "(555) 010-2101", status: .validated),
            Participant(name: "Sam Carter", phoneNumber: "(555) 010-2102", status: .validated),
            Participant(name: "Avery Kim", phoneNumber: "(555) 010-2103", status: .validated),
            Participant(name: "Chris Nolan", phoneNumber: "(555) 010-2104", status: .validated),
            Participant(name: "Mia Torres", phoneNumber: "(555) 010-2105", status: .validated)
        ]

        participants.forEach { game.addParticipant($0) }

        for row in 0..<10 {
            for column in 0..<10 {
                let participant = game.participants[(row * 10 + column) % game.participants.count]
                game.toggleSquare(
                    row: row,
                    column: column,
                    participantID: participant.id,
                    referenceDate: lockdownStartedAt
                )
            }
        }

        return game
    }

    static var baseballLockedGame: SquaresGame {
        var game = SquaresGame(
            title: "Pennant Race Squares",
            sport: .baseball,
            owner: sampleOwner,
            teamOneName: "Yankees",
            teamTwoName: "Dodgers",
            gameDate: Calendar.current.date(byAdding: .day, value: 10, to: .now) ?? .now,
            closesAt: Calendar.current.date(byAdding: .day, value: 9, to: .now) ?? .now,
            lockdownDurationMinutes: 10,
            squarePrice: 20,
            payout: GameSport.baseball.defaultPayoutStructure,
            notes: "Baseball uses inning checkpoints before the final payout."
        )

        let participants = [
            Participant(name: "Chris Nolan", phoneNumber: "(555) 010-1111", status: .validated),
            Participant(name: "Mia Torres", phoneNumber: "(555) 010-1112", status: .validated),
            Participant(name: "Nina Patel", phoneNumber: "(555) 010-1113", status: .validated)
        ]

        participants.forEach { game.addParticipant($0) }
        assignSampleSquares(
            [
                (0, 0, "Chris Nolan"),
                (0, 1, "Chris Nolan"),
                (3, 4, "Mia Torres"),
                (4, 7, "Mia Torres"),
                (5, 9, "Nina Patel"),
                (8, 2, "Nina Patel"),
                (9, 9, "Chris Nolan")
            ],
            to: &game
        )

        var generator = SeededGenerator(seed: 42)
        game.finalize(using: &generator, referenceDate: Date.now.addingTimeInterval(-120))
        return game
    }

    private static func assignSampleSquares(
        _ assignments: [(Int, Int, String)],
        to game: inout SquaresGame
    ) {
        for assignment in assignments {
            guard let participant = game.participants.first(where: { $0.name == assignment.2 }) else {
                continue
            }

            game.toggleSquare(row: assignment.0, column: assignment.1, participantID: participant.id)
        }
    }

    private static let sampleOwner = GameOwner(
        name: "Brooke",
        phoneNumber: "(555) 010-0001"
    )
}
