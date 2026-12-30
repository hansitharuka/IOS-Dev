import SwiftUI

struct LightItUpView: View {
    // MARK: - Rules (level sizes and speeds are in Level.swift)

    private static let roundLength = 60
    private static let startingLives = 3
    private let cardSpacing: CGFloat = 10

    // MARK: - State

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var score = 0
    @State private var lives = LightItUpView.startingLives
    @State private var timeRemaining = LightItUpView.roundLength
    @State private var level: Level = .l1
    @State private var cards = Card.deck(count: Level.l1.gridCount)

    // MARK: - Views

    var body: some View {
        ZStack {
            Color.gameBackground.ignoresSafeArea()

            gameView
        }
        .navigationTitle("Light It Up")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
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
                            // The game starts here in the next step.
                        } label: {
                            CardFace(card: card)
                                .frame(width: side, height: side)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Card \(card.id + 1)")
                        .accessibilityValue(card.isLit ? "Lit" : "Dark")
                    }
                }

                Text("tap any card to start")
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
        card.isLit ? .gameGold : .gameCard
    }
}

#Preview {
    NavigationStack {
        LightItUpView()
    }
}
