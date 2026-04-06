import SwiftUI

struct DashboardView: View {
    @Environment(AppModel.self) private var appModel
    @State private var showingCreateGame = false
    @State private var currentTime = Date.now

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        dashboardHero

                        if appModel.sortedGames.isEmpty {
                            emptyState
                        } else {
                            ForEach(appModel.sortedGames) { game in
                                NavigationLink {
                                    GameDetailView(gameID: game.id)
                                } label: {
                                    GameRowCard(game: game, currentTime: currentTime)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Squares")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCreateGame = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3.weight(.semibold))
                    }
                }
            }
            .sheet(isPresented: $showingCreateGame) {
                CreateGameView()
            }
            .onAppear {
                currentTime = .now
                appModel.advanceCountdownsIfNeeded(referenceDate: currentTime)
            }
            .onReceive(ticker) { date in
                currentTime = date
                appModel.advanceCountdownsIfNeeded(referenceDate: date)
            }
        }
    }

    private var dashboardHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Run the entire board from your phone.")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.white)

            Text("Create the game, text invites, assign squares, freeze the board with lockdown, and send score-watch updates once the numbers are final.")
                .font(.body)
                .foregroundStyle(.white.opacity(0.82))

            HStack(spacing: 12) {
                MetricChip(label: "Games", value: "\(appModel.games.count)")
                MetricChip(
                    label: "Open Boards",
                    value: "\(appModel.games.filter { $0.status == .open }.count)"
                )
                MetricChip(
                    label: "Participants",
                    value: "\(appModel.games.flatMap(\.participants).count)"
                )
            }
        }
        .appCardStyle()
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("No games yet")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)

            Text("Create your first sports squares board to start inviting players.")
                .foregroundStyle(.white.opacity(0.75))
            Text("Football, basketball, baseball, and hockey presets are supported.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
        }
        .appCardStyle()
    }
}

private struct GameRowCard: View {
    let game: SquaresGame
    let currentTime: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(game.title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)

                    HStack(spacing: 8) {
                        SportBadge(title: game.sport.rawValue)
                        StatusBadge(title: "Owner", tint: .blue)
                    }

                    Text(game.owner.displayName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.82))

                    Text("\(game.teamOneName) vs \(game.teamTwoName)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.78))
                }

                Spacer()

                StatusBadge(
                    title: game.status.rawValue,
                    tint: statusTint
                )
            }

            HStack(spacing: 12) {
                MetricChip(label: "Filled", value: "\(game.filledSquareCount)/100")
                MetricChip(label: "Validated", value: "\(game.validatedParticipants.count)")
                MetricChip(label: "Pot", value: game.totalPot.formatted(.currency(code: "USD")))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(game.sport.startLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))

                Text(game.gameDate.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.white)
            }

            PayoutBreakdownView(payout: game.payout)

            if game.status == .countdown {
                Text("Lockdown ends in \(game.formattedCountdown(referenceDate: currentTime))")
                    .font(.footnote.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.yellow)
            }
        }
        .appCardStyle()
    }

    private var statusTint: Color {
        switch game.status {
        case .open:
            return .yellow
        case .countdown:
            return .orange
        case .locked:
            return .green
        }
    }
}
