import SwiftUI

/// SayLess's state icons, drawn from the SVGs he sent (kept as the design
/// source in fork/icon/states/).
///
/// The art is stroke based on a 48 unit grid with 4 unit strokes and round caps,
/// and each file carries its own colour. Drawing them as shapes instead of
/// rasterising them keeps them crisp at menu bar size and lets one part of an
/// icon move on its own, which an image cannot do.
public enum SayLessInk {
    public static let quiet = Color(red: 0x26 / 255, green: 0x2C / 255, blue: 0x40 / 255)  // idle, paused
    public static let live = Color(red: 0x2F / 255, green: 0x63 / 255, blue: 0xE0 / 255)   // listening, thinking, working
    public static let error = Color(red: 0xCC / 255, green: 0x35 / 255, blue: 0x27 / 255)
    public static let done = Color(red: 0x1B / 255, green: 0x80 / 255, blue: 0x48 / 255)
    public static let ask = Color(red: 0xB4 / 255, green: 0x5F / 255, blue: 0x06 / 255)    // waiting for an answer
}

/// The speech bubble: a body with 8 unit corners and a tail at the bottom left.
public struct SayLessBubble: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let k = rect.width / 48
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * k, y: rect.minY + y * k)
        }
        var path = Path()
        path.move(to: p(13, 6))
        path.addLine(to: p(35, 6))
        path.addArc(tangent1End: p(43, 6), tangent2End: p(43, 14), radius: 8 * k)
        path.addLine(to: p(43, 27))
        path.addArc(tangent1End: p(43, 35), tangent2End: p(35, 35), radius: 8 * k)
        path.addLine(to: p(24, 35))
        path.addLine(to: p(15, 42))
        path.addLine(to: p(15, 35))
        path.addLine(to: p(13, 35))
        path.addArc(tangent1End: p(5, 35), tangent2End: p(5, 27), radius: 8 * k)
        path.addLine(to: p(5, 14))
        path.addArc(tangent1End: p(5, 6), tangent2End: p(13, 6), radius: 8 * k)
        path.closeSubpath()
        return path
    }
}

/// The question mark inside the bubble: the hook, then the dot.
public struct SayLessQuestion: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let k = rect.width / 48
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * k, y: rect.minY + y * k)
        }
        var path = Path()
        path.addArc(center: p(24, 16.2), radius: 4 * k,
                    startAngle: .degrees(180), endAngle: .degrees(35), clockwise: false)
        path.addQuadCurve(to: p(24, 22.1), control: p(27.2, 20.2))
        return path
    }
}

/// One state icon, animated. Every state is drawn on his 48 unit grid, so the
/// same view is right at 14 pt inside the mascot and at 28 pt standing alone.
public struct SayLessStateIcon: View {
    public let state: BuddyState
    public var size: CGFloat
    public var micLevel: Double
    public var reduceMotion: Bool

    @ViewState private var started = Date()

    public init(state: BuddyState, size: CGFloat = 20, micLevel: Double = 0, reduceMotion: Bool = false) {
        self.state = state
        self.size = size
        self.micLevel = micLevel
        self.reduceMotion = reduceMotion
    }

    private var still: Bool { reduceMotion || state == .idle || state == .paused || state == .waiting }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: still)) { timeline in
            Canvas { context, canvasSize in
                draw(context, canvasSize, timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .frame(width: size, height: size)
        .task(id: state) { started = Date() }
        .accessibilityLabel(Text(state.word.isEmpty ? "Idle" : state.word))
    }

    private func draw(_ ctx: GraphicsContext, _ s: CGSize, _ now: TimeInterval) {
        let k = s.width / 48
        let small = s.width < 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }
        let line = StrokeStyle(lineWidth: 4 * k, lineCap: .round, lineJoin: .round)
        let elapsed = now - started.timeIntervalSinceReferenceDate

        switch state {
        case .idle:
            var dot = Path()
            dot.addEllipse(in: CGRect(x: 18 * k, y: 18 * k, width: 12 * k, height: 12 * k))
            ctx.fill(dot, with: .color(SayLessInk.quiet))

        case .listening:
            // Five bars, as drawn: 8, 20, 34, 16 and 6 units tall. They follow the
            // microphone and, when it is quiet, breathe on their own.
            let base: [CGFloat] = [8, 20, 34, 16, 6]
            let xs: [CGFloat] = [8, 16, 24, 32, 40]
            for i in 0..<5 {
                var height = base[i]
                if !reduceMotion {
                    let wobble = sin(now * 5.6 + Double(i) * 0.9) * 0.22 + micLevel * 0.7
                    height = max(4, min(44, base[i] * CGFloat(1 + wobble)))
                }
                var bar = Path()
                bar.move(to: p(xs[i], 24 - height / 2))
                bar.addLine(to: p(xs[i], 24 + height / 2))
                ctx.stroke(bar, with: .color(SayLessInk.live), style: line)
            }

        case .thinking:
            // Three dots of 6, 4.5 and 3 units, pulsing in order.
            let dots: [(CGFloat, CGFloat, CGFloat)] = [(24, 12, 6), (36, 32.5, 4.5), (12, 32.5, 3)]
            for (i, dot) in dots.enumerated() {
                var scale: CGFloat = 1
                var alpha: Double = 1
                if !reduceMotion {
                    let wave = sin(now * 4.0 + Double(i) * 0.55)
                    scale = CGFloat(1 + 0.12 * wave)
                    alpha = 0.55 + 0.45 * (0.5 + 0.5 * wave)
                }
                let r = dot.2 * scale
                var path = Path()
                path.addEllipse(in: CGRect(x: (dot.0 - r) * k, y: (dot.1 - r) * k, width: 2 * r * k, height: 2 * r * k))
                ctx.fill(path, with: .color(SayLessInk.live.opacity(alpha)))
            }

        case .working:
            // The 18 unit arc with its gap, turning; the centre dot stays put.
            var arc = Path()
            arc.addArc(center: p(24, 24), radius: 18 * k,
                       startAngle: .degrees(-90), endAngle: .degrees(180), clockwise: false)
            let turn = reduceMotion ? 0 : (now * 360 / 0.9).truncatingRemainder(dividingBy: 360)
            ctx.drawLayer { layer in
                layer.translateBy(x: 24 * k, y: 24 * k)
                layer.rotate(by: .degrees(turn))
                layer.translateBy(x: -24 * k, y: -24 * k)
                layer.stroke(arc, with: .color(SayLessInk.live), style: line)
            }
            var core = Path()
            core.addEllipse(in: CGRect(x: 18 * k, y: 18 * k, width: 12 * k, height: 12 * k))
            ctx.fill(core, with: .color(SayLessInk.live))

        case .paused:
            for x in [CGFloat(16.5), CGFloat(31.5)] {
                var bar = Path()
                bar.move(to: p(x, 11))
                bar.addLine(to: p(x, 37))
                ctx.stroke(bar, with: .color(SayLessInk.quiet),
                           style: StrokeStyle(lineWidth: 6 * k, lineCap: .round))
            }

        case .error:
            // One shake, then still.
            var shift: CGFloat = 0
            if !reduceMotion, elapsed < 0.5 {
                shift = CGFloat(sin(elapsed * 52) * (1 - elapsed / 0.5) * 2.4) * k
            }
            ctx.drawLayer { layer in
                layer.translateBy(x: shift, y: 0)
                var ring = Path()
                ring.addEllipse(in: CGRect(x: 6 * k, y: 6 * k, width: 36 * k, height: 36 * k))
                layer.stroke(ring, with: .color(SayLessInk.error), style: line)
                // At 18 pt the X and the ring would touch, so it pulls in a unit.
                let a: CGFloat = small ? 19 : 18
                let b: CGFloat = small ? 29 : 30
                var cross = Path()
                cross.move(to: p(a, a))
                cross.addLine(to: p(b, b))
                cross.move(to: p(b, a))
                cross.addLine(to: p(a, b))
                layer.stroke(cross, with: .color(SayLessInk.error), style: line)
            }

        case .done:
            var ring = Path()
            ring.addEllipse(in: CGRect(x: 6 * k, y: 6 * k, width: 36 * k, height: 36 * k))
            ctx.stroke(ring, with: .color(SayLessInk.done), style: line)
            var check = Path()
            check.move(to: p(16, 24.5))
            check.addLine(to: p(21.5, 30))
            check.addLine(to: p(32, 18.5))
            let draw = reduceMotion ? 1 : CGFloat(max(0, min(1, elapsed / 0.35)))
            ctx.stroke(check.trimmedPath(from: 0, to: draw), with: .color(SayLessInk.done), style: line)

        case .waiting:
            // The bubble with its question mark. Still on purpose: it is the one
            // state where the next move is his.
            let frame = CGRect(x: 0, y: 0, width: s.width, height: s.height)
            let bubbleLine = StrokeStyle(lineWidth: (small ? 3.4 : 4) * k, lineCap: .round, lineJoin: .round)
            let questionLine = StrokeStyle(lineWidth: (small ? 3.2 : 3.5) * k, lineCap: .round)
            ctx.stroke(SayLessBubble().path(in: frame), with: .color(SayLessInk.ask), style: bubbleLine)
            ctx.stroke(SayLessQuestion().path(in: frame), with: .color(SayLessInk.ask), style: questionLine)
            var dot = Path()
            let r = 2.2 * k
            dot.addEllipse(in: CGRect(x: 24 * k - r, y: 28 * k - r, width: 2 * r, height: 2 * r))
            ctx.fill(dot, with: .color(SayLessInk.ask))
        }
    }
}

/// The landing ring, for the day the app stops using the mascot's tip to show
/// where a click will land. Not wired in: that choice is his.
public struct SayLessTargetRing: View {
    public var size: CGFloat
    public var color: Color

    public init(size: CGFloat = 26, color: Color = SayLessInk.live) {
        self.size = size
        self.color = color
    }

    public var body: some View {
        ZStack {
            Circle().strokeBorder(color.opacity(0.9), lineWidth: 1.5)
            Circle().fill(color).frame(width: 3, height: 3)
        }
        .frame(width: size, height: size)
    }
}
