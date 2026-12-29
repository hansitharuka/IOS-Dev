import Combine
import SwiftUI

struct ContentView: View {
    private let roundLength = 10

    @State private var score = 0
    @State private var timeRemaining = 10
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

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

                ProgressView(value: Double(timeRemaining), total: Double(roundLength))
                    .tint(green)
                    .animation(.linear, value: timeRemaining)

                Text("\(timeRemaining)s left")
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)

                tapButton
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding()
        }
        .preferredColorScheme(.dark)
        .onReceive(timer) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            }
        }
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
