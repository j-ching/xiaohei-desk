import AppKit

enum PetEffects {
    private static let earGreenDeep = NSColor(calibratedRed: 0.22, green: 0.48, blue: 0.22, alpha: 1)
    private static let keyColors = [
        NSColor(calibratedRed: 0.77, green: 0.93, blue: 0.74, alpha: 1),
        NSColor(calibratedRed: 1.00, green: 0.87, blue: 0.60, alpha: 1),
        NSColor(calibratedRed: 0.75, green: 0.90, blue: 0.99, alpha: 1),
        NSColor(calibratedRed: 0.96, green: 0.81, blue: 0.88, alpha: 1),
    ]
    private static let keyFont = NSFont.monospacedSystemFont(ofSize: 17, weight: .bold)

    private static func fill(_ ctx: CGContext, _ path: CGPath, _ color: NSColor) {
        ctx.addPath(path)
        ctx.setFillColor(color.cgColor)
        ctx.fillPath()
    }

    private static func stroke(_ ctx: CGContext, _ path: CGPath, _ color: NSColor, _ width: CGFloat) {
        ctx.addPath(path)
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }

    private static func star(_ ctx: CGContext, center: CGPoint, r: CGFloat, points: Int = 8, color: NSColor) {
        let p = CGMutablePath()
        for i in 0..<(points * 2) {
            let ang = CGFloat(i) * .pi / CGFloat(points) - .pi / 2
            let rad = i % 2 == 0 ? r : r * 0.45
            let pt = CGPoint(x: center.x + cos(ang) * rad, y: center.y + sin(ang) * rad)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        fill(ctx, p, color)
    }

    // MARK: - Particles

    static func drawParticle(_ p: Particle, in ctx: CGContext) {
        let t = p.age / p.life
        let alpha = t < 0.7 ? 1 : (1 - t) / 0.3
        ctx.saveGState()
        switch p.kind {
        case .heart:
            let s: CGFloat = 9 + p.seed * 5
            let x = p.x + sin(p.age * 3 + p.seed * 6) * 5
            ctx.translateBy(x: x, y: p.y)
            ctx.scaleBy(x: s / 10, y: s / 10)
            let heart = CGMutablePath()
            heart.move(to: CGPoint(x: 0, y: -6))
            heart.addCurve(to: CGPoint(x: -9, y: 0), control1: CGPoint(x: -5, y: -4), control2: CGPoint(x: -9, y: -3))
            heart.addCurve(to: CGPoint(x: -4.5, y: 8), control1: CGPoint(x: -9, y: 4), control2: CGPoint(x: -8, y: 8))
            heart.addCurve(to: CGPoint(x: 0, y: 4), control1: CGPoint(x: -2, y: 8), control2: CGPoint(x: 0, y: 6))
            heart.addCurve(to: CGPoint(x: 4.5, y: 8), control1: CGPoint(x: 0, y: 6), control2: CGPoint(x: 2, y: 8))
            heart.addCurve(to: CGPoint(x: 9, y: 0), control1: CGPoint(x: 8, y: 4), control2: CGPoint(x: 9, y: 4))
            heart.addCurve(to: CGPoint(x: 0, y: -6), control1: CGPoint(x: 9, y: -3), control2: CGPoint(x: 5, y: -4))
            fill(ctx, heart, NSColor(calibratedRed: 1, green: 0.44, blue: 0.65, alpha: alpha))
        case .zzz:
            let size = 14 + t * 14 + p.seed * 4
            let str = "z" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: size, weight: .heavy),
                .foregroundColor: earGreenDeep.withAlphaComponent(alpha * 0.9),
            ]
            str.draw(at: CGPoint(x: p.x + t * 14, y: p.y), withAttributes: attrs)
        case .sparkle:
            star(ctx, center: CGPoint(x: p.x, y: p.y), r: 6 + p.seed * 4, points: 4,
                 color: NSColor(calibratedRed: 1, green: 0.82, blue: 0.4, alpha: alpha))
        case .sweat:
            let drop = CGMutablePath()
            drop.move(to: CGPoint(x: p.x, y: p.y + 10))
            drop.addQuadCurve(to: CGPoint(x: p.x - 5, y: p.y), control: CGPoint(x: p.x - 6, y: p.y + 4))
            drop.addArc(center: CGPoint(x: p.x, y: p.y), radius: 5, startAngle: .pi, endAngle: 0, clockwise: true)
            drop.addQuadCurve(to: CGPoint(x: p.x, y: p.y + 10), control: CGPoint(x: p.x + 6, y: p.y + 4))
            fill(ctx, drop, NSColor(calibratedRed: 0.5, green: 0.82, blue: 1, alpha: alpha * 0.9))
        case .keyGlyph(let glyph):
            drawKeyGlyph(glyph, particle: p, progress: t, in: ctx)
        case .bubble:
            let text = "喵~" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 15, weight: .bold),
                .foregroundColor: NSColor(calibratedWhite: 0.1, alpha: 1),
            ]
            let textSize = text.size(withAttributes: attrs)
            let w = textSize.width + 20, h = textSize.height + 12
            let rect = CGRect(x: p.x - w / 2, y: p.y, width: w, height: h)
            ctx.setFillColor(NSColor(calibratedWhite: 0.98, alpha: alpha * 0.96).cgColor)
            ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 9, cornerHeight: 9, transform: nil))
            ctx.fillPath()
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: p.x - 5, y: p.y + 1))
            tail.addLine(to: CGPoint(x: p.x + 5, y: p.y + 1))
            tail.addLine(to: CGPoint(x: p.x - 2, y: p.y - 7))
            tail.closeSubpath()
            ctx.addPath(tail)
            ctx.fillPath()
            text.draw(at: CGPoint(x: rect.minX + 10, y: rect.minY + 6), withAttributes: attrs)
        }
        ctx.restoreGState()
    }

    private static func drawKeyGlyph(_ glyph: Character, particle p: Particle, progress: CGFloat, in ctx: CGContext) {
        let text = String(glyph) as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: keyFont,
            .foregroundColor: NSColor(calibratedRed: 0.13, green: 0.17, blue: 0.15, alpha: 1),
        ]
        let size = text.size(withAttributes: attributes)
        let width = max(24, size.width + 10)
        let rect = CGRect(x: -width / 2, y: -13, width: width, height: 26)
        let path = CGPath(roundedRect: rect, cornerWidth: 7, cornerHeight: 7, transform: nil)
        let color = keyColors[min(Int(p.seed * CGFloat(keyColors.count)), keyColors.count - 1)]
        let scale = 0.76 + 0.24 * min(1, progress / 0.14)
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: (p.velocity.dx > 0 ? -1 : 1) * progress * (0.16 + p.seed * 0.25))
        ctx.scaleBy(x: scale, y: scale)
        ctx.setAlpha(min(1, (1 - progress) * 2.7))
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        fill(ctx, path, color)
        stroke(ctx, path, NSColor(calibratedWhite: 0.12, alpha: 0.32), 1)
        text.draw(at: CGPoint(x: -size.width / 2, y: -size.height / 2), withAttributes: attributes)
        ctx.endTransparencyLayer()
    }
}
