import AppKit

final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class CatView: NSView {
    weak var brain: PetBrain?
    var onMouseDown: ((NSEvent) -> Void)?
    var onMouseDragged: ((NSEvent) -> Void)?
    var onMouseUp: ((NSEvent) -> Void)?
    var onRightClick: ((NSEvent) -> Void)?

    override var isFlipped: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { self }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, let brain else { return }
        let petH = bounds.height / 1.12
        let box = CGRect(x: 0, y: 0, width: bounds.width, height: petH)
        CatSprites.draw(brain.pose(), in: ctx, box: box)
        ctx.saveGState()
        ctx.scaleBy(x: bounds.width / CatSprites.designW, y: petH / CatSprites.designH)
        for p in brain.particles { PetEffects.drawParticle(p, in: ctx) }
        ctx.restoreGState()
    }

    override func mouseDown(with event: NSEvent) { onMouseDown?(event) }
    override func mouseDragged(with event: NSEvent) { onMouseDragged?(event) }
    override func mouseUp(with event: NSEvent) { onMouseUp?(event) }
    override func rightMouseDown(with event: NSEvent) { onRightClick?(event) }
}

final class HeixiuView: NSView {
    weak var brain: PetBrain?
    override var isFlipped: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, let brain else { return }
        HeixiuSprite.draw(squish: brain.hxSquish, in: ctx, box: bounds)
    }
}

final class CraterView: NSView {
    weak var brain: PetBrain?

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(dirtyRect)
        if let crater = brain?.landingCrater { CraterArt.draw(crater, in: ctx) }
    }
}
