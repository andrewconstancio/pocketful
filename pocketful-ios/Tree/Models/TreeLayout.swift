import SwiftUI

/// Where one reflection sits on the tree: the tip of the branch that grew with it.
struct TreeMarker: Identifiable {
    let reflection: TreeReflection
    let position: CGPoint

    var id: String { reflection.id }
}

/// The part of the user's tree that has grown so far, turned into ready-to-draw shapes.
///
/// The full tree is always generated the same way from the seed. Each tree slot handed out unlocks the next few branches,
/// and each reflection sits on the branches its saved slot unlocked. As the tree grows its limbs fan wider and reach farther, carrying older markers with them.
struct TreeLayout {
    /// Every branch, root, and trunk-base outline in one path; they all wind the same way, so overlaps fill solid.
    let branchesPath: Path
    /// A round cap at the base of each branch so joints look smooth.
    let jointsPath: Path
    /// The darker side of each branch, root, and the trunk base, in one path so overlaps don't get darker.
    let barkShadePath: Path
    /// Thin lines along the thicker branches, drawn when zoomed in.
    let barkGrainPath: Path
    /// The dark outer ring of each knot on the trunk.
    let knotRingsPath: Path
    /// The lighter middle of each knot.
    let knotCentersPath: Path
    let litLeavesPath: Path
    let shadedLeavesPath: Path
    let leafVeinsPath: Path
    let petalsPath: Path
    let flowerCentersPath: Path
    let markers: [TreeMarker]
    /// The area the visible tree covers, used to fit it on screen.
    let bounds: CGRect

    /// Branches a brand-new tree starts with, so it's a sapling instead of a bare stick.
    static let starterBranchCount = 7
    static let branchesPerReflection = 2
    /// Bigger means the limbs take more reflections to fan out and stretch fully.
    private static let growthRate: CGFloat = 50
    /// How much thicker the trunk and big limbs can get on a fully grown tree (2 means up to 3 times as thick).
    private static let maxGirthBoost: CGFloat = 2
    /// How thin a branch gets at a tip with nothing growing past it.
    private static let tipWidth: CGFloat = 2

    /// `grownSlotCount` is how many tree slots the user has been given, which sets how big the tree is.
    init(seedText: String, reflections: [TreeReflection], grownSlotCount: Int) {
        // Eases from 0 toward 1, so the first reflections widen the tree the most and it slowly levels off.
        let growth = 1 - exp(-CGFloat(grownSlotCount) / Self.growthRate)
        let skeleton = TreeSkeleton(seedText: seedText, growth: growth)
        let growthOrder = skeleton.branches.sorted { $0.distanceFromRoot < $1.distanceFromRoot }
        let visibleCount = min(growthOrder.count, Self.starterBranchCount + grownSlotCount * Self.branchesPerReflection)
        let visibleBranches = Array(growthOrder.prefix(visibleCount))

        var hasVisibleChild = Array(repeating: false, count: skeleton.branches.count)
        var isVisible = Array(repeating: false, count: skeleton.branches.count)
        var continuingChild: [TreeBranch?] = Array(repeating: nil, count: skeleton.branches.count)
        for branch in visibleBranches {
            isVisible[branch.id] = true
            if let parentID = branch.parentID {
                hasVisibleChild[parentID] = true
                if branch.continuesParent {
                    continuingChild[parentID] = branch
                }
            }
        }
        let (startWidths, endWidths) = Self.branchWidths(for: visibleBranches, branchCount: skeleton.branches.count, growth: growth)

        var branches = Path()
        var joints = Path()
        var barkShade = Path()
        var barkGrain = Path()
        for branch in visibleBranches {
            let startWidth = startWidths[branch.id]
            let endWidth = endWidths[branch.id]
            branches.addPath(TreeBark.outline(of: branch, startWidth: startWidth, endWidth: endWidth))
            // Fade the shading where it would otherwise end in a hard edge: where a side branch overlaps its parent,
            // or where a branch carries on but its shading switches to the other side.
            let shadedSide = TreeBark.shadedSide(of: branch)
            let fadesIn = branch.parentID.map { !branch.continuesParent || TreeBark.shadedSide(of: skeleton.branches[$0]) != shadedSide } ?? false
            let fadesOut = continuingChild[branch.id].map { TreeBark.shadedSide(of: $0) != shadedSide } ?? false
            barkShade.addPath(TreeBark.shade(of: branch, startWidth: startWidth, endWidth: endWidth, fadesIn: fadesIn, fadesOut: fadesOut))
            barkGrain.addPath(TreeBark.grain(of: branch, startWidth: startWidth, endWidth: endWidth, seedText: seedText))
            // The trunk has no parent to join, and a round cap there would poke below the ground.
            guard branch.parentID != nil else { continue }
            let baseRadius = startWidth / 2
            joints.addEllipse(in: CGRect(x: branch.start.x - baseRadius, y: branch.start.y - baseRadius, width: startWidth, height: startWidth))
        }

        // The trunk is always the first branch to grow, and is always visible.
        let trunk = growthOrder[0]
        let trunkWidth = startWidths[trunk.id]
        let trunkEndWidth = endWidths[trunk.id]
        let roots = TreeBark.roots(trunkWidth: trunkWidth, seedText: seedText)
        for root in roots {
            branches.addPath(TreeBark.outline(of: root.shape, startWidth: root.startWidth, endWidth: root.endWidth))
            barkShade.addPath(TreeBark.shade(of: root.shape, startWidth: root.startWidth, endWidth: root.endWidth))
        }
        branches.addPath(TreeBark.flare(of: trunk, startWidth: trunkWidth, endWidth: trunkEndWidth))
        barkShade.addPath(TreeBark.flareShade(of: trunk, startWidth: trunkWidth, endWidth: trunkEndWidth))
        branchesPath = branches
        jointsPath = joints
        barkShadePath = barkShade
        barkGrainPath = barkGrain
        (knotRingsPath, knotCentersPath) = TreeBark.knots(on: trunk, startWidth: trunkWidth, endWidth: trunkEndWidth, seedText: seedText)

        var litLeaves = Path()
        var shadedLeaves = Path()
        var veins = Path()
        var boundsPoints = visibleBranches.flatMap { [$0.start, $0.end] } + roots.map(\.shape.end)
        for leaf in skeleton.leaves where isVisible[leaf.branchID] {
            if leaf.onlyOnTips && hasVisibleChild[leaf.branchID] { continue }
            let placement = CGAffineTransform(translationX: leaf.position.x, y: leaf.position.y).rotated(by: leaf.angle)
            if leaf.isShaded {
                shadedLeaves.addPath(Self.leafShape(length: leaf.length), transform: placement)
            } else {
                litLeaves.addPath(Self.leafShape(length: leaf.length), transform: placement)
            }
            veins.move(to: leaf.position)
            veins.addLine(to: CGPoint(x: leaf.length * 0.85, y: 0).applying(placement))
            boundsPoints.append(CGPoint(x: leaf.length, y: 0).applying(placement))
        }
        litLeavesPath = litLeaves
        shadedLeavesPath = shadedLeaves
        leafVeinsPath = veins

        var petals = Path()
        var flowerCenters = Path()
        for flower in skeleton.flowers where isVisible[flower.branchID] {
            for petalIndex in 0..<5 {
                let petalAngle = flower.rotation + CGFloat(petalIndex) * 2 * .pi / 5
                let placement = CGAffineTransform(translationX: flower.position.x, y: flower.position.y).rotated(by: petalAngle)
                petals.addEllipse(in: CGRect(x: 0, y: -flower.size * 0.3, width: flower.size, height: flower.size * 0.6), transform: placement)
            }
            let centerRadius = flower.size * 0.25
            flowerCenters.addEllipse(in: CGRect(x: flower.position.x - centerRadius, y: flower.position.y - centerRadius, width: centerRadius * 2, height: centerRadius * 2))
        }
        petalsPath = petals
        flowerCentersPath = flowerCenters

        let slotCount = max(grownSlotCount, (reflections.map(\.treeSlot).max() ?? -1) + 1)
        let markerPositions = Self.markerPositions(slotCount: slotCount, seedText: seedText, skeleton: skeleton, growthOrder: growthOrder)
        markers = reflections.map { reflection in
            TreeMarker(reflection: reflection, position: markerPositions[reflection.treeSlot])
        }

        let minX = boundsPoints.map(\.x).min() ?? -100
        let maxX = boundsPoints.map(\.x).max() ?? 100
        let minY = boundsPoints.map(\.y).min() ?? -300
        let maxY = boundsPoints.map(\.y).max() ?? 0
        bounds = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY).insetBy(dx: -30, dy: -30)
    }

    /// How wide each visible branch is at its start and its tip. Widths are handed down from the trunk,
    /// so every branch starts exactly as wide as its parent is where it sprouts and the wood flows without steps or lumps.
    private static func branchWidths(for visibleBranches: [TreeBranch], branchCount: Int, growth: CGFloat) -> (start: [CGFloat], end: [CGFloat]) {
        // Count how many visible branches hang off each branch; busier branches get thicker.
        // Children always grow after their parent, so walking backwards adds each child before its parent is read.
        var descendantCounts = Array(repeating: 0, count: branchCount)
        var children = Array(repeating: [TreeBranch](), count: branchCount)
        for branch in visibleBranches.reversed() {
            guard let parentID = branch.parentID else { continue }
            descendantCounts[parentID] += descendantCounts[branch.id] + 1
            children[parentID].append(branch)
        }

        func naturalWidth(of branchID: Int) -> CGFloat {
            let carried = CGFloat(descendantCounts[branchID])
            // As the tree matures, branches holding up a lot of the tree thicken the most; twigs stay slender.
            let girth = 1 + maxGirthBoost * growth * carried / (carried + 10)
            return 2 + 2.4 * sqrt(carried + 1) * girth
        }

        var startWidths = Array(repeating: CGFloat(0), count: branchCount)
        var endWidths = Array(repeating: CGFloat(0), count: branchCount)
        // Parents always come before their children here, so each branch's start width is set before it's read.
        for branch in visibleBranches {
            if branch.parentID == nil {
                startWidths[branch.id] = naturalWidth(of: branch.id)
            }
            let startWidth = startWidths[branch.id]
            let endWidth: CGFloat
            if let continuing = children[branch.id].first(where: \.continuesParent) {
                // Stay thick enough that no side branch is wider than this one where it sprouts.
                let neededForSideBranches = children[branch.id]
                    .filter { !$0.continuesParent }
                    .map { startWidth - (startWidth - naturalWidth(of: $0.id)) / $0.sproutFraction }
                    .max() ?? 0
                endWidth = min(startWidth, max(naturalWidth(of: continuing.id), neededForSideBranches))
            } else {
                // Nothing carries on from the tip yet, so taper to a twig-thin point.
                endWidth = min(startWidth * 0.4, tipWidth)
            }
            endWidths[branch.id] = endWidth

            for child in children[branch.id] {
                let widthAtSprout = startWidth + (endWidth - startWidth) * child.sproutFraction
                startWidths[child.id] = child.continuesParent ? widthAtSprout : min(naturalWidth(of: child.id), widthAtSprout)
            }
        }
        return (startWidths, endWidths)
    }

    /// Where each slot's marker sits, indexed by slot. Each slot takes the branch tip, out of those unlocked by then,
    /// that's farthest from every earlier slot's marker, so cards spread over the crown instead of bunching up.
    /// Picks are made on the fully grown tree so a marker stays on the same branch as the tree grows.
    private static func markerPositions(slotCount: Int, seedText: String, skeleton: TreeSkeleton, growthOrder: [TreeBranch]) -> [CGPoint] {
        guard slotCount > 0 else { return [] }
        let grownTree = TreeSkeleton(seedText: seedText, growth: 1)

        var positions: [CGPoint] = []
        var pickedTips: [CGPoint] = []
        var candidateIDs: [Int] = []
        var candidateTips: [CGPoint] = []
        // How close each candidate is to its nearest picked marker.
        var candidateSpacing: [CGFloat] = []
        // Skip the trunk, which has no room for a card at its tip.
        var nextCandidate = 1

        for slot in 0..<slotCount {
            let unlockedCount = starterBranchCount + (slot + 1) * branchesPerReflection
            guard unlockedCount <= growthOrder.count else {
                positions.append(overflowMarkerPosition(forSlot: slot, growthOrder: growthOrder))
                continue
            }
            while nextCandidate < unlockedCount {
                let id = growthOrder[nextCandidate].id
                let tip = grownTree.branches[id].end
                candidateIDs.append(id)
                candidateTips.append(tip)
                candidateSpacing.append(pickedTips.map { cardSpacing(tip, $0) }.min() ?? .infinity)
                nextCandidate += 1
            }

            // On a tie the newest branch wins, so the first marker sits on the branch it grew with.
            var best = 0
            for index in candidateSpacing.indices where candidateSpacing[index] >= candidateSpacing[best] {
                best = index
            }
            let pickedTip = candidateTips[best]
            pickedTips.append(pickedTip)
            for index in candidateSpacing.indices {
                candidateSpacing[index] = min(candidateSpacing[index], cardSpacing(candidateTips[index], pickedTip))
            }
            positions.append(skeleton.branches[candidateIDs[best]].end)
        }
        return positions
    }

    /// How far apart two cards centered on these points are, counted so a wide, short card needs more room sideways than up and down.
    private static func cardSpacing(_ first: CGPoint, _ second: CGPoint) -> CGFloat {
        let cardAspect = ReflectionCardView.size.width / ReflectionCardView.size.height
        return max(abs(first.x - second.x), abs(first.y - second.y) * cardAspect)
    }

    /// Once the tree is fully grown, extra slots spread over the existing branches.
    private static func overflowMarkerPosition(forSlot slot: Int, growthOrder: [TreeBranch]) -> CGPoint {
        // Step through the branches with a prime stride so these markers scatter instead of bunching up.
        let reusableCount = growthOrder.count - starterBranchCount
        let branch = growthOrder[starterBranchCount + (slot * 7919) % reusableCount]
        return branch.point(at: 0.5 + 0.4 * CGFloat(slot % 3) / 2)
    }

    /// A pointed leaf lying along the x-axis, with its stem at the origin.
    private static func leafShape(length: CGFloat) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addQuadCurve(to: CGPoint(x: length, y: 0), control: CGPoint(x: length * 0.45, y: -length * 0.4))
        path.addQuadCurve(to: .zero, control: CGPoint(x: length * 0.45, y: length * 0.4))
        return path
    }
}
