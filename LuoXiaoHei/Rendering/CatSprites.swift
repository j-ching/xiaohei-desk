import AppKit
import ImageIO

enum CatSprites {
    static let designW: CGFloat = 220
    static let designH: CGFloat = 240

    private enum Eyes: Int { case halfClosed, closed, left, right, up, down }

    private enum Action: Int, CaseIterable {
        case dangling, tucked, falling, pounce, sleeping, inhale, typeLeft, typeRight

        var baseline: CGFloat {
            switch self {
            case .dangling, .tucked: return 438
            case .falling: return 429
            case .pounce: return 432
            case .sleeping, .inhale: return 407
            case .typeLeft, .typeRight: return 419
            }
        }
    }

    private struct FrontFrames {
        let neutral: CGImage
        let surprised: CGImage
        let delighted: CGImage
        let relaxed: CGImage
        let eyes: [CGImage?]
        let head: CGImage?
    }

    private struct Sprites {
        let front: FrontFrames?
        let walk: [CGImage]
        let actions: [CGImage?]
        let typingEyes: [CGImage?]
    }

    private static let frontCrop = CGRect(x: 95, y: 4, width: 282, height: 435)
    private static let eyeCrop = CGRect(x: 178, y: 91, width: 85, height: 42)
    private static let actionCrop = CGRect(x: 24, y: 10, width: 395, height: 431)
    private static let typingEyeCrop = CGRect(x: 170, y: 167, width: 99, height: 44)
    private static let black = loadSprites(color: "black")
    private static let white = loadSprites(color: "white")

    private static func loadSprites(color: String) -> Sprites {
        let walkAtlas = loadAtlas(named: "walk-\(color)")
        let walkCrop = CGRect(x: 89, y: 8, width: 290, height: 426)
        let walk = (0..<8).compactMap { tile($0, from: walkAtlas, crop: walkCrop) }
        let actionAtlas = loadAtlas(named: "actions-\(color)")
        let actions = Action.allCases.map { tile($0.rawValue, from: actionAtlas, crop: actionCrop) }
        let typingEyes = [Action.typeLeft, .typeRight].map {
            tile($0.rawValue, from: actionAtlas, crop: typingEyeCrop)
        }
        return Sprites(front: loadFront(color: color), walk: walk, actions: actions, typingEyes: typingEyes)
    }

    private static func loadFront(color: String) -> FrontFrames? {
        let atlas = loadAtlas(named: "front-\(color)")
        guard let neutral = tile(0, from: atlas, crop: frontCrop),
              let surprised = tile(5, from: atlas, crop: frontCrop),
              let delighted = tile(6, from: atlas, crop: frontCrop),
              let relaxed = tile(7, from: atlas, crop: frontCrop) else { return nil }

        let vertical = loadAtlas(named: "front-gaze-\(color)")
        let eyes = (1...4).map { tile($0, from: atlas, crop: eyeCrop) }
            + [3, 4].map { tile($0, from: vertical, crop: eyeCrop) }
        let head = tile(0, from: atlas, crop: CGRect(x: 113, y: 4, width: 216, height: 160))
        return FrontFrames(neutral: neutral, surprised: surprised, delighted: delighted,
                           relaxed: relaxed, eyes: eyes, head: head)
    }

    @discardableResult
    static func draw(_ pose: CatPose, in ctx: CGContext, box: CGRect) -> Bool {
        let sprites = pose.whiteHair ? white : black
        let drewSprite: Bool
        switch pose.mode {
        case .walk: drewSprite = drawWalk(pose, frames: sprites.walk, in: ctx, box: box)
        case .sit, .petted: drewSprite = drawFront(pose, frames: sprites.front, in: ctx, box: box)
        case .sleep, .typing, .play, .fall, .drag:
            drewSprite = drawAction(pose, sprites: sprites, in: ctx, box: box)
        }
        if drewSprite { return true }
        return drawFront(CatPose(), frames: sprites.front ?? black.front ?? white.front, in: ctx, box: box)
    }

    static func statusIcon() -> NSImage? {
        guard let head = black.front?.head else {
            return NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "罗小黑")
        }
        let width: CGFloat = 18
        let height = width * CGFloat(head.height) / CGFloat(head.width)
        return NSImage(cgImage: head, size: NSSize(width: width, height: height))
    }

    private static func loadAtlas(named name: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let atlas = CGImageSourceCreateImageAtIndex(source, 0, nil),
              atlas.width == 1774, atlas.height == 887 else { return nil }
        return atlas
    }

    // Crop each tile at the same position so that shared artwork stays registered.
    private static func tile(_ index: Int, from atlas: CGImage?, crop: CGRect) -> CGImage? {
        guard let atlas else { return nil }
        let x = (index % 4) * atlas.width / 4
        let y = (index / 4) * atlas.height / 2
        return atlas.cropping(to: crop.offsetBy(dx: CGFloat(x), dy: CGFloat(y)))
    }

    private static func drawWalk(_ pose: CatPose, frames: [CGImage], in ctx: CGContext, box: CGRect) -> Bool {
        guard frames.count == 8, pose.walkPhase.isFinite else { return false }
        let turns = pose.walkPhase / (2 * .pi)
        let progress = turns - floor(turns)
        let index = min(Int(progress * CGFloat(frames.count)), frames.count - 1)
        let frame = frames[index]

        let designScale = min(box.width / designW, box.height / designH)
        let pixelScale = 230 * designScale / CGFloat(frame.height)
        // The atlas faces left and its torso is 122 pixels from the cropped left edge.
        let rect = CGRect(x: -122 * pixelScale, y: 3 * designScale,
                          width: CGFloat(frame.width) * pixelScale, height: CGFloat(frame.height) * pixelScale)
        ctx.saveGState()
        ctx.translateBy(x: box.midX, y: box.minY)
        if pose.facing > 0 { ctx.scaleBy(x: -1, y: 1) }
        ctx.interpolationQuality = .high
        ctx.draw(frame, in: rect)
        ctx.restoreGState()
        return true
    }

    private static func drawFront(_ pose: CatPose, frames: FrontFrames?, in ctx: CGContext, box: CGRect) -> Bool {
        guard let frames else { return false }
        let body: CGImage
        var eyes: Eyes?
        let breath: CGFloat
        if pose.mode == .sit {
            body = frames.neutral
            eyes = idleEyes(pose)
            breath = 1 + sin(pose.stateTime * 1.85) * 0.008
        } else {
            switch pose.stateTime {
            case ..<0.20: body = frames.surprised
            case ..<1.15: body = frames.delighted
            case ..<1.50: body = frames.relaxed
            default: body = frames.neutral
            }
            breath = 1
        }

        let designScale = min(box.width / designW, box.height / designH)
        let pixelScale = 230 * designScale / frontCrop.height
        let frontAnchorX: CGFloat = 221
        let bodyRect = CGRect(x: (frontCrop.minX - frontAnchorX) * pixelScale, y: 3 * designScale,
                              width: frontCrop.width * pixelScale, height: frontCrop.height * pixelScale)
        ctx.saveGState()
        ctx.translateBy(x: box.midX, y: box.minY)
        ctx.scaleBy(x: pose.squashX, y: pose.squashY * breath)
        ctx.interpolationQuality = .high
        ctx.draw(body, in: bodyRect)
        if let eyes, let patch = frames.eyes[eyes.rawValue] {
            // Image tiles use top-left coordinates, while AppKit draws upward from the floor.
            let rect = CGRect(x: (eyeCrop.minX - frontAnchorX) * pixelScale,
                              y: bodyRect.maxY - (eyeCrop.maxY - frontCrop.minY) * pixelScale,
                              width: eyeCrop.width * pixelScale, height: eyeCrop.height * pixelScale)
            ctx.draw(patch, in: rect)
        }
        ctx.restoreGState()
        return true
    }

    private static func drawAction(_ pose: CatPose, sprites: Sprites, in ctx: CGContext, box: CGRect) -> Bool {
        let action: Action
        switch pose.mode {
        case .drag: action = pose.stateTime < 0.16 ? .dangling : .tucked
        case .fall: action = .falling
        case .sleep: action = sin(pose.stateTime * 1.6) > 0.65 ? .inhale : .sleeping
        case .play: action = .pounce
        case .typing: action = sin(pose.typePhase) >= 0 ? .typeLeft : .typeRight
        case .sit, .walk, .petted: return false
        }
        guard let image = sprites.actions[action.rawValue] else { return false }

        let designScale = min(box.width / designW, box.height / designH)
        let pixelScale = 0.49 * designScale
        let isDragged = pose.mode == .drag
        let facing: CGFloat = pose.mode == .play && pose.facing > 0 ? -1 : 1
        let centerX: CGFloat = 221
        let artRect = CGRect(x: actionCrop.minX - centerX, y: action.baseline - actionCrop.maxY,
                             width: actionCrop.width, height: actionCrop.height)
        ctx.saveGState()
        ctx.translateBy(x: box.midX + pose.wiggleX * designScale,
                        y: box.minY + (isDragged ? 8 : 4) * designScale)
        ctx.scaleBy(x: pixelScale * pose.squashX * facing, y: pixelScale * pose.squashY)
        if isDragged {
            // Swing the dangling body around the scruff while keeping that point registered.
            let scruff: CGFloat = 348
            ctx.translateBy(x: 0, y: scruff)
            ctx.rotate(by: 0.055 * sin(pose.stateTime * 5))
            ctx.translateBy(x: 0, y: -scruff)
        }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: artRect)

        if pose.mode == .typing {
            // The two hand poses also have open and closed eyes. Keep the blink on its own timing.
            let closed = pose.blink < 0.35
            if closed != (action == .typeRight), let eyes = sprites.typingEyes[closed ? 1 : 0] {
                let rect = CGRect(x: typingEyeCrop.minX - centerX, y: action.baseline - typingEyeCrop.maxY,
                                  width: typingEyeCrop.width, height: typingEyeCrop.height)
                ctx.draw(eyes, in: rect)
            }
        }
        ctx.restoreGState()
        return true
    }

    private static func idleEyes(_ pose: CatPose) -> Eyes? {
        if pose.blink < 0.22 { return .closed }
        if pose.blink < 0.78 { return .halfClosed }

        let horizontal = abs(pose.eyeDX)
        let vertical = abs(pose.eyeDY)
        guard max(horizontal, vertical) >= 0.24 else { return nil }
        if horizontal >= vertical { return pose.eyeDX < 0 ? .left : .right }
        return pose.eyeDY < 0 ? .down : .up
    }
}
