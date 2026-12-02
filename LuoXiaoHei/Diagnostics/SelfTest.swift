import AppKit

// MARK: - Headless self test

private func checkLandingCrater() -> Bool {
    let brain = PetBrain()
    let floor: CGFloat = 24
    brain.updateBounds(WorldBounds(minX: -300, maxX: 900, floorY: floor))
    brain.placeAt(x: 50, floorY: floor)

    func step() { brain.update(dt: 1.0 / 60.0, mousePos: .zero, mouseSpeed: 0) }
    func drag(to x: CGFloat, height: CGFloat) {
        brain.enqueue(.dragBegan)
        brain.enqueue(.dragMoved(CGPoint(x: x, y: floor + height)))
        step()
    }
    func drop() {
        brain.enqueue(.dragEnded)
        step()
        for _ in 0..<120 where brain.state == .falling { step() }
    }

    drag(to: 50, height: 0)
    drop()
    guard brain.landingCrater == nil else { return false }
    drag(to: 140, height: 45)
    guard brain.landingCrater == nil else { return false }
    drop()
    guard let first = brain.landingCrater, first.position == CGPoint(x: 140, y: floor),
          first.frame.midX == 140, first.frame.minY == floor, first.age == 0 else { return false }

    drag(to: -90, height: 210)
    guard brain.landingCrater?.position == first.position else { return false }
    drop()
    guard let second = brain.landingCrater, second.position == CGPoint(x: -90, y: floor),
          second.frame.width > first.frame.width, second.age == 0 else { return false }
    for _ in 0..<240 { step() }
    return brain.landingCrater == nil
}

private func checkKeyGlyphs() -> Bool {
    guard let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true) else { return false }
    func decode(_ text: String, flags: CGEventFlags = []) -> Character? {
        let units = Array(text.utf16)
        event.flags = flags
        event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
        return InputMonitor.keyGlyph(from: event)
    }
    guard decode("a") == "a", decode("A", flags: .maskShift) == "A",
          decode("e\u{301}") == "é", decode("7") == "7", decode("?") == "?",
          decode("a", flags: .maskCommand) == nil, decode("a", flags: .maskControl) == nil,
          decode("\t") == nil, decode("\u{F700}") == nil, decode("ab") == nil else { return false }

    let brain = PetBrain()
    func step() { brain.update(dt: 1.0 / 30.0, mousePos: .zero, mouseSpeed: 0) }
    brain.enqueue(.keyDown(decode("A", flags: .maskShift)))
    step()
    guard let glyph = brain.particles.first, glyph.kind == .keyGlyph("A") else { return false }
    step()
    guard let moved = brain.particles.first, moved.x != glyph.x, moved.y > glyph.y else { return false }
    for _ in 0..<30 { step() }
    guard brain.particles.isEmpty else { return false }
    brain.enqueue(.keyDown("b"))
    step()
    guard brain.particles.first?.kind == .keyGlyph("b") else { return false }
    brain.configuration.typingReactive = false
    brain.enqueue(.keyDown("c"))
    step()
    return brain.particles.isEmpty
}

func runSelfTest() -> Never {
    guard checkLandingCrater() else {
        print("SELFTEST FAIL: landing crater placement, strength, or expiration")
        exit(1)
    }
    guard checkKeyGlyphs() else {
        print("SELFTEST FAIL: key glyph decoding or animation")
        exit(1)
    }
    let brain = PetBrain(configuration: PetConfiguration(activity: 1))
    brain.updateBounds(WorldBounds(minX: 0, maxX: 1440, floorY: 0))
    brain.placeAt(x: 720, floorY: 0)

    var visited = Set<PetState>()
    visited.insert(brain.state)
    var timeline: [String] = []
    brain.onStateChange = { _, new in
        visited.insert(new)
        timeline.append(new.rawValue)
    }

    let dt: CGFloat = 1.0 / 30.0
    var mouse = CGPoint(x: 2000, y: 2000)
    var heixiuSeen = false
    var particlesSeen = Set<Particle.Kind>()

    for frame in 0..<(180 * 30) {
        let t = CGFloat(frame) / 30.0
        if t >= 5 && t < 6 { brain.enqueue(.keyDown(nil)) }
        if t >= 10 && t < 10.04 { brain.enqueue(.click(count: 1)) }
        if t >= 13 && t < 13.04 { brain.enqueue(.click(count: 2)) }
        if t >= 16 && t < 16.04 { brain.enqueue(.dragBegan) }
        if t >= 16.1 && t < 17 { brain.enqueue(.dragMoved(CGPoint(x: 500, y: 400))) }
        if t >= 17 && t < 17.04 { brain.enqueue(.dragEnded) }
        if t >= 22 && t < 26 {
            mouse = CGPoint(x: brain.x + 40 + CGFloat(frame % 2) * 120, y: 120)
        } else {
            mouse = CGPoint(x: 2000, y: 2000)
        }
        brain.update(dt: dt, mousePos: mouse, mouseSpeed: t >= 22 && t < 26 ? 3600 : 0)
        if brain.hxActive { heixiuSeen = true }
        for p in brain.particles { particlesSeen.insert(p.kind) }
        if brain.y < -1 || brain.y > 3000 || brain.x < -100 || brain.x > 1600 {
            print("SELFTEST FAIL: out of bounds at t=\(t) x=\(brain.x) y=\(brain.y)")
            exit(1)
        }
    }

    let required: [PetState] = [.idle, .walk, .typing, .petted, .falling, .dragged, .play, .sleep]
    let missing = required.filter { !visited.contains($0) }
    print("visited states: \(visited.map(\.rawValue).sorted())")
    print("heixiu active: \(heixiuSeen), particles: \(particlesSeen.count) kinds")
    if !missing.isEmpty {
        print("SELFTEST FAIL: missing states \(missing.map(\.rawValue))")
        print("timeline: \(timeline.joined(separator: " "))")
        exit(1)
    }
    if !heixiuSeen {
        print("SELFTEST FAIL: heixiu never active")
        exit(1)
    }
    print("SELFTEST PASS")
    exit(0)
}
