import SwiftUI

struct HomeView: View {
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    // The same keys the games save to, so these update after every round.
    @AppStorage("highScore") private var tapFrenzyBest = 0
    @AppStorage("lightItUpHighScore") private var lightItUpBest = 0

    var body: some View {
        // Side by side in landscape, stacked in portrait.
        let buttons = verticalSizeClass == .compact
            ? AnyLayout(HStackLayout(spacing: 16))
            : AnyLayout(VStackLayout(spacing: 16))

        NavigationStack {
            ZStack {
                Color.gameBackground.ignoresSafeArea()

                VStack(spacing: 32) {
                    Text("Tap Arcade")
                        .font(.system(size: 44, weight: .heavy))

                    buttons {
                        NavigationLink {
                            ContentView()
                        } label: {
                            ModeLabel(title: "Tap Frenzy",
                                      subtitle: "Tap as fast as you can",
                                      best: tapFrenzyBest,
                                      color: .gameGreen)
                        }

                        NavigationLink {
                            LightItUpView()
                        } label: {
                            ModeLabel(title: "Light It Up",
                                      subtitle: "Hit the lit card before it goes dark",
                                      best: lightItUpBest,
                                      color: .gameBlue)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct ModeLabel: View {
    let title: String
    let subtitle: String
    let best: Int
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.title.bold())
            Text(subtitle)
                .font(.subheadline)
            Text("Best: \(best)")
                .font(.callout.monospaced())
        }
        .foregroundStyle(.black)
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, minHeight: 130)
        .background(color, in: RoundedRectangle(cornerRadius: 20))
        .contentShape(RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    HomeView()
}
