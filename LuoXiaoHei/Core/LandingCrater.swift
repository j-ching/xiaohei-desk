import CoreGraphics

struct LandingCrater {
    static let duration: CGFloat = 2.8
    static let canvas = CGSize(width: 224, height: 80)

    let position: CGPoint
    let scale: CGFloat
    var age: CGFloat = 0

    init(position: CGPoint, speed: CGFloat, petSize: CGFloat) {
        self.position = position
        let strength = min(1, speed / 800)
        scale = (petSize / 150) * (0.65 + strength * 0.35)
    }

    var frame: CGRect {
        let width = Self.canvas.width * scale
        return CGRect(x: position.x - width / 2, y: position.y,
                      width: width, height: Self.canvas.height * scale)
    }
}
