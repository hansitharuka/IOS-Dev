import SwiftUI

// The result screen, used by both games.
struct GameOverView: View {
    let title: String
    let score: Int
    let best: Int
    let isNewBest: Bool
    let tint: Color
    let playAgain: () -> Void

    @State private var canReplay = false

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.title.bold())

            Text("\(score)")
                .font(.system(size: 80, weight: .heavy))
                .foregroundStyle(tint)

            if isNewBest {
                Text("New best!")
                    .font(.headline)
                    .foregroundStyle(Color.gameGold)
            }

            Text("Best: \(best)")
                .font(.title3)
                .foregroundStyle(.secondary)

            Button("Play Again", action: playAgain)
                .font(.headline)
                .buttonStyle(.borderedProminent)
                .tint(tint)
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
}
