import SwiftUI

/// The sky, sun, clouds, birds, and hills behind the tree. Far-away things move less than the tree when the user pans or zooms, so the scene feels deep.
struct TreeSceneryView: View {
    let viewport: TreeViewport
    let showsBirds: Bool

    /// Freezes the scene when the user has turned on Reduce Motion in Settings.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// One drifting cloud. Positions are fractions of the screen; smaller clouds drift slower so they read as further away.
    private struct Cloud {
        let heightFraction: CGFloat
        let scale: CGFloat
        let speed: Double
        let startFraction: Double
    }

    /// Ordered far to near, so nearer clouds draw on top.
    private static let clouds = [
        Cloud(heightFraction: 0.07, scale: 0.45, speed: 2.5, startFraction: 0.35),
        Cloud(heightFraction: 0.34, scale: 0.55, speed: 3, startFraction: 0.85),
        Cloud(heightFraction: 0.22, scale: 0.7, speed: 4, startFraction: 0.55),
        Cloud(heightFraction: 0.11, scale: 1, speed: 6, startFraction: 0.1)
    ]

    /// Puffs that make up a cloud, as (x, y, radius) in fractions of the cloud's width.
    private static let cloudPuffs: [(x: CGFloat, y: CGFloat, radius: CGFloat)] = [
        (-0.3, 0, 0.2), (-0.08, -0.12, 0.28), (0.18, -0.05, 0.23), (0.36, 0.04, 0.15)
    ]

    /// Seconds between flocks of birds; they spend the first part of each cycle crossing the sky.
    private static let birdCycle: Double = 40

    var body: some View {
        // 30fps is plenty for slow motion like this and saves battery.
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let shift = cameraShift()
                drawSky(in: context, size: size)
                drawSun(in: context, size: size, shift: shift, time: time)
                drawClouds(in: context, size: size, shift: shift, time: time)
                if showsBirds {
                    drawBirds(in: context, size: size, shift: shift, time: time)
                }
                drawHills(in: context, size: size, shift: shift, time: time)
                drawBottomFade(in: context, size: size)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// How far the tree's base has moved on screen from where it sits when zoomed all the way out.
    private func cameraShift() -> CGSize {
        let resting = TreeViewport(size: viewport.size, bounds: viewport.bounds, camera: TreeCamera()).screenPoint(for: .zero)
        let current = viewport.screenPoint(for: .zero)
        return CGSize(width: current.x - resting.x, height: current.y - resting.y)
    }

    // MARK: - Sky

    /// Matches the app background at the top so it blends into the header, then fades to a soft haze.
    private func drawSky(in context: GraphicsContext, size: CGSize) {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [.appBackground, .skyHaze]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    private func drawSun(in context: GraphicsContext, size: CGSize, shift: CGSize, time: Double) {
        let center = CGPoint(
            x: size.width * 0.8 + shift.width * 0.03,
            y: size.height * 0.15 + min(shift.height * 0.03, size.height * 0.1)
        )
        let breathe = 1 + 0.05 * CGFloat(sin(time * 0.6))

        let glowRadius = 110 * breathe
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - glowRadius, y: center.y - glowRadius, width: glowRadius * 2, height: glowRadius * 2)),
            with: .radialGradient(
                Gradient(colors: [.sunGlow.opacity(0.55), .sunGlow.opacity(0)]),
                center: center,
                startRadius: 0,
                endRadius: glowRadius
            )
        )

        // Thin wedges that slowly turn, alternating long and short.
        var rays = Path()
        let rayCount = 12
        for index in 0..<rayCount {
            let angle = Double(index) / Double(rayCount) * 2 * .pi + time * 0.04
            let length = (index.isMultiple(of: 2) ? 62 : 48) * breathe
            rays.move(to: point(from: center, angle: angle - 0.05, distance: 30))
            rays.addLine(to: point(from: center, angle: angle, distance: length))
            rays.addLine(to: point(from: center, angle: angle + 0.05, distance: 30))
            rays.closeSubpath()
        }
        context.fill(rays, with: .color(.sunGlow.opacity(0.3)))

        let coreRadius: CGFloat = 22
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - coreRadius, y: center.y - coreRadius, width: coreRadius * 2, height: coreRadius * 2)),
            with: .color(.sunGlow)
        )
    }

    private func drawClouds(in context: GraphicsContext, size: CGSize, shift: CGSize, time: Double) {
        for cloud in Self.clouds {
            let width = 130 * cloud.scale
            // Clouds wrap around: once one drifts off the right edge it comes back on the left.
            let travel = Double(size.width + width * 2)
            let drift = cloud.startFraction * travel + time * cloud.speed + Double(shift.width * 0.1 * cloud.scale)
            let x = CGFloat(wrapped(drift, every: travel)) - width
            let y = size.height * cloud.heightFraction + min(shift.height * 0.08 * cloud.scale, size.height * 0.35)

            var puffs = Path()
            for puff in Self.cloudPuffs {
                let radius = puff.radius * width
                puffs.addEllipse(in: CGRect(x: x + puff.x * width - radius, y: y + puff.y * width - radius, width: radius * 2, height: radius * 2))
            }
            // A flat bottom so the puffs read as one cloud.
            puffs.addRoundedRect(
                in: CGRect(x: x - width * 0.45, y: y - width * 0.05, width: width * 0.9, height: width * 0.2),
                cornerSize: CGSize(width: width * 0.1, height: width * 0.1)
            )
            context.fill(puffs, with: .color(.cloudWhite.opacity(0.5 + 0.35 * cloud.scale)))
        }
    }

    /// Every so often a small flock flaps across the sky, alternating direction each time.
    private func drawBirds(in context: GraphicsContext, size: CGSize, shift: CGSize, time: Double) {
        let cycleIndex = Int(time / Self.birdCycle)
        let progress = wrapped(time, every: Self.birdCycle) / (Self.birdCycle * 0.45)
        guard progress < 1 else { return }

        let goingRight = cycleIndex.isMultiple(of: 2)
        let startX = goingRight ? -60 : size.width + 60
        let endX = goingRight ? size.width + 60 : -60
        let leadX = startX + (endX - startX) * CGFloat(progress)
        let baseY = size.height * (0.18 + 0.14 * CGFloat(PseudoRandom.value(cycleIndex))) + min(shift.height * 0.05, size.height * 0.2)
        let followerOffsets: [CGPoint] = [.zero, CGPoint(x: -24, y: 10), CGPoint(x: -42, y: -5)]

        var birds = Path()
        for (index, offset) in followerOffsets.enumerated() {
            let x = leadX + offset.x * (goingRight ? 1 : -1)
            let y = baseY + offset.y + CGFloat(sin(time * 1.5 + Double(index))) * 3
            let lift = CGFloat(sin(time * 9 + Double(index) * 1.7)) * 3.5 + 1
            birds.move(to: CGPoint(x: x - 7, y: y - lift))
            birds.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - 3, y: y - lift - 2))
            birds.addQuadCurve(to: CGPoint(x: x + 7, y: y - lift), control: CGPoint(x: x + 3, y: y - lift - 2))
        }
        context.stroke(birds, with: .color(.textPrimary.opacity(0.35)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
    }

    // MARK: - Hills

    /// Two far ridges that move slower than the tree, and a near mound the tree stands on.
    private func drawHills(in context: GraphicsContext, size: CGSize, shift: CGSize, time: Double) {
        let restingRootY = viewport.screenPoint(for: .zero).y - shift.height
        drawRidge(in: context, size: size, baseline: restingRootY + shift.height * 0.3 - 70, scroll: shift.width * 0.3, height: 22, color: .hillFar.opacity(0.55), phase: 1)
        drawRidge(in: context, size: size, baseline: restingRootY + shift.height * 0.55 - 36, scroll: shift.width * 0.55, height: 14, color: .hillFar, phase: 4)
        drawNearHill(in: context, size: size, time: time)
    }

    private func drawRidge(in context: GraphicsContext, size: CGSize, baseline: CGFloat, scroll: CGFloat, height: CGFloat, color: Color, phase: Double) {
        guard baseline - height < size.height else { return }
        var ridge = Path()
        ridge.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: CGFloat(0), through: size.width + 8, by: 8) {
            let worldX = Double(x - scroll)
            let rise = sin(worldX * 0.011 + phase) * 0.65 + sin(worldX * 0.027 + phase * 2) * 0.35
            ridge.addLine(to: CGPoint(x: x, y: baseline - height * CGFloat(rise)))
        }
        ridge.addLine(to: CGPoint(x: size.width + 8, y: size.height))
        ridge.closeSubpath()
        context.fill(ridge, with: .color(color))
    }

    /// A gentle mound peaking right under the tree, with grass tufts and a few tiny flowers.
    private func drawNearHill(in context: GraphicsContext, size: CGSize, time: Double) {
        let ground = TreeHill(viewport: viewport)
        guard ground.isVisible else { return }
        let root = ground.root

        var hill = Path()
        hill.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: CGFloat(0), through: size.width + 6, by: 6) {
            hill.addLine(to: CGPoint(x: x, y: ground.top(at: x)))
        }
        hill.addLine(to: CGPoint(x: size.width + 6, y: size.height))
        hill.closeSubpath()
        context.fill(hill, with: .color(.hillNear))

        // Tufts are spaced from the tree's base so they move with it when panning.
        var grass = Path()
        var petals = Path()
        var flowerCenters = Path()
        for index in -24...24 where abs(index) > 1 {
            let x = root.x + CGFloat(index) * 17 + CGFloat(PseudoRandom.value(index + 50) * 8)
            guard x > -10, x < size.width + 10 else { continue }
            let base = CGPoint(x: x, y: ground.top(at: x) + 2)
            let sway = CGFloat(sin(time * 1.4 + Double(x) * 0.05)) * 2
            let bladeHeight = 6 + CGFloat(PseudoRandom.value(index + 80) * 5)
            for lean in [-3, 0, 3] as [CGFloat] {
                grass.move(to: CGPoint(x: base.x + lean * 0.4, y: base.y))
                grass.addQuadCurve(
                    to: CGPoint(x: base.x + lean + sway, y: base.y - bladeHeight + abs(lean) * 0.6),
                    control: CGPoint(x: base.x + lean * 0.3, y: base.y - bladeHeight * 0.5)
                )
            }
            if index.isMultiple(of: 5) {
                let flower = CGPoint(x: base.x + 5 + sway * 0.5, y: base.y - bladeHeight - 1)
                for petal in 0..<5 {
                    let petalCenter = point(from: flower, angle: Double(petal) * 2 * .pi / 5, distance: 2)
                    petals.addEllipse(in: CGRect(x: petalCenter.x - 1.6, y: petalCenter.y - 1.6, width: 3.2, height: 3.2))
                }
                flowerCenters.addEllipse(in: CGRect(x: flower.x - 1.2, y: flower.y - 1.2, width: 2.4, height: 2.4))
            }
        }
        context.stroke(grass, with: .color(.leafShade.opacity(0.55)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        context.fill(petals, with: .color(.flowerPetal))
        context.fill(flowerCenters, with: .color(.flowerCenter))
    }

    /// Melts the bottom of the scene into the app background, so it blends into the tab bar area instead of ending in a hard edge.
    private func drawBottomFade(in context: GraphicsContext, size: CGSize) {
        let fadeHeight = min(110, size.height * 0.2)
        let top = size.height - fadeHeight
        context.fill(
            Path(CGRect(x: 0, y: top, width: size.width, height: fadeHeight)),
            with: .linearGradient(
                // Extra stops ease the fade in gently instead of a straight ramp.
                Gradient(stops: [
                    .init(color: .appBackground.opacity(0), location: 0),
                    .init(color: .appBackground.opacity(0.35), location: 0.4),
                    .init(color: .appBackground.opacity(0.8), location: 0.75),
                    .init(color: .appBackground, location: 1)
                ]),
                startPoint: CGPoint(x: 0, y: top),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    // MARK: - Helpers

    private func point(from center: CGPoint, angle: Double, distance: CGFloat) -> CGPoint {
        CGPoint(x: center.x + CGFloat(cos(angle)) * distance, y: center.y + CGFloat(sin(angle)) * distance)
    }

    /// Like `%`, but always returns a value from 0 up to `period`, even for negative numbers.
    private func wrapped(_ value: Double, every period: Double) -> Double {
        let remainder = value.truncatingRemainder(dividingBy: period)
        return remainder < 0 ? remainder + period : remainder
    }
}

/// The gentle mound the tree stands on, in screen points. Shared so the animals can hop along its top.
struct TreeHill {
    /// Where the base of the trunk is on screen.
    let root: CGPoint
    private let viewSize: CGSize

    init(viewport: TreeViewport) {
        root = viewport.screenPoint(for: .zero)
        viewSize = viewport.size
    }

    /// False when the user has zoomed or panned up into the branches and the ground is below the screen.
    var isVisible: Bool {
        root.y < viewSize.height + 10
    }

    /// The y position of the hill's surface at a given x.
    func top(at x: CGFloat) -> CGFloat {
        let distance = x - root.x
        let spread = viewSize.width * 0.9
        // Flat right under the tree so its base sits cleanly on top.
        let ripple = CGFloat(sin(Double(x) * 0.02)) * 4 * min(abs(distance) / 80, 1)
        return root.y + 3 + 50 * (distance / spread) * (distance / spread) + ripple
    }
}

/// Repeatable "random" numbers for background animations, so things land in the same spot every frame.
enum PseudoRandom {
    /// A number from 0 to 1 that's always the same for the same seed.
    static func value(_ seed: Int) -> Double {
        let value = sin(Double(seed) * 12.9898) * 43758.5453
        return value - floor(value)
    }
}
