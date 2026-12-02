import CoreGraphics
import Foundation
import ImageIO

enum HeixiuSprite {
    private static let image: CGImage? = {
        guard let url = Bundle.main.url(forResource: "heixiu", withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways as String: true,
            kCGImageSourceThumbnailMaxPixelSize as String: 320,
            kCGImageSourceShouldCacheImmediately as String: true,
        ] as [String: Any]
        guard let sprite = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }

        // Trim transparent padding while keeping the outer fur and tail clear of the crop.
        let width = CGFloat(sprite.width), height = CGFloat(sprite.height)
        let crop = CGRect(x: width * 0.078, y: height * 0.136, width: width * 0.867, height: height * 0.724)
        return sprite.cropping(to: crop.integral)
    }()

    static func draw(squish: CGFloat, in ctx: CGContext, box: CGRect) {
        guard let image else { return }
        let side = min(box.width, box.height)
        let width = side * 0.90
        let height = width * CGFloat(image.height) / CGFloat(image.width)

        ctx.saveGState()
        ctx.translateBy(x: box.midX, y: box.minY + side * 0.055)
        ctx.scaleBy(x: 1 + (1 - squish) * 0.20, y: squish)
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: -width / 2, y: 0, width: width, height: height))
        ctx.restoreGState()
    }
}
