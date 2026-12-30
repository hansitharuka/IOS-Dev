import Combine
import SwiftUI

struct LightItUpView: View {
    // MARK: - Rules (level sizes and speeds are in Level.swift)

    private static let roundLength = 60
    private static let startingLives = 3
    private let graceTime = 0.25       // a tap this soon after a card goes dark is ignored
    private let cardSpacing: CGFloat = 10

    // MARK: - State

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var phase: GamePhase = .idle
    @State private var score = 0
    @State private var lives = LightItUpView.startingLives
    @State private var timeRemaining = LightItUpView.roundLength
    @State private var level: Level = .l1
    @State private var cards = Card.deck(count: Level.l1.gridCount)
    @State private var lastLit: Set<Int> = []
    @State private var isNewBest = false

    @State private var roundTimer = LightItUpView.makeTimer(every: 1)
    @State private var lightTimer = LightItUpView.makeTimer(every: Level.l1.litWindow)

    // Its own key, so each mode keeps a separate best score.
    @AppStorage("lightItUpHighScore") private var highScore = 0

    // MARK: - Views

    var body: some View {
        ZStack {
            Color.gameBackground.ignoresSafeArea()

            switch phase {
            case .idle, .playing:
                gameView
            case .over:
                GameOverView(title: lives > 0 ? "Time's up!" : "Out of lives!",
                             score: score,
                             best: highScore,
                             isNewBest: isNewBest,
                             tint: .gameBlue,
                             playAgain: resetGame)
            }
        }
        .navigationTitle("Light It Up")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .onReceive(roundTimer) { _ in roundTick() }
        .onReceive(lightTimer) { _ in lightTick() }
    }

    private var gameView: some View {
        // Landscape is short, so the stats move beside the grid.
        let isLandscape = verticalSizeClass == .compact
        let layout = isLandscape
            ? AnyLayout(HStackLayout(spacing: 24))
            : AnyLayout(VStackLayout(spacing: 24))

        return layout {
            statsView
                .frame(maxWidth: isLandscape ? 260 : .infinity)

            cardGrid
        }
        .padding()
    }

    private var statsView: some View {
        VStack(spacing: 12) {
            HStack {
                stat("SCORE", value: score)
                Spacer()
                stat("LEVEL", value: level.rawValue, color: .gameBlue)
                Spacer()
                stat("LIVES", value: lives)
            }

            ProgressView(value: Double(timeRemaining), total: Double(Self.roundLength))
                .tint(.gameBlue)
                .animation(.linear, value: timeRemaining)

            Text("\(timeRemaining) seconds")
                .font(.callout.monospaced())
                .foregroundStyle(.secondary)
        }
    }

    private func stat(_ name: String, value: Int, color: Color = .white) -> some View {
        VStack(spacing: 4) {
            Text(name)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
            Text("\(value)")
                .font(.title.bold())
                .foregroundStyle(color)
        }
    }

    // Makes the cards as big as possible while every row still fits on screen.
    private var cardGrid: some View {
        GeometryReader { space in
            let side = cardSide(in: space.size)
            let columns = Array(repeating: GridItem(.fixed(side), spacing: cardSpacing),
                                count: level.columns)

            VStack(spacing: 16) {
                LazyVGrid(columns: columns, spacing: cardSpacing) {
                    ForEach(cards) { card in
                        Button {
                            handleTap(card.id)
                        } label: {
                            CardFace(card: card)
                                .frame(width: side, height: side)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Card \(card.id + 1)")
                        .accessibilityValue(card.isLit ? "Lit" : "Dark")
                    }
                }

                Text(phase == .idle ? "tap any card to start" : "tap the lit card")
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func cardSide(in size: CGSize) -> CGFloat {
        let columns = CGFloat(level.columns)
        let rows = CGFloat(level.rows)
        let width = (size.width - cardSpacing * (columns - 1)) / columns
        let hintHeight: CGFloat = 50    // room for the text under the grid
        let height = (size.height - hintHeight - cardSpacing * (rows - 1)) / rows
        return max(0, min(width, height, 130))
    }

    // MARK: - Game flow

    private func startGame(tapped id: Int) {
        // Treat the starting card as just used, so a double tap isn't a mistake
        // and it isn't the first one to light.
        cards[id].wentDark = Date()
        lastLit = [id]

        roundTimer = Self.makeTimer(every: 1)
        lightTimer = Self.makeTimer(every: level.litWindow)
        phase = .playing
        lightCards()
    }

    private func roundTick() {
        guard phase == .playing else { return }
        timeRemaining -= 1

        if timeRemaining <= 0 {
            endGame()
            return
        }

        let newLevel = Level(elapsed: Self.roundLength - timeRemaining)
        if newLevel != level {
            change(to: newLevel)
        }
    }

    // Deals a new grid. The first card lights one window later, which gives
    // the player a moment to take in the new layout.
    private func change(to newLevel: Level) {
        withAnimation(.easeInOut) {
            level = newLevel
            cards = Card.deck(count: newLevel.gridCount, wentDark: Date())
        }
        lastLit = []
        lightTimer = Self.makeTimer(every: newLevel.litWindow)
    }

    private func loseLife() {
        lives -= 1
        if lives <= 0 {
            endGame()
        }
    }

    private func endGame() {
        isNewBest = score > highScore
        if isNewBest {
            highScore = score
        }
        phase = .over
    }

    private func resetGame() {
        score = 0
        lives = Self.startingLives
        timeRemaining = Self.roundLength
        level = .l1
        cards = Card.deck(count: Level.l1.gridCount)
        lastLit = []
        phase = .idle
    }

    // MARK: - Lighting cards

    // Runs once per lit window: the old cards go dark, then new ones light.
    // One timer does both, so a late "off" can never switch off a new card.
    private func lightTick() {
        guard phase == .playing else { return }

        let missed = cards.filter(\.isLit).map(\.id)
        for id in missed {
            switchOff(id, feedback: .wrong)
        }
        if !missed.isEmpty {
            loseLife()      // one life per window, even if two cards were missed
        }

        if phase == .playing {
            lightCards()
        }
    }

    private func lightCards() {
        // Never the same card twice in a row, or it would look like one long light.
        let choices = cards.map(\.id).filter { !lastLit.contains($0) }
        let picked = choices.shuffled().prefix(Int.random(in: 1...level.maxLit))

        for id in picked {
            cards[id].isLit = true
        }
        lastLit = Set(picked)
    }

    private func switchOff(_ id: Int, feedback: Card.Feedback) {
        cards[id].isLit = false
        cards[id].wentDark = Date()
        flash(id, feedback)
    }

    // MARK: - Taps

    private func handleTap(_ id: Int) {
        // A tap can still arrive just as the round ends or the grid changes.
        guard phase != .over, cards.indices.contains(id) else { return }

        if phase == .idle {
            startGame(tapped: id)
        } else if cards[id].isLit {
            score += 1
            switchOff(id, feedback: .correct)
        } else if !justWentDark(cards[id]) {
            flash(id, .wrong)
            loseLife()
        }
    }

    // Stops a double tap, or a tap that is a fraction late, costing an extra life.
    private func justWentDark(_ card: Card) -> Bool {
        guard let wentDark = card.wentDark else { return false }
        return Date().timeIntervalSince(wentDark) < graceTime
    }

    private func flash(_ id: Int, _ feedback: Card.Feedback) {
        withAnimation(.easeOut(duration: 0.1)) {
            cards[id].feedback = feedback
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            // The grid may have changed since the flash started.
            guard cards.indices.contains(id) else { return }
            withAnimation(.easeOut(duration: 0.15)) {
                cards[id].feedback = nil
            }
        }
    }

    // MARK: - Helpers

    private static func makeTimer(every seconds: Double) -> Publishers.Autoconnect<Timer.TimerPublisher> {
        Timer.publish(every: seconds, on: .main, in: .common).autoconnect()
    }
}

private struct CardFace: View {
    let card: Card

    var body: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(color)
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(0.08))
            }
            .shadow(color: card.isLit ? Color.gameGold.opacity(0.5) : Color.clear, radius: 16)
            .scaleEffect(card.isLit ? 1.08 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 14))
            .animation(.easeInOut(duration: 0.15), value: card.isLit)
    }

    private var color: Color {
        if card.isLit { return .gameGold }
        switch card.feedback {
        case .correct: return .gameGreen
        case .wrong:   return .red
        case nil:      return .gameCard
        }
    }
}

#Preview {
    NavigationStack {
        LightItUpView()
    }
}
