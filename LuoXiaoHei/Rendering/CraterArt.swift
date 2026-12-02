import AppKit

enum CraterArt {
    private static let rim = path([
        (-66, 12), (-61, 19), (-48, 22), (-39, 28), (-23, 27), (-10, 31),
        (4, 29), (20, 31), (38, 27), (50, 26), (63, 20), (69, 14),
        (61, 9), (46, 7), (34, 3), (17, 5), (2, 2), (-14, 4),
        (-32, 3), (-48, 7), (-59, 8),
    ], closed: true)

    private static let opening = path([
        (-53, 14), (-44, 19), (-30, 22), (-18, 22), (-5, 25),
        (7, 23), (21, 25), (35, 22), (48, 20), (56, 14),
        (44, 10), (30, 9), (15, 7), (1, 9), (-15, 7), (-32, 8), (-45, 11),
    ], closed: true)

    private static let frontEdge = path([
        (-62, 11), (-48, 7), (-32, 3), (-14, 4), (2, 2), (17, 5),
        (34, 3), (46, 7), (62, 10), (54, 14), (44, 10), (30, 9),
        (15, 7), (1, 9), (-15, 7), (-32, 8), (-45, 11), (-53, 14),
    ], closed: true)

    private static let cracks = {
        let result = CGMutablePath()
        for points: [(CGFloat, CGFloat)] in [
            [(-56, 16), (-72, 19), (-79, 24), (-94, 25)],
            [(-72, 19), (-81, 16), (-87, 17)],
            [(-38, 24), (-46, 30), (-44, 34), (-53, 39)],
            [(-29, 8), (-43, 4), (-56, 3), (-66, 1.5)],
            [(57, 17), (73, 20), (80, 25), (95, 26)],
            [(73, 20), (83, 17), (90, 19)],
            [(31, 24), (40, 30), (38, 34), (48, 40)],
            [(36, 8), (50, 4), (65, 2)],
        ] {
            result.addPath(path(points))
        }
        return result
    }()

    private static let stones = path([(-1, 0), (-0.5, 0.9), (0.5, 1), (1, 0.2), (0.35, -0.5), (-0.6, -0.45)], closed: true)
    private static let depth = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                          colors: [color(0.32, 0.22, 0.20), color(0.12, 0.09, 0.13)] as CFArray,
                                          locations: nil)

    static func draw(_ crater: LandingCrater, in ctx: CGContext) {
        guard crater.age < LandingCrater.duration else { return }
        let fade = min(1, (LandingCrater.duration - crater.age) / 0.8)
        let unfold = min(1, crater.age / 0.16)
        let expansion = 1 - 0.52 * pow(1 - unfold, 3)

        ctx.saveGState()
        ctx.scaleBy(x: crater.scale, y: crater.scale)
        ctx.translateBy(x: LandingCrater.canvas.width / 2, y: 0)

        ctx.saveGState()
        ctx.scaleBy(x: expansion, y: expansion)
        ctx.setAlpha(fade)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        stroke(cracks, in: ctx, color(0.82, 0.68, 0.53, 0.70), width: 2.8)
        stroke(cracks, in: ctx, color(0.37, 0.25, 0.22), width: 1.15)
        fill(rim, in: ctx, color(0.66, 0.49, 0.36))
        stroke(rim, in: ctx, color(0.42, 0.29, 0.25), width: 1.5)

        ctx.saveGState()
        ctx.addPath(opening)
        ctx.clip()
        if let depth {
            ctx.drawLinearGradient(depth, start: CGPoint(x: 0, y: 7), end: CGPoint(x: 0, y: 25),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        } else {
            fill(opening, in: ctx, color(0.19, 0.14, 0.15))
        }
        ctx.restoreGState()
        stroke(opening, in: ctx, color(0.41, 0.26, 0.22), width: 1.2)
        fill(frontEdge, in: ctx, color(0.77, 0.60, 0.44))
        ctx.endTransparencyLayer()
        ctx.restoreGState()

        if crater.age < 0.55 { drawDebris(progress: crater.age / 0.55, in: ctx) }
        ctx.restoreGState()
    }

    private static func drawDebris(progress: CGFloat, in ctx: CGContext) {
        let arc = 4 * progress * (1 - progress)
        let fade = (1 - progress) * (1 - progress)
        let dust: [(origin: CGFloat, drift: CGFloat, lift: CGFloat, radius: CGFloat)] = [
            (-38, -53, 18, 7), (-50, -31, 29, 9), (-61, -37, 12, 6),
            (41, 47, 23, 8), (51, 31, 31, 7), (62, 36, 12, 6),
        ]
        for puff in dust {
            let radius = puff.radius * (0.6 + progress * 0.7)
            let x = puff.origin + puff.drift * progress
            let y = 11 + puff.lift * arc
            ctx.setFillColor(color(0.72, 0.59, 0.50, fade * 0.42))
            ctx.fillEllipse(in: CGRect(x: x - radius, y: y - radius * 0.7, width: radius * 2, height: radius * 1.4))
        }

        let chips: [(origin: CGFloat, drift: CGFloat, lift: CGFloat, radius: CGFloat)] = [
            (-39, -48, 34, 4.5), (-52, -51, 22, 3), (-31, -35, 46, 2.5),
            (35, 45, 39, 4), (51, 46, 20, 3.5), (42, 47, 31, 2.5),
        ]
        for chip in chips {
            ctx.saveGState()
            ctx.translateBy(x: chip.origin + chip.drift * progress, y: 13 + chip.lift * arc)
            ctx.rotate(by: chip.drift * progress * 0.045)
            ctx.scaleBy(x: chip.radius, y: chip.radius)
            fill(stones, in: ctx, color(0.53, 0.37, 0.29, 1 - progress))
            ctx.restoreGState()
        }
    }

    private static func path(_ points: [(CGFloat, CGFloat)], closed: Bool = false) -> CGPath {
        let result = CGMutablePath()
        result.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        if closed { result.closeSubpath() }
        return result
    }

    private static func fill(_ path: CGPath, in ctx: CGContext, _ color: CGColor) {
        ctx.setFillColor(color)
        ctx.addPath(path)
        ctx.fillPath()
    }

    private static func stroke(_ path: CGPath, in ctx: CGContext, _ color: CGColor, width: CGFloat) {
        ctx.setStrokeColor(color)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
    }

    private static func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(red: red, green: green, blue: blue, alpha: alpha)
    }
}
