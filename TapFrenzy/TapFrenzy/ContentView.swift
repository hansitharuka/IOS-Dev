import SwiftUI

struct ContentView: View {
    @State private var score = 0

    private let background = Color(red: 0.05, green: 0.06, blue: 0.07)
    private let green = Color(red: 0.36, green: 0.73, blue: 0.47)

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            VStack(spacing: 12) {
                Text("Tap Frenzy")
                    .font(.title2.bold())

                Text("SCORE")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)

                Text("\(score)")
                    .font(.system(size: 80, weight: .heavy))
                    .foregroundStyle(green)

                Text("10s left")
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)

                tapButton
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding()
        }
        .preferredColorScheme(.dark)
    }

    private var tapButton: some View {
        Button {
            score += 1
        } label: {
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
}

#Preview {
    ContentView()
}
