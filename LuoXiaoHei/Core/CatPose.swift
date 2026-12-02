import CoreGraphics

struct CatPose {
    enum Mode { case sit, walk, sleep, typing, petted, play, fall, drag }
    var mode: Mode = .sit
    var stateTime: CGFloat = 0
    var facing: CGFloat = 1
    var blink: CGFloat = 1
    var eyeDX: CGFloat = 0
    var eyeDY: CGFloat = 0
    var walkPhase: CGFloat = 0
    var typePhase: CGFloat = 0
    var squashX: CGFloat = 1
    var squashY: CGFloat = 1
    var wiggleX: CGFloat = 0
    var whiteHair: Bool = false
}
