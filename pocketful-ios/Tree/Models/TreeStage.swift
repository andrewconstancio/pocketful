import Foundation

/// A named stage the tree reaches as water points add up. Each stage brings a little more life to the tree.
enum TreeStage: Int, CaseIterable, Comparable {
    case seedling
    case sprout
    case sapling
    case inBloom
    case oldGrowth

    /// The stage for a water points total: the highest one the user has enough points for.
    init(waterPoints: Int) {
        self = Self.allCases.last { waterPoints >= $0.pointsNeeded } ?? .seedling
    }

    /// Water points needed to reach this stage (10 points per reflection).
    var pointsNeeded: Int {
        switch self {
        case .seedling: 0
        case .sprout: 50
        case .sapling: 150
        case .inBloom: 300
        case .oldGrowth: 600
        }
    }

    var name: String {
        switch self {
        case .seedling: "Seedling"
        case .sprout: "Sprout"
        case .sapling: "Sapling"
        case .inBloom: "In Bloom"
        case .oldGrowth: "Old Growth"
        }
    }

    /// What reaching this stage adds to the tree, shown when the user gets there.
    var unlockMessage: String {
        switch self {
        case .seedling: "Your tree has taken root."
        case .sprout: "Butterflies have found your tree."
        case .sapling: "Squirrels and a rabbit have moved in nearby."
        case .inBloom: "Flowers are blooming on your branches."
        case .oldGrowth: "Birds now fly over your tree."
        }
    }

    /// The stage after this one, or nil at the last stage.
    var next: TreeStage? {
        TreeStage(rawValue: rawValue + 1)
    }

    var showsButterflies: Bool { self >= .sprout }
    var showsCritters: Bool { self >= .sapling }
    var showsFlowers: Bool { self >= .inBloom }
    var showsBirds: Bool { self >= .oldGrowth }

    /// From 0 to 1, how far the user is from this stage to the next one. Always 1 at the last stage.
    func progressToNext(waterPoints: Int) -> Double {
        guard let next else { return 1 }
        let earnedInStage = Double(waterPoints - pointsNeeded)
        let stageSize = Double(next.pointsNeeded - pointsNeeded)
        return min(max(earnedInStage / stageSize, 0), 1)
    }

    static func < (lhs: TreeStage, rhs: TreeStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
