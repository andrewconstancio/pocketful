import SwiftUI

/// One branch of the tree, drawn as a gentle curve from `start` to `end` in tree coordinates (the root is at 0,0 and up is negative y).
struct TreeBranch: Identifiable {
    let id: Int
    let parentID: Int?
    /// How far along its parent this branch sprouts (0 to 1); 1 means it carries on from the parent's tip.
    let sproutFraction: CGFloat
    /// 0 for the trunk, 1 for the main limbs, and so on out to the twigs.
    let depth: Int
    let start: CGPoint
    let control: CGPoint
    let end: CGPoint
    /// How far along the tree this branch starts; branches closer to the root grow first.
    let distanceFromRoot: CGFloat

    var continuesParent: Bool { parentID != nil && sproutFraction == 1 }

    /// The point a fraction `t` of the way along the branch (0 = start, 1 = end).
    func point(at t: CGFloat) -> CGPoint {
        // Quadratic Bézier formula: a weighted mix of the three points.
        let u = 1 - t
        return CGPoint(
            x: u * u * start.x + 2 * u * t * control.x + t * t * end.x,
            y: u * u * start.y + 2 * u * t * control.y + t * t * end.y
        )
    }

    /// The direction (in radians) the branch is heading at `t`.
    func direction(at t: CGFloat) -> CGFloat {
        let dx = 2 * (1 - t) * (control.x - start.x) + 2 * t * (end.x - control.x)
        let dy = 2 * (1 - t) * (control.y - start.y) + 2 * t * (end.y - control.y)
        return atan2(dy, dx)
    }
}

/// A leaf sitting on a branch.
struct TreeLeaf {
    let branchID: Int
    /// Where the leaf's stem touches the branch.
    let position: CGPoint
    /// The direction (in radians) the leaf points.
    let angle: CGFloat
    let length: CGFloat
    /// Shaded leaves use the darker green so the crown has some depth.
    let isShaded: Bool
    /// Leaves on the inner branches drop once smaller branches grow out of them, like a real tree.
    let onlyOnTips: Bool
}

/// A small blossom at the end of a twig.
struct TreeFlower {
    let branchID: Int
    let position: CGPoint
    let size: CGFloat
    let rotation: CGFloat
}

/// The fully grown tree for one seed. `TreeLayout` decides how much of it is visible.
struct TreeSkeleton {
    private(set) var branches: [TreeBranch] = []
    private(set) var leaves: [TreeLeaf] = []
    private(set) var flowers: [TreeFlower] = []

    private var randomSource: SeededRandomGenerator
    /// 0 to 1: how mature the tree is. Limbs fan wider and stretch longer, but each branch keeps its place in the growth order.
    private let growth: CGFloat

    private static let maxDepth = 6
    private static let trunkLength: CGFloat = 230
    private static let maxDroop: CGFloat = 0.15

    init(seedText: String, growth: CGFloat = 0) {
        randomSource = SeededRandomGenerator(seedText: seedText)
        self.growth = min(max(growth, 0), 1)
        grow(
            parentID: nil,
            sproutFraction: 0,
            start: .zero,
            angle: -.pi / 2 + random(-0.05...0.05),
            length: Self.trunkLength,
            depth: 0,
            distanceFromRoot: 0
        )
    }

    private mutating func random(_ range: ClosedRange<CGFloat>) -> CGFloat {
        CGFloat.random(in: range, using: &randomSource)
    }

    /// How much longer than its base length a branch is drawn; the big limbs stretch the most so the crown reaches far out.
    private func stretch(atDepth depth: Int) -> CGFloat {
        switch depth {
        case 0: 1 + 0.4 * growth
        case 1...2: 1 + 1.4 * growth
        default: 1 + 0.5 * growth
        }
    }

    /// Adds one branch, its leaves, and then (recursively) the smaller branches that sprout from it.
    /// `length` is the base length; growth order uses it, so stretching never reshuffles which branch grows next.
    private mutating func grow(parentID: Int?, sproutFraction: CGFloat, start: CGPoint, angle: CGFloat, length: CGFloat, depth: Int, distanceFromRoot: CGFloat) {
        let drawnLength = length * stretch(atDepth: depth)
        let end = CGPoint(x: start.x + cos(angle) * drawnLength, y: start.y + sin(angle) * drawnLength)

        // Push the curve's middle sideways a little so branches aren't ruler-straight.
        let bend = random(-0.15...0.15) * drawnLength
        let control = CGPoint(
            x: (start.x + end.x) / 2 - sin(angle) * bend,
            y: (start.y + end.y) / 2 + cos(angle) * bend
        )

        let branch = TreeBranch(
            id: branches.count,
            parentID: parentID,
            sproutFraction: sproutFraction,
            depth: depth,
            start: start,
            control: control,
            end: end,
            distanceFromRoot: distanceFromRoot
        )
        branches.append(branch)
        addLeaves(to: branch)

        guard depth < Self.maxDepth else {
            addFlowerIfLucky(to: branch)
            return
        }

        let childCount = depth == 0 ? 3 : Int.random(in: 2...3, using: &randomSource)
        let fanWidth: CGFloat = depth == 0 ? 1.7 + 0.9 * growth : 1.2 + 0.4 * growth
        for index in 0..<childCount {
            let fraction = CGFloat(index) / CGFloat(childCount - 1)
            var childAngle = angle - fanWidth / 2 + fanWidth * fraction + random(-0.2...0.2)
            // Lean a little back toward the sky so the crown grows up and out, not down.
            childAngle += (-.pi / 2 - childAngle) * 0.12
            // Keep wide-spread limbs from drooping much below level (0 points right, -pi points left).
            childAngle = min(max(childAngle, -.pi - Self.maxDroop), Self.maxDroop)

            // The middle child carries on from the tip; the others sprout partway along.
            let isLeader = index == childCount / 2
            let sproutPoint: CGFloat = isLeader ? 1 : (depth == 0 ? random(0.8...0.95) : random(0.5...0.9))

            grow(
                parentID: branch.id,
                sproutFraction: sproutPoint,
                start: branch.point(at: sproutPoint),
                angle: childAngle,
                length: length * random(0.66...0.8),
                depth: depth + 1,
                distanceFromRoot: distanceFromRoot + length * sproutPoint
            )
        }
    }

    private mutating func addLeaves(to branch: TreeBranch) {
        guard branch.depth >= 1 else { return }

        let leafCount = branch.depth >= 4 ? 4 : 3
        for index in 0..<leafCount {
            let t = 0.35 + 0.65 * CGFloat(index) / CGFloat(leafCount - 1)
            let isTip = index == leafCount - 1
            let side: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            let tilt = isTip ? random(-0.25...0.25) : side * random(0.6...1.1)
            leaves.append(TreeLeaf(
                branchID: branch.id,
                position: branch.point(at: t),
                angle: branch.direction(at: t) + tilt,
                length: random(18...28),
                isShaded: random(0...1) < 0.4,
                onlyOnTips: branch.depth < 3
            ))
        }
    }

    private mutating func addFlowerIfLucky(to branch: TreeBranch) {
        guard random(0...1) < 0.08 else { return }
        flowers.append(TreeFlower(
            branchID: branch.id,
            position: branch.end,
            size: random(10...14),
            rotation: random(0...(.pi))
        ))
    }
}
