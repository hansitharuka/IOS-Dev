import Combine
import SwiftUI

enum GamePhase {
    case idle, playing, over
}

struct ContentView: View {
    // MARK: - Rules (tweak these to change the difficulty)

    private let roundLength = 10

    // MARK: - State

    @State private var phase: GamePhase = .idle
    @State private var score = 0
    @State private var timeRemaining = 10
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    @State private var isNewBest = false

    // Saved on the device, so it survives relaunching the app.
    @AppStorage("highScore") private var highScore = 0

    // MARK: - Colours

    private let background = Color(red: 0.05, green: 0.06, blue: 0.07)
    private let green = Color(red: 0.36, green: 0.73, blue: 0.47)
    private let gold = Color(red: 1.0, green: 0.78, blue: 0.25)

    // MARK: - Views

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            switch phase {
            case .idle, .playing:
                gameView
            case .over:
                gameOverView
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(timer) { _ in tick() }
    }

    private var gameView: some View {
        VStack(spacing: 12) {
            Text("Tap Frenzy")
                .font(.title2.bold())

            Text("SCORE")
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            Text("\(score)")
                .font(.system(size: 80, weight: .heavy))
                .foregroundStyle(green)

            ProgressView(value: Double(timeRemaining), total: Double(roundLength))
                .tint(green)
                .animation(.linear, value: timeRemaining)

            Text(phase == .idle ? "tap to start" : "\(timeRemaining)s left")
                .font(.callout.monospaced())
                .foregroundStyle(.secondary)

            ZStack {
                tapButton
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding()
    }

    private var tapButton: some View {
        Button(action: handleTap) {
            Text("TAP")
                .font(.system(size: 36, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 200, height: 200)
                .background(green, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .shadow(color: green.opacity(0.4), radius: 25)
    }

    private var gameOverView: some View {
        VStack(spacing: 16) {
            Text("Time's up!")
                .font(.title.bold())

            Text("\(score)")
                .font(.system(size: 80, weight: .heavy))
                .foregroundStyle(green)

            if isNewBest {
                Text("New best!")
                    .font(.headline)
                    .foregroundStyle(gold)
            }

            Text("Best: \(highScore)")
                .font(.title3)
                .foregroundStyle(.secondary)

            Button("Play Again", action: resetGame)
                .font(.headline)
                .buttonStyle(.borderedProminent)
                .tint(green)
                .foregroundStyle(.black)
                .padding(.top, 24)
        }
    }

    // MARK: - Game flow

    private func startGame() {
        phase = .playing
    }

    private func tick() {
        guard phase == .playing else { return }
        timeRemaining -= 1
        if timeRemaining <= 0 {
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
        timeRemaining = roundLength
        phase = .idle
    }

    // MARK: - Taps

    private func handleTap() {
        if phase == .idle {
            startGame()     // the first tap starts the game and also scores
        }

        score += 1
    }
}

#Preview {
    ContentView()
}
