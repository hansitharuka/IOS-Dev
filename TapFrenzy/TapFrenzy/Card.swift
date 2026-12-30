import Foundation

struct Card: Identifiable {
    enum Feedback {
        case correct, wrong
    }

    let id: Int                 // also its position in the grid
    var isLit = false
    var feedback: Feedback?     // the brief green or red flash

    static func deck(count: Int) -> [Card] {
        (0..<count).map { Card(id: $0) }
    }
}
