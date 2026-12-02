import AppKit

// MARK: - Preview rendering (QA)

func renderPreviews(to dir: String) {
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let scale: CGFloat = 2
    let w = Int(220 * scale), h = Int(264 * scale)

    var sit = CatPose(); sit.mode = .sit
    var walk = CatPose(); walk.mode = .walk; walk.walkPhase = 1.1
    var sleep = CatPose(); sleep.mode = .sleep; sleep.blink = 0
    var typing = CatPose(); typing.mode = .typing; typing.typePhase = 1.2
    var petted = CatPose(); petted.mode = .petted; petted.stateTime = 0.5
    var play = CatPose(); play.mode = .play; play.squashY = 0.9; play.squashX = 1.07
    var fall = CatPose(); fall.mode = .fall; fall.squashY = 1.1; fall.squashX = 0.94
    var drag = CatPose(); drag.mode = .drag; drag.stateTime = 0.24; drag.squashY = 1.05
    var blinkPose = CatPose(); blinkPose.mode = .sit; blinkPose.blink = 0
    var sitWhite = CatPose(); sitWhite.mode = .sit; sitWhite.whiteHair = true
    var walkWhite = walk; walkWhite.whiteHair = true

    let items: [(String, CatPose, [Particle])] = [
        ("sit", sit, []),
        ("walk", walk, []),
        ("sleep", sleep, [Particle(kind: .zzz, x: 70, y: 128, age: 0.8, life: 2.6)]),
        ("typing", typing, []),
        ("petted", petted, [Particle(kind: .heart, x: 52, y: 190, age: 0.3, life: 1.6),
                            Particle(kind: .heart, x: 110, y: 242, age: 0.5, life: 1.6),
                            Particle(kind: .bubble, x: 184, y: 150, age: 0.2, life: 1.4)]),
        ("play", play, [Particle(kind: .sparkle, x: 40, y: 210, age: 0.2, life: 0.8)]),
        ("fall", fall, [Particle(kind: .sweat, x: 170, y: 180, age: 0.2, life: 1.0)]),
        ("drag", drag, []),
        ("blink", blinkPose, []),
        ("sit-white", sitWhite, []),
        ("walk-white", walkWhite, []),
    ]

    for (name, pose, particles) in items {
        for (bgName, bg) in [("light", NSColor(calibratedRed: 0.95, green: 0.94, blue: 0.91, alpha: 1)),
                             ("dark", NSColor(calibratedRed: 0.09, green: 0.10, blue: 0.12, alpha: 1))] {
            guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { continue }
            ctx.setFillColor(bg.cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
            CatSprites.draw(pose, in: ctx, box: CGRect(x: 0, y: 0, width: CatSprites.designW * scale,
                                                     height: CatSprites.designH * scale))
            ctx.saveGState()
            ctx.scaleBy(x: scale, y: scale)
            for p in particles { PetEffects.drawParticle(p, in: ctx) }
            ctx.restoreGState()
            writePNG(ctx, path: "\(dir)/\(name)-\(bgName).png")
        }
    }

    guard let ctx = CGContext(data: nil, width: 128, height: 128, bitsPerComponent: 8,
                              bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    ctx.setFillColor(NSColor(calibratedRed: 0.95, green: 0.94, blue: 0.91, alpha: 1).cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: 128, height: 128))
    HeixiuSprite.draw(squish: 1, in: ctx, box: CGRect(x: 0, y: 0, width: 128, height: 128))
    writePNG(ctx, path: "\(dir)/heixiu.png")
    print("previews written to \(dir)")
}

private func writePNG(_ ctx: CGContext, path: String) {
    guard let image = ctx.makeImage() else { return }
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else { return }
    try? data.write(to: URL(fileURLWithPath: path))
}
