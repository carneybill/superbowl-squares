import Foundation

enum GameStatus: String, CaseIterable, Codable, Identifiable {
    case open = "Open"
    case countdown = "Lockdown"
    case locked = "Locked"

    var id: String { rawValue }
}

enum ParticipantStatus: String, CaseIterable, Codable, Identifiable {
    case invited = "Invited"
    case validated = "Validated"

    var id: String { rawValue }
}

struct GameOwner: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var name: String
    var phoneNumber: String

    var displayName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct PayoutCheckpoint: Identifiable, Hashable, Codable {
    var title: String
    var percentage: Int

    var id: String { title }
}

struct PayoutStructure: Hashable, Codable {
    var checkpoints: [PayoutCheckpoint]

    var totalPercentage: Int {
        checkpoints.reduce(0) { $0 + $1.percentage }
    }

    var isValid: Bool {
        !checkpoints.isEmpty && totalPercentage == 100
    }

    var summaryText: String {
        checkpoints
            .map { "\($0.title) \($0.percentage)%" }
            .joined(separator: " • ")
    }
}

enum GameSport: String, CaseIterable, Codable, Identifiable {
    case football = "Football"
    case basketball = "Basketball"
    case baseball = "Baseball"
    case hockey = "Hockey"

    var id: String { rawValue }

    var startLabel: String {
        switch self {
        case .football:
            return "Kickoff"
        case .basketball:
            return "Tipoff"
        case .baseball:
            return "First Pitch"
        case .hockey:
            return "Puck Drop"
        }
    }

    var oddsDescription: String {
        switch self {
        case .football, .basketball:
            return "score-ending"
        case .baseball:
            return "inning-checkpoint"
        case .hockey:
            return "period-ending"
        }
    }

    var defaultPayoutStructure: PayoutStructure {
        switch self {
        case .football:
            return PayoutStructure(checkpoints: [
                PayoutCheckpoint(title: "1st Quarter", percentage: 20),
                PayoutCheckpoint(title: "2nd Quarter", percentage: 20),
                PayoutCheckpoint(title: "3rd Quarter", percentage: 20),
                PayoutCheckpoint(title: "Final Score", percentage: 40)
            ])

        case .basketball:
            return PayoutStructure(checkpoints: [
                PayoutCheckpoint(title: "1st Quarter", percentage: 15),
                PayoutCheckpoint(title: "Halftime", percentage: 20),
                PayoutCheckpoint(title: "3rd Quarter", percentage: 25),
                PayoutCheckpoint(title: "Final Score", percentage: 40)
            ])

        case .baseball:
            return PayoutStructure(checkpoints: [
                PayoutCheckpoint(title: "3rd Inning", percentage: 10),
                PayoutCheckpoint(title: "5th Inning", percentage: 15),
                PayoutCheckpoint(title: "7th Inning", percentage: 25),
                PayoutCheckpoint(title: "Final Score", percentage: 50)
            ])

        case .hockey:
            return PayoutStructure(checkpoints: [
                PayoutCheckpoint(title: "1st Period", percentage: 25),
                PayoutCheckpoint(title: "2nd Period", percentage: 25),
                PayoutCheckpoint(title: "3rd Period", percentage: 20),
                PayoutCheckpoint(title: "Final Score", percentage: 30)
            ])
        }
    }

    var scoreDigitWeights: [Int: Double] {
        switch self {
        case .football:
            return [
                0: 14, 7: 13, 3: 12, 4: 11, 6: 10,
                1: 9, 8: 8, 9: 8, 5: 8, 2: 7
            ]

        case .basketball:
            return [
                0: 12, 2: 12, 4: 11, 6: 10, 8: 10,
                1: 9, 3: 9, 5: 9, 7: 9, 9: 9
            ]

        case .baseball:
            return [
                0: 16, 1: 13, 2: 12, 3: 11, 4: 10,
                5: 8, 6: 7, 7: 6, 8: 5, 9: 4
            ]

        case .hockey:
            return [
                0: 15, 1: 13, 2: 12, 3: 11, 4: 10,
                5: 9, 6: 8, 7: 7, 8: 6, 9: 5
            ]
        }
    }
}

struct Participant: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var name: String
    var phoneNumber: String
    var status: ParticipantStatus
    var joinedAt: Date = .now

    var initials: String {
        let pieces = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        if pieces.isEmpty {
            return "?"
        }

        return String(pieces).uppercased()
    }
}

struct BoardSquare: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var row: Int
    var column: Int
    var participantID: UUID?

    static func makeBoard() -> [BoardSquare] {
        (0..<10).flatMap { row in
            (0..<10).map { column in
                BoardSquare(row: row, column: column, participantID: nil)
            }
        }
    }
}

struct BoardConfiguration: Hashable, Codable {
    var rowTeamName: String
    var columnTeamName: String
    var rowDigits: [Int]
    var columnDigits: [Int]

    static func randomized(
        teamOneName: String,
        teamTwoName: String,
        using generator: inout some RandomNumberGenerator
    ) -> BoardConfiguration {
        let teams = [teamOneName, teamTwoName].shuffled(using: &generator)
        let digits = Array(0...9)

        return BoardConfiguration(
            rowTeamName: teams[0],
            columnTeamName: teams[1],
            rowDigits: digits.shuffled(using: &generator),
            columnDigits: digits.shuffled(using: &generator)
        )
    }
}

struct SquaresGame: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var sport: GameSport
    var owner: GameOwner
    var teamOneName: String
    var teamTwoName: String
    var gameDate: Date
    var closesAt: Date
    var lockdownDurationMinutes: Int
    var squarePrice: Double
    var payout: PayoutStructure
    var notes: String
    var createdAt: Date = .now
    var status: GameStatus = .open
    var lockdownStartedAt: Date?
    var lockdownEndsAt: Date?
    var participants: [Participant] = []
    var squares: [BoardSquare] = BoardSquare.makeBoard()
    var boardConfiguration: BoardConfiguration?

    var filledSquareCount: Int {
        squares.filter { $0.participantID != nil }.count
    }

    var openSquareCount: Int {
        squares.count - filledSquareCount
    }

    var isBoardFull: Bool {
        openSquareCount == 0
    }

    var validatedParticipants: [Participant] {
        participants.filter { $0.status == .validated }
    }

    var totalPot: Double {
        Double(filledSquareCount) * squarePrice
    }

    var isEditable: Bool {
        status == .open
    }

    var isImmutable: Bool {
        status == .countdown || status == .locked
    }

    var canStartLockdown: Bool {
        status == .open && filledSquareCount > 0 && Date.now < gameDate
    }

    var inviteURL: URL {
        URL(string: "https://superbowlsquares.app/join/\(id.uuidString.lowercased())")!
    }

    var ownerDisplayText: String {
        "\(owner.displayName) • \(owner.phoneNumber)"
    }

    var matchupText: String {
        "\(teamOneName) vs \(teamTwoName)"
    }

    var payoutSummaryText: String {
        payout.summaryText
    }

    var shareInviteText: String {
        """
        \(owner.displayName) invited you to "\(title)".
        Sport: \(sport.rawValue)
        Matchup: \(matchupText)
        Cost per square: \(squarePrice.formatted(.currency(code: "USD")))
        Payouts: \(payoutSummaryText)
        Board rule: when the board fills, a \(lockdownDurationMinutes)-minute lockdown countdown starts before numbers are randomized.
        Latest owner lock: \(closesAt.formatted(date: .abbreviated, time: .shortened))
        Join here: \(inviteURL.absoluteString)
        """
    }

    var participantPhoneNumbers: [String] {
        var seen = Set<String>()

        return participants.compactMap { participant in
            let phoneNumber = participant.phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !phoneNumber.isEmpty else {
                return nil
            }

            guard seen.insert(phoneNumber).inserted else {
                return nil
            }

            return phoneNumber
        }
    }

    var scheduledLockDate: Date {
        lockdownEndsAt ?? closesAt
    }

    func countdownRemaining(referenceDate: Date = .now) -> TimeInterval? {
        guard let lockdownEndsAt else {
            return nil
        }

        return max(0, lockdownEndsAt.timeIntervalSince(referenceDate))
    }

    func formattedCountdown(referenceDate: Date = .now) -> String {
        let remainingSeconds = Int(countdownRemaining(referenceDate: referenceDate) ?? 0)
        let hours = remainingSeconds / 3600
        let minutes = (remainingSeconds % 3600) / 60
        let seconds = remainingSeconds % 60

        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }

        return String(format: "%02d:%02d", minutes, seconds)
    }

    func lockdownMessageText(referenceDate: Date = .now) -> String {
        let lockDate = scheduledLockDate.formatted(date: .abbreviated, time: .shortened)
        let countdownText = formattedCountdown(referenceDate: referenceDate)

        return """
        \(title) is in lockdown.
        Sport: \(sport.rawValue)
        All board changes are frozen.
        Randomization runs at \(lockDate).
        Payouts: \(payoutSummaryText)
        Countdown remaining: \(countdownText)
        """
    }

    var lockedBoardMessageText: String {
        let teamPlacementText: String

        if let boardConfiguration {
            teamPlacementText = "Rows: \(boardConfiguration.rowTeamName). Columns: \(boardConfiguration.columnTeamName)."
        } else {
            teamPlacementText = "Matchup: \(matchupText)."
        }

        return """
        \(title) is now locked.
        Sport: \(sport.rawValue)
        \(teamPlacementText)
        Numbers and team placement are final.
        Payouts: \(payoutSummaryText)
        No changes can be made to this board.
        """
    }

    func countdownHasExpired(referenceDate: Date = .now) -> Bool {
        guard status == .countdown, let lockdownEndsAt else {
            return false
        }

        return referenceDate >= lockdownEndsAt
    }

    func participant(for participantID: UUID?) -> Participant? {
        guard let participantID else {
            return nil
        }

        return participants.first { $0.id == participantID }
    }

    func square(row: Int, column: Int) -> BoardSquare? {
        squares.first { $0.row == row && $0.column == column }
    }

    func assignedSquares(for participantID: UUID) -> [BoardSquare] {
        squares
            .filter { $0.participantID == participantID }
            .sorted { lhs, rhs in
                if lhs.row == rhs.row {
                    return lhs.column < rhs.column
                }

                return lhs.row < rhs.row
            }
    }

    mutating func addParticipant(_ participant: Participant) {
        guard isEditable else {
            return
        }

        participants.append(participant)
        participants.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    mutating func updateParticipantStatus(participantID: UUID, status: ParticipantStatus) {
        guard isEditable else {
            return
        }

        guard let index = participants.firstIndex(where: { $0.id == participantID }) else {
            return
        }

        participants[index].status = status
    }

    mutating func toggleSquare(row: Int, column: Int, participantID: UUID?, referenceDate: Date = .now) {
        guard isEditable else {
            return
        }

        guard let index = squares.firstIndex(where: { $0.row == row && $0.column == column }) else {
            return
        }

        if squares[index].participantID == participantID {
            squares[index].participantID = nil
        } else {
            squares[index].participantID = participantID
        }

        if isBoardFull {
            startLockdown(referenceDate: referenceDate)
        }
    }

    mutating func startLockdown(referenceDate: Date = .now) {
        guard status == .open, filledSquareCount > 0 else {
            return
        }

        let requestedLock = referenceDate.addingTimeInterval(Double(lockdownDurationMinutes) * 60)
        let latestAllowedLock = min(closesAt, gameDate)
        let calculatedLock = min(requestedLock, latestAllowedLock)

        lockdownStartedAt = referenceDate
        lockdownEndsAt = calculatedLock > referenceDate ? calculatedLock : referenceDate
        status = .countdown
    }

    mutating func finalize(using generator: inout some RandomNumberGenerator, referenceDate: Date = .now) {
        guard status != .locked else {
            return
        }

        if status == .open {
            startLockdown(referenceDate: referenceDate)
        }

        guard status == .countdown else {
            return
        }

        boardConfiguration = .randomized(
            teamOneName: teamOneName,
            teamTwoName: teamTwoName,
            using: &generator
        )

        if lockdownEndsAt == nil {
            lockdownEndsAt = referenceDate
        }

        status = .locked
    }
}

extension SquaresGame {
    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case sport
        case owner
        case ownerName
        case ownerPhoneNumber
        case teamOneName
        case teamTwoName
        case gameDate
        case closesAt
        case lockdownDurationMinutes
        case squarePrice
        case payout
        case notes
        case createdAt
        case status
        case lockdownStartedAt
        case lockdownEndsAt
        case participants
        case squares
        case boardConfiguration
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        sport = try container.decode(GameSport.self, forKey: .sport)

        if let decodedOwner = try container.decodeIfPresent(GameOwner.self, forKey: .owner) {
            owner = decodedOwner
        } else {
            owner = GameOwner(
                name: try container.decode(String.self, forKey: .ownerName),
                phoneNumber: try container.decode(String.self, forKey: .ownerPhoneNumber)
            )
        }

        teamOneName = try container.decode(String.self, forKey: .teamOneName)
        teamTwoName = try container.decode(String.self, forKey: .teamTwoName)
        gameDate = try container.decode(Date.self, forKey: .gameDate)
        closesAt = try container.decode(Date.self, forKey: .closesAt)
        lockdownDurationMinutes = try container.decode(Int.self, forKey: .lockdownDurationMinutes)
        squarePrice = try container.decode(Double.self, forKey: .squarePrice)
        payout = try container.decode(PayoutStructure.self, forKey: .payout)
        notes = try container.decode(String.self, forKey: .notes)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
        status = try container.decodeIfPresent(GameStatus.self, forKey: .status) ?? .open
        lockdownStartedAt = try container.decodeIfPresent(Date.self, forKey: .lockdownStartedAt)
        lockdownEndsAt = try container.decodeIfPresent(Date.self, forKey: .lockdownEndsAt)
        participants = try container.decodeIfPresent([Participant].self, forKey: .participants) ?? []
        squares = try container.decodeIfPresent([BoardSquare].self, forKey: .squares) ?? BoardSquare.makeBoard()
        boardConfiguration = try container.decodeIfPresent(BoardConfiguration.self, forKey: .boardConfiguration)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(sport, forKey: .sport)
        try container.encode(owner, forKey: .owner)
        try container.encode(teamOneName, forKey: .teamOneName)
        try container.encode(teamTwoName, forKey: .teamTwoName)
        try container.encode(gameDate, forKey: .gameDate)
        try container.encode(closesAt, forKey: .closesAt)
        try container.encode(lockdownDurationMinutes, forKey: .lockdownDurationMinutes)
        try container.encode(squarePrice, forKey: .squarePrice)
        try container.encode(payout, forKey: .payout)
        try container.encode(notes, forKey: .notes)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(lockdownStartedAt, forKey: .lockdownStartedAt)
        try container.encodeIfPresent(lockdownEndsAt, forKey: .lockdownEndsAt)
        try container.encode(participants, forKey: .participants)
        try container.encode(squares, forKey: .squares)
        try container.encodeIfPresent(boardConfiguration, forKey: .boardConfiguration)
    }
}

struct CreateGameDraft {
    var title: String = ""
    var sport: GameSport = .football
    var ownerName: String = ""
    var ownerPhoneNumber: String = ""
    var teamOneName: String = ""
    var teamTwoName: String = ""
    var gameDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now
    var closesAt: Date = Calendar.current.date(byAdding: .day, value: 30, to: .now)?
        .addingTimeInterval(-3600) ?? .now
    var lockdownDurationMinutes: Int = 10
    var squarePrice: Double = 20
    var payout: PayoutStructure = GameSport.football.defaultPayoutStructure
    var notes: String = "Payout checkpoints start with sport defaults and can be customized by the owner."

    var owner: GameOwner {
        GameOwner(
            name: ownerName.trimmingCharacters(in: .whitespacesAndNewlines),
            phoneNumber: ownerPhoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    var hasNamedTeams: Bool {
        !teamOneName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !teamTwoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var matchupText: String {
        "\(teamOneName.trimmingCharacters(in: .whitespacesAndNewlines)) vs \(teamTwoName.trimmingCharacters(in: .whitespacesAndNewlines))"
    }

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !ownerPhoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !teamOneName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !teamTwoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        teamOneName.caseInsensitiveCompare(teamTwoName) != .orderedSame &&
        lockdownDurationMinutes > 0 &&
        squarePrice > 0 &&
        payout.isValid
    }

    mutating func alignCloseDate() {
        if closesAt >= gameDate {
            closesAt = gameDate.addingTimeInterval(-3600)
        }
    }

    mutating func resetPayoutToSportDefault() {
        payout = sport.defaultPayoutStructure
    }
}

struct ParticipantDraft {
    var name: String = ""
    var phoneNumber: String = ""
    var status: ParticipantStatus = .invited

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
