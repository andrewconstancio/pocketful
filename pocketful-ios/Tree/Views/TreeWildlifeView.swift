import SwiftUI

/// Butterflies, falling leaves and petals, and drifting pollen drawn just in front of the tree.
/// Butterflies and leaves live in tree coordinates, so they stay around the branches when the user pans or zooms.
struct TreeWildlifeView: View {
    let viewport: TreeViewport
    let showsButterflies: Bool
    /// Petals only fall once the tree has flowers.
    let showsPetals: Bool

    /// Freezes everything when the user has turned on Reduce Motion in Settings.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// One butterfly looping around a spot in the canopy. `anchor` and `range` are fractions of the tree's size.
    private struct Butterfly {
        let anchor: CGPoint
        let range: CGSize
        let speed: Double
        let phase: Double
        let color: Color
    }

    private static let butterflies = [
        Butterfly(anchor: CGPoint(x: 0.3, y: 0.3), range: CGSize(width: 0.18, height: 0.1), speed: 0.35, phase: 0, color: .flowerCenter),
        Butterfly(anchor: CGPoint(x: 0.7, y: 0.45), range: CGSize(width: 0.15, height: 0.12), speed: 0.28, phase: 2.1, color: .waterBlue),
        Butterfly(anchor: CGPoint(x: 0.55, y: 0.18), range: CGSize(width: 0.2, height: 0.08), speed: 0.22, phase: 4.3, color: .flowerPetalShade)
    ]

    private let fallingLeafCount = 8
    private let pollenCount = 18

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                drawPollen(in: context, size: size, time: time)
                drawFallingLeaves(in: context, time: time)
                if showsButterflies {
                    for butterfly in Self.butterflies {
                        drawButterfly(butterfly, in: context, time: time)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Keeps things readable at any zoom: they grow with the tree, but never tiny or huge.
    private func screenSize(treeUnits: CGFloat, minimum: CGFloat, maximum: CGFloat) -> CGFloat {
        min(max(treeUnits * viewport.pointsPerUnit, minimum), maximum)
    }

    private func treePoint(xFraction: CGFloat, yFraction: CGFloat) -> CGPoint {
        CGPoint(
            x: viewport.bounds.minX + viewport.bounds.width * xFraction,
            y: viewport.bounds.minY + viewport.bounds.height * yFraction
        )
    }

    // MARK: - Butterflies

    private func drawButterfly(_ butterfly: Butterfly, in context: GraphicsContext, time: Double) {
        let loop = time * butterfly.speed + butterfly.phase
        // Two different speeds on x and y make a wandering figure-eight instead of a circle; the fast term adds flutter.
        let position = treePoint(
            xFraction: butterfly.anchor.x + butterfly.range.width * CGFloat(sin(loop)),
            yFraction: butterfly.anchor.y + butterfly.range.height * CGFloat(sin(loop * 1.7)) + 0.008 * CGFloat(sin(time * 5 + butterfly.phase))
        )
        let screen = viewport.screenPoint(for: position)
        let wing = screenSize(treeUnits: 5, minimum: 8, maximum: 16)
        guard CGRect(origin: .zero, size: viewport.size).insetBy(dx: -wing * 2, dy: -wing * 2).contains(screen) else { return }

        var body = context
        body.translateBy(x: screen.x, y: screen.y)
        // Leans the way it's flying.
        body.rotate(by: .radians(cos(loop) * 0.35))

        // Squashing the wings sideways looks like flapping.
        var wings = body
        wings.scaleBy(x: 0.2 + 0.8 * abs(sin(time * 11 + butterfly.phase)), y: 1)
        var upperWings = Path()
        var lowerWings = Path()
        for side in [-1, 1] as [CGFloat] {
            upperWings.addEllipse(in: CGRect(x: side > 0 ? 0 : -wing, y: -wing * 0.85, width: wing, height: wing * 0.85))
            lowerWings.addEllipse(in: CGRect(x: side > 0 ? 0 : -wing * 0.7, y: -wing * 0.05, width: wing * 0.7, height: wing * 0.6))
        }
        wings.fill(lowerWings, with: .color(butterfly.color.opacity(0.75)))
        wings.fill(upperWings, with: .color(butterfly.color))

        body.fill(
            Path(roundedRect: CGRect(x: -wing * 0.1, y: -wing * 0.6, width: wing * 0.2, height: wing * 1.1), cornerRadius: wing * 0.1),
            with: .color(.textPrimary.opacity(0.6))
        )
    }

    // MARK: - Falling leaves and petals

    /// A few leaves and petals let go of the canopy, drift down with the wind, and fade out at the ground.
    private func drawFallingLeaves(in context: GraphicsContext, time: Double) {
        let leafLength = screenSize(treeUnits: 16, minimum: 6, maximum: 24)
        for index in 0..<fallingLeafCount {
            let duration = 12 + PseudoRandom.value(index + 10) * 8
            let elapsed = time + PseudoRandom.value(index + 20) * duration
            let fallNumber = Int(elapsed / duration)
            let progress = CGFloat(elapsed.truncatingRemainder(dividingBy: duration) / duration)

            // Each fall starts from a new spot in the canopy.
            let seed = index * 1000 + fallNumber
            let start = treePoint(
                xFraction: 0.15 + 0.7 * CGFloat(PseudoRandom.value(seed)),
                yFraction: 0.15 + 0.3 * CGFloat(PseudoRandom.value(seed + 1))
            )
            let sway = viewport.bounds.width * 0.03 * CGFloat(sin(time * 1.2 + Double(index)))
            let windDrift = viewport.bounds.width * 0.1 * progress
            let position = CGPoint(x: start.x + sway + windDrift, y: start.y + (0 - start.y) * progress)
            let screen = viewport.screenPoint(for: position)

            var leaf = context
            leaf.opacity = min(progress / 0.1, 1) * min((1 - progress) / 0.15, 1) * 0.85
            leaf.translateBy(x: screen.x, y: screen.y)
            leaf.rotate(by: .radians(sin(time * 1.5 + Double(index) * 2) * 1.2))

            switch index % 3 {
            case 0:
                leaf.fill(leafShape(length: leafLength), with: .color(.leafGreen))
            case 1:
                leaf.fill(leafShape(length: leafLength), with: .color(.leafShade))
            default:
                guard showsPetals else { continue }
                let petal = leafLength * 0.5
                leaf.fill(Path(ellipseIn: CGRect(x: -petal / 2, y: -petal * 0.3, width: petal, height: petal * 0.6)), with: .color(.flowerPetal))
            }
        }
    }

    /// A pointed oval leaf, centered on (0, 0).
    private func leafShape(length: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: -length / 2))
        path.addQuadCurve(to: CGPoint(x: 0, y: length / 2), control: CGPoint(x: length * 0.4, y: 0))
        path.addQuadCurve(to: CGPoint(x: 0, y: -length / 2), control: CGPoint(x: -length * 0.4, y: 0))
        return path
    }

    // MARK: - Pollen

    /// Tiny glowing specks that float upward and twinkle.
    private func drawPollen(in context: GraphicsContext, size: CGSize, time: Double) {
        var pollen = context
        for index in 0..<pollenCount {
            let speed = 8 + PseudoRandom.value(index + 300) * 10
            let travel = Double(size.height) + 40
            let risen = (time * speed + PseudoRandom.value(index + 400) * travel).truncatingRemainder(dividingBy: travel)
            let y = size.height + 20 - CGFloat(risen)
            let x = CGFloat(PseudoRandom.value(index + 500)) * size.width + CGFloat(sin(time * 0.5 + Double(index))) * 20

            let twinkle = 0.5 + 0.5 * sin(time * 2 + Double(index) * 3)
            let edgeFade = min(max(y / 60, 0), 1) * min(max((size.height - y) / 60, 0), 1)
            pollen.opacity = (0.35 + 0.55 * twinkle) * edgeFade

            let radius = 1.2 + CGFloat(PseudoRandom.value(index + 600)) * 1.4
            pollen.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)), with: .color(.sunGlow))
        }
    }
}
