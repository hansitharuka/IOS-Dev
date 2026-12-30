import Foundation

enum Level: Int {
    case l1 = 1, l2, l3, l4

    // Which level applies this many seconds into the round.
    init(elapsed: Int) {
        switch elapsed {
        case ..<15: self = .l1
        case ..<30: self = .l2
        case ..<45: self = .l3
        default:    self = .l4
        }
    }

    // Number of cards.
    var gridCount: Int {
        switch self {
        case .l1: return 3
        case .l2: return 4
        case .l3: return 6
        case .l4: return 9
        }
    }

    var columns: Int {
        self == .l2 ? 2 : 3
    }

    var rows: Int {
        gridCount / columns
    }

    // Seconds a card stays lit.
    var litWindow: Double {
        switch self {
        case .l1: return 1.5
        case .l2: return 1.2
        case .l3: return 1.0
        case .l4: return 0.8
        }
    }

    // The most cards that can light at once.
    var maxLit: Int {
        self == .l4 ? 2 : 1
    }
}
