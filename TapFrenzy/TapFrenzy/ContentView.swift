import Combine
import SwiftUI

enum GamePhase {
    case idle, playing, over
}

struct ContentView: View {
    // MARK: - Rules (tweak these to change the difficulty)

    private let roundLength = 10
    private let comboWindow = 0.3      // seconds allowed between combo taps
    private let maxCombo = 5
    private let trapPenalty = 2
    private let bonusPoints = 5
    private let shrinkPerTap = 0.015
    private let minScale = 0.5         // 200pt button never gets below 100pt

    // MARK: - State

    @State private var phase: GamePhase = .idle
    @State private var score = 0
    @State private var timeRemaining = 10
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    @State private var combo = 1                    // C1
    @State private var lastTap: Date?               // C1
    @State private var isTrap = false               // C2
    @State private var buttonOffset = CGSize.zero   // C3
    @State private var buttonScale = 1.0            // C4
    @State private var bonusOffset: CGSize?         // C5, nil = no bonus on screen

    @State private var isNewBest = false
    @State private var canReplay = false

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
        // Each task restarts when its id changes, and the old one is cancelled.
        // Cancelling makes Task.sleep throw, which ends the loops below.
        .task(id: phase) { try? await runTraps() }
        .task(id: phase) { try? await runMovement() }
        .task(id: phase) { try? await runBonuses() }
        .task(id: lastTap) { try? await expireCombo() }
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
                .overlay(alignment: .trailing) { comboLabel }

            ProgressView(value: Double(timeRemaining), total: Double(roundLength))
                .tint(green)
                .animation(.linear, value: timeRemaining)

            Text(phase == .idle ? "tap to start" : "\(timeRemaining)s left")
                .font(.callout.monospaced())
                .foregroundStyle(.secondary)

            ZStack {
                tapButton
                if let bonusOffset {
                    bonusButton.offset(bonusOffset)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding()
    }

    // An overlay, so the score doesn't shift sideways when the combo appears.
    @ViewBuilder
    private var comboLabel: some View {
        if combo > 1 {
            Text("x\(combo)!")
                .font(.title.bold())
                .foregroundStyle(gold)
                .fixedSize()
                .offset(x: 55)
        }
    }

    private var tapButton: some View {
        Button(action: handleTap) {
            Text(isTrap ? "NO!" : "TAP")
                .font(.system(size: 36, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 200, height: 200)
                .background(isTrap ? Color.red : green, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .shadow(color: (isTrap ? Color.red : green).opacity(0.4), radius: 25)
        .scaleEffect(buttonScale)
        .offset(buttonOffset)
        .animation(.easeOut(duration: 0.1), value: buttonScale)
        .animation(.easeInOut(duration: 0.25), value: buttonOffset)
    }

    private var bonusButton: some View {
        Button(action: collectBonus) {
            Text("+\(bonusPoints)")
                .font(.title3.bold())
                .foregroundStyle(.black)
                .frame(width: 60, height: 60)
                .background(gold, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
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
                .disabled(!canReplay)
        }
        // Short pause so leftover frantic taps can't skip the result.
        .task {
            try? await Task.sleep(for: .seconds(0.8))
            canReplay = true
        }
    }

    // MARK: - Game flow

    private func startGame() {
        // A fresh timer makes the first second a full second.
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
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
        canReplay = false
        phase = .over
    }

    private func resetGame() {
        score = 0
        timeRemaining = roundLength
        combo = 1
        lastTap = nil
        isTrap = false
        buttonOffset = .zero
        buttonScale = 1
        bonusOffset = nil
        phase = .idle
    }

    // MARK: - Taps

    private func handleTap() {
        if phase == .idle {
            startGame()     // the first tap starts the game and also scores
        }

        // C2: tapping the trap costs points and breaks the combo.
        if isTrap {
            score = max(0, score - trapPenalty)
            combo = 1
            lastTap = nil
            return
        }

        // C1: a quick follow-up tap raises the multiplier.
        let now = Date()
        if let lastTap, now.timeIntervalSince(lastTap) <= comboWindow {
            combo = min(combo + 1, maxCombo)
        } else {
            combo = 1
        }
        lastTap = now
        score += combo

        // C4: shrink towards the minimum size.
        buttonScale = max(minScale, buttonScale - shrinkPerTap)
    }

    private func collectBonus() {
        score += bonusPoints
        bonusOffset = nil
    }

    // MARK: - Timed events

    // C1: hide the multiplier once the player is too slow to continue it.
    @MainActor
    private func expireCombo() async throws {
        guard lastTap != nil else { return }
        try await Task.sleep(for: .seconds(comboWindow))
        combo = 1
    }

    // C2: turn red for half a second every so often.
    @MainActor
    private func runTraps() async throws {
        while phase == .playing {
            try await Task.sleep(for: .seconds(Double.random(in: 1.5...3)))
            isTrap = true
            try await Task.sleep(for: .seconds(0.5))
            isTrap = false
        }
    }

    // C3: jump to a new spot every second or two.
    @MainActor
    private func runMovement() async throws {
        while phase == .playing {
            try await Task.sleep(for: .seconds(Double.random(in: 1...2)))
            buttonOffset = CGSize(width: CGFloat.random(in: -70...70),
                                  height: CGFloat.random(in: -60...60))
        }
    }

    // C5: show a gold button above or below the main one for 1-2 seconds.
    @MainActor
    private func runBonuses() async throws {
        while phase == .playing {
            try await Task.sleep(for: .seconds(Double.random(in: 2...4)))
            bonusOffset = CGSize(width: CGFloat.random(in: -130...130),
                                 height: CGFloat(Bool.random() ? -165 : 165))
            try await Task.sleep(for: .seconds(Double.random(in: 1...2)))
            bonusOffset = nil
        }
    }
}

#Preview {
    ContentView()
}
