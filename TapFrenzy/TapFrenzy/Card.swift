import Foundation

struct Card: Identifiable {
    enum Feedback {
        case correct, wrong
    }

    let id: Int                 // also its position in the grid
    var isLit = false
    var feedback: Feedback?     // the brief green or red flash
    var wentDark: Date?         // when it was last switched off

    static func deck(count: Int, wentDark: Date? = nil) -> [Card] {
        (0..<count).map { Card(id: $0, wentDark: wentDark) }
    }
}
