import CoreGraphics

struct Particle {
    enum Kind: Hashable { case heart, zzz, sparkle, sweat, bubble, keyGlyph(Character) }
    var kind: Kind
    var x: CGFloat
    var y: CGFloat
    var age: CGFloat = 0
    var life: CGFloat
    var seed: CGFloat = CGFloat.random(in: 0...1)
    var velocity = CGVector.zero
}
