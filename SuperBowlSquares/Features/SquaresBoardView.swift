import SwiftUI

struct SquaresBoardView: View {
    let game: SquaresGame
    let selectedParticipantID: UUID?
    let onSquareTap: (Int, Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let configuration = game.boardConfiguration {
                HStack {
                    Text("Rows: \(configuration.rowTeamName)")
                    Spacer()
                    Text("Columns: \(configuration.columnTeamName)")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))
            } else if game.status == .countdown {
                Text("Lockdown is active. The board is frozen until the countdown finishes and the teams/digits are randomized.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                Text("Numbers stay hidden until the lockdown finishes and the board is randomized.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                    if let configuration = game.boardConfiguration {
                        GridRow {
                            BoardAxisCell(label: "")

                            ForEach(configuration.columnDigits, id: \.self) { digit in
                                BoardAxisCell(label: "\(digit)")
                            }
                        }
                    }

                    ForEach(0..<10, id: \.self) { row in
                        GridRow {
                            if let configuration = game.boardConfiguration {
                                BoardAxisCell(label: "\(configuration.rowDigits[row])")
                            }

                            ForEach(0..<10, id: \.self) { column in
                                if let square = game.square(row: row, column: column) {
                                    BoardSquareCell(
                                        square: square,
                                        participant: game.participant(for: square.participantID),
                                        isLocked: game.isImmutable,
                                        isSelected: square.participantID == selectedParticipantID,
                                        isTapEnabled: game.isEditable &&
                                            (selectedParticipantID != nil || square.participantID != nil)
                                    ) {
                                        onSquareTap(row, column)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .appCardStyle()
    }
}

private struct BoardAxisCell: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: 42, height: 42)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct BoardSquareCell: View {
    let square: BoardSquare
    let participant: Participant?
    let isLocked: Bool
    let isSelected: Bool
    let isTapEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(fillColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(borderColor, lineWidth: 1)
                    )

                if let participant {
                    Text(participant.initials)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: isLocked ? "circle.dashed" : "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(isTapEnabled ? 0.9 : 0.45))
                }
            }
            .frame(width: 42, height: 42)
        }
        .buttonStyle(.plain)
        .disabled(!isTapEnabled)
    }

    private var fillColor: Color {
        if participant != nil {
            return isSelected ? Color.orange.opacity(0.88) : Color.teal.opacity(isLocked ? 0.45 : 0.78)
        }

        return Color.white.opacity(isLocked ? 0.06 : 0.1)
    }

    private var borderColor: Color {
        if participant != nil {
            return .white.opacity(0.24)
        }

        return .white.opacity(0.12)
    }
}
