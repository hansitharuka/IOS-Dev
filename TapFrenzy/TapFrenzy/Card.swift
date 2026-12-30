import Foundation

struct Card: Identifiable {
    let id: Int                 // also its position in the grid
    var isLit = false

    static func deck(count: Int) -> [Card] {
        (0..<count).map { Card(id: $0) }
    }
}
