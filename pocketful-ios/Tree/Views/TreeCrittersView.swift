import SwiftUI

/// Two squirrels and a rabbit that hop across the hill under the tree, stopping partway to sit and look around.
struct TreeCrittersView: View {
    let viewport: TreeViewport

    /// Freezes the animals when the user has turned on Reduce Motion in Settings.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Kind {
        case squirrel
        case rabbit
    }

    /// One animal's route. It crosses the hill once every `crossingDuration` seconds, turning around each time.
    private struct Critter {
        let kind: Kind
        let crossingDuration: Double
        /// Staggers the animals so they don't all start at once.
        let timeOffset: Double
        /// How far along the crossing it stops to sit, from 0 to 1.
        let restSpot: Double
        /// Body length in screen points.
        let size: CGFloat
    }

    private static let critters = [
        Critter(kind: .squirrel, crossingDuration: 18, timeOffset: 0, restSpot: 0.35, size: 15),
        Critter(kind: .rabbit, crossingDuration: 38, timeOffset: 17, restSpot: 0.62, size: 17),
        Critter(kind: .squirrel, crossingDuration: 22, timeOffset: 9, restSpot: 0.7, size: 13)
    ]

    /// Share of each crossing spent sitting still.
    private static let restShare = 0.25

    /// Where an animal is partway through a crossing.
    private struct Pose {
        /// 0 at the start of the route, 1 at the end.
        let routeFraction: Double
        /// How far through its rest it is, from 0 to 1, or nil while it's hopping.
        let restProgress: Double?
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let ground = TreeHill(viewport: viewport)
                guard ground.isVisible else { return }
                for critter in Self.critters {
                    draw(critter, in: context, size: size, ground: ground, time: time)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ critter: Critter, in context: GraphicsContext, size: CGSize, ground: TreeHill, time: Double) {
        let elapsed = time + critter.timeOffset
        let crossingIndex = Int(elapsed / critter.crossingDuration)
        let pose = pose(for: critter, at: elapsed.truncatingRemainder(dividingBy: critter.crossingDuration) / critter.crossingDuration)

        // The route runs past both screen edges (measured from the trunk), so animals wander off and come back later.
        let routeLength = size.width * 1.7
        let goingRight = crossingIndex.isMultiple(of: 2)
        let distanceFromStart = routeLength * CGFloat(pose.routeFraction)
        let x = ground.root.x + (goingRight ? -routeLength / 2 + distanceFromStart : routeLength / 2 - distanceFromStart)
        // Grows a little when zoomed in so the animals don't look tiny next to a giant trunk.
        let scale = critter.size * min(max(sqrt(viewport.camera.scale), 1), 2)
        guard x > -scale * 2, x < size.width + scale * 2 else { return }

        let hopLength = scale * (critter.kind == .rabbit ? 1.4 : 1)
        let hopHeight = scale * (critter.kind == .rabbit ? 0.5 : 0.15)
        let hopPhase = Double(distanceFromStart / hopLength).truncatingRemainder(dividingBy: 1) * .pi
        let lift = pose.restProgress == nil ? hopHeight * CGFloat(sin(hopPhase)) : 0
        let groundY = ground.top(at: x) + 1

        // A soft shadow that shrinks as the animal leaves the ground.
        let shadowWidth = scale * (0.9 - 0.3 * lift / max(hopHeight, 1))
        context.fill(
            Path(ellipseIn: CGRect(x: x - shadowWidth / 2, y: groundY - scale * 0.06, width: shadowWidth, height: scale * 0.12)),
            with: .color(.textPrimary.opacity(0.1))
        )

        var animal = context
        animal.translateBy(x: x, y: groundY - lift)
        animal.scaleBy(x: scale, y: scale)
        var facingRight = goingRight
        if let restProgress = pose.restProgress {
            // Glances back the way it came for a moment while resting.
            if restProgress > 0.4 && restProgress < 0.6 { facingRight.toggle() }
        } else {
            // Nose up while rising, nose down while landing.
            let tilt = critter.kind == .rabbit ? 0.25 : 0.1
            animal.rotate(by: .radians(-tilt * cos(hopPhase) * (goingRight ? 1 : -1)))
        }
        if !facingRight {
            animal.scaleBy(x: -1, y: 1)
        }

        switch (critter.kind, pose.restProgress) {
        case (.squirrel, nil):
            drawRunningSquirrel(in: animal, hopPhase: hopPhase)
        case (.squirrel, let restProgress?):
            drawSittingSquirrel(in: animal, restProgress: restProgress)
        case (.rabbit, nil):
            drawHoppingRabbit(in: animal, hopPhase: hopPhase)
        case (.rabbit, let restProgress?):
            drawSittingRabbit(in: animal, restProgress: restProgress)
        }
    }

    /// Splits a crossing into hop, sit, hop, so the rest lands at `restSpot` along the route.
    private func pose(for critter: Critter, at cycleProgress: Double) -> Pose {
        let moveShare = 1 - Self.restShare
        let restStart = critter.restSpot * moveShare
        if cycleProgress < restStart {
            return Pose(routeFraction: cycleProgress / moveShare, restProgress: nil)
        }
        if cycleProgress < restStart + Self.restShare {
            return Pose(routeFraction: critter.restSpot, restProgress: (cycleProgress - restStart) / Self.restShare)
        }
        return Pose(routeFraction: (cycleProgress - Self.restShare) / moveShare, restProgress: nil)
    }

    // MARK: - Squirrel

    // Shapes below are drawn facing right, in units of body length, with (0, 0) at the feet.

    private func drawRunningSquirrel(in context: GraphicsContext, hopPhase: Double) {
        var tail = Path()
        let wave = CGFloat(sin(hopPhase * 2)) * 0.08
        tail.move(to: CGPoint(x: -0.35, y: -0.35))
        tail.addQuadCurve(to: CGPoint(x: -0.75, y: -1.0 + wave), control: CGPoint(x: -0.95, y: -0.4))
        tail.addQuadCurve(to: CGPoint(x: -0.4, y: -1.1 + wave), control: CGPoint(x: -0.6, y: -1.35 + wave))
        context.stroke(tail, with: .color(.squirrelFur.opacity(0.85)), style: StrokeStyle(lineWidth: 0.32, lineCap: .round))

        var body = Path(ellipseIn: CGRect(x: -0.45, y: -0.6, width: 0.8, height: 0.5))
        body.addEllipse(in: CGRect(x: -0.42, y: -0.4, width: 0.35, height: 0.35))
        body.addEllipse(in: CGRect(x: 0.18, y: -0.18, width: 0.15, height: 0.15))
        body.addEllipse(in: CGRect(x: 0.2, y: -0.8, width: 0.4, height: 0.4))
        body.move(to: CGPoint(x: 0.3, y: -0.74))
        body.addLine(to: CGPoint(x: 0.36, y: -0.95))
        body.addLine(to: CGPoint(x: 0.45, y: -0.77))
        body.closeSubpath()
        context.fill(body, with: .color(.squirrelFur))

        drawEye(in: context, at: CGPoint(x: 0.48, y: -0.64))
    }

    private func drawSittingSquirrel(in context: GraphicsContext, restProgress: Double) {
        // Quick tail flicks while it sits.
        var tailContext = context
        tailContext.translateBy(x: -0.2, y: -0.1)
        tailContext.rotate(by: .radians(sin(restProgress * .pi * 8) * 0.12))
        var tail = Path()
        tail.move(to: .zero)
        tail.addQuadCurve(to: CGPoint(x: -0.3, y: -1.0), control: CGPoint(x: -0.55, y: -0.3))
        tail.addQuadCurve(to: CGPoint(x: 0.05, y: -1.15), control: CGPoint(x: -0.2, y: -1.35))
        tailContext.stroke(tail, with: .color(.squirrelFur.opacity(0.85)), style: StrokeStyle(lineWidth: 0.32, lineCap: .round))

        var body = Path(ellipseIn: CGRect(x: -0.28, y: -0.85, width: 0.46, height: 0.85))
        body.addEllipse(in: CGRect(x: -0.08, y: -1.15, width: 0.4, height: 0.4))
        body.addEllipse(in: CGRect(x: 0.08, y: -0.62, width: 0.14, height: 0.12))
        body.move(to: CGPoint(x: 0.02, y: -1.08))
        body.addLine(to: CGPoint(x: 0.08, y: -1.3))
        body.addLine(to: CGPoint(x: 0.17, y: -1.11))
        body.closeSubpath()
        context.fill(body, with: .color(.squirrelFur))

        drawEye(in: context, at: CGPoint(x: 0.2, y: -0.98))
    }

    // MARK: - Rabbit

    private func drawHoppingRabbit(in context: GraphicsContext, hopPhase: Double) {
        // Ears sweep back further at the top of each hop.
        let earSweep = CGFloat(sin(hopPhase)) * 0.25
        var body = Path(ellipseIn: CGRect(x: -0.5, y: -0.65, width: 0.9, height: 0.6))
        body.addEllipse(in: CGRect(x: -0.5, y: -0.5, width: 0.45, height: 0.45))
        body.addEllipse(in: CGRect(x: 0.23, y: -0.14, width: 0.18, height: 0.12))
        body.addEllipse(in: CGRect(x: 0.23, y: -0.86, width: 0.38, height: 0.32))
        body.addPath(ear(length: 0.5), transform: CGAffineTransform(translationX: 0.32, y: -0.8).rotated(by: -2.3 - earSweep))
        body.addPath(ear(length: 0.46), transform: CGAffineTransform(translationX: 0.38, y: -0.8).rotated(by: -2.1 - earSweep))
        context.fill(body, with: .color(.rabbitFur))

        context.fill(Path(ellipseIn: CGRect(x: -0.64, y: -0.57, width: 0.24, height: 0.24)), with: .color(.flowerPetal))
        drawEye(in: context, at: CGPoint(x: 0.5, y: -0.73))
    }

    private func drawSittingRabbit(in context: GraphicsContext, restProgress: Double) {
        // Nibbles with small head bobs and twitches one ear now and then.
        let nibble = CGFloat(abs(sin(restProgress * .pi * 10))) * 0.03
        let twitch = restProgress > 0.7 && restProgress < 0.8 ? CGFloat(sin(restProgress * .pi * 60)) * 0.15 : 0

        var body = Path(ellipseIn: CGRect(x: -0.35, y: -0.75, width: 0.65, height: 0.75))
        body.addEllipse(in: CGRect(x: 0.07, y: -1.01 + nibble, width: 0.36, height: 0.32))
        body.addPath(ear(length: 0.55), transform: CGAffineTransform(translationX: 0.18, y: -0.95 + nibble).rotated(by: -.pi / 2 - 0.2))
        body.addPath(ear(length: 0.52), transform: CGAffineTransform(translationX: 0.26, y: -0.95 + nibble).rotated(by: -.pi / 2 + 0.15 + twitch))
        context.fill(body, with: .color(.rabbitFur))

        context.fill(Path(ellipseIn: CGRect(x: -0.47, y: -0.3, width: 0.24, height: 0.24)), with: .color(.flowerPetal))
        drawEye(in: context, at: CGPoint(x: 0.33, y: -0.88 + nibble))
    }

    /// A long rabbit ear lying along the x-axis, starting at (0, 0).
    private func ear(length: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: 0, y: -0.065, width: length, height: 0.13))
    }

    private func drawEye(in context: GraphicsContext, at center: CGPoint) {
        let radius: CGFloat = 0.04
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
            with: .color(.textPrimary.opacity(0.8))
        )
    }
}
