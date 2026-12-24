import SwiftUI

/// SayLess's own state icons, drawn from the SVGs he sent (kept as the design
/// source in fork/icon/states/).
///
/// The art is stroke based on a 48 unit grid with 4 unit strokes and round caps,
/// and each file carries its own colour. Drawing them as shapes instead of
/// rasterising them keeps them crisp at menu bar size and lets one part of an
/// icon animate on its own, which an image cannot do.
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
struct SayLessQuestion: Shape {
    func path(in rect: CGRect) -> Path {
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

/// `waiting`: the bubble with its question mark. Deliberately still. It is the
/// one state where the app is doing nothing and the next move is the user's.
public struct SayLessWaitingGlyph: View {
    public init() {}

    public var body: some View {
        let k: CGFloat = 20.0 / 48.0   // the 48 unit grid at the 20 pt this is drawn at
        ZStack {
            SayLessBubble()
                .stroke(style: StrokeStyle(lineWidth: 4 * k, lineCap: .round, lineJoin: .round))
            SayLessQuestion()
                .stroke(style: StrokeStyle(lineWidth: 3.5 * k, lineCap: .round))
            Circle()
                .frame(width: 4.4 * k, height: 4.4 * k)
                .offset(y: 4 * k)
        }
        .foregroundStyle(SayLessInk.ask)
        .frame(width: 20, height: 20)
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
