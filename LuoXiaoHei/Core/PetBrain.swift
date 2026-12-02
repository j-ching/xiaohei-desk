import CoreGraphics

enum PetState: String, CaseIterable {
    case idle, walk, sleep, typing, play, petted, falling, dragged
}

enum BrainEvent {
    case keyDown(Character?)
    case click(count: Int)
    case dragBegan
    case dragMoved(CGPoint)
    case dragEnded
    case summon(CGPoint)
}

struct WorldBounds {
    var minX: CGFloat = 0
    var maxX: CGFloat = 1440
    var floorY: CGFloat = 0
}

final class PetBrain {
    private(set) var state: PetState = .idle
    private(set) var stateTime: CGFloat = 0
    private(set) var x: CGFloat = 720
    private(set) var y: CGFloat = 0
    var facing: CGFloat = 1
    private(set) var particles: [Particle] = []
    private(set) var landingCrater: LandingCrater?
    private(set) var eyeDX: CGFloat = 0
    private(set) var eyeDY: CGFloat = 0

    // heixiu
    private(set) var hxActive = false
    private(set) var hxX: CGFloat = 780
    private(set) var hxY: CGFloat = 0
    private var hxVX: CGFloat = 0
    private var hxVY: CGFloat = 0
    private(set) var hxSquish: CGFloat = 1
    private var hxHopTimer: CGFloat = 2

    private var events: [BrainEvent] = []
    private var vx: CGFloat = 0
    private var vy: CGFloat = 0
    private var energy: CGFloat = 0
    private var quietTime: CGFloat = 0
    private var decisionTimer: CGFloat = 3
    private var targetX: CGFloat = 720
    private var walkPhase: CGFloat = 0
    private var typePhase: CGFloat = 0
    private var blinkTimer: CGFloat = 2.5
    private var blinkAnim: CGFloat = -1
    private var landTimer: CGFloat = 0
    private var playCooldown: CGFloat = 0
    private var zzzTimer: CGFloat = 0
    private var bounds = WorldBounds()
    var configuration: PetConfiguration

    init(configuration: PetConfiguration = PetConfiguration()) {
        self.configuration = configuration
    }

    var onStateChange: ((PetState, PetState) -> Void)?

    func enqueue(_ event: BrainEvent) { events.append(event) }
    func updateBounds(_ b: WorldBounds) {
        bounds = b
        x = min(max(x, b.minX + 40), b.maxX - 40)
        if state != .falling && state != .dragged { y = max(y, b.floorY) }
        hxX = min(max(hxX, b.minX + 20), b.maxX - 20)
    }
    func placeAt(x newX: CGFloat, floorY: CGFloat) {
        x = newX; y = floorY
        hxX = newX + 70; hxY = floorY
    }

    func update(dt: CGFloat, mousePos: CGPoint, mouseSpeed: CGFloat) {
        stateTime += dt
        quietTime += dt
        playCooldown = max(0, playCooldown - dt)
        landTimer = max(0, landTimer - dt)
        landingCrater?.age += dt
        if let age = landingCrater?.age, age >= LandingCrater.duration { landingCrater = nil }
        energy = max(0, energy - dt * 3)

        let eyeTargetX = max(-1, min(1, (mousePos.x - x) / 320))
        let eyeTargetY = max(-1, min(1, (mousePos.y - (y + 120)) / 320))
        let ease = min(1, dt * 10)
        eyeDX += (eyeTargetX - eyeDX) * ease
        eyeDY += (eyeTargetY - eyeDY) * ease

        blinkTimer -= dt
        if blinkTimer <= 0 && blinkAnim < 0 {
            blinkAnim = 0
            blinkTimer = CGFloat.random(in: 2.2...6.0)
        }
        if blinkAnim >= 0 {
            blinkAnim += dt
            if blinkAnim > 0.24 { blinkAnim = -1 }
        }

        for event in events { handle(event) }
        events.removeAll()

        transition(dt: dt, mousePos: mousePos, mouseSpeed: mouseSpeed)
        physics(dt: dt)
        updateHeixiu(dt: dt)
        updateParticles(dt: dt)
    }

    // MARK: - Events

    private func handle(_ event: BrainEvent) {
        switch event {
        case .keyDown(let glyph):
            quietTime = 0
            energy += 1
            if state == .sleep { setState(.idle) }
            if configuration.typingReactive && energy >= 6 &&
                (state == .idle || state == .walk) {
                setState(.typing)
            }
            if configuration.typingReactive, let glyph { spawnKeyGlyph(glyph) }
        case .click(let count):
            quietTime = 0
            if state == .dragged || state == .falling { return }
            if count >= 2 {
                spawnBubble()
                if configuration.heixiuEnabled {
                    hxActive = true
                    hxX = x + facing * 60
                    hxY = y + 40
                    hxVY = 320
                    hxVX = facing * 120
                }
            } else {
                setState(.petted)
                spawnBubble()
                for i in 0..<3 {
                    particles.append(Particle(kind: .heart,
                                              x: (i == 1 ? 110 : (i == 0 ? 40 : 180)) + CGFloat.random(in: -6...6),
                                              y: (i == 1 ? 244 : 200) + CGFloat.random(in: -6...6),
                                              life: 1.6))
                }
            }
        case .dragBegan:
            setState(.dragged)
        case .dragMoved(let p):
            if state == .dragged { x = p.x; y = p.y }
        case .dragEnded:
            if state == .dragged {
                vy = 0
                setState(.falling)
            }
        case .summon(let p):
            x = min(max(p.x, bounds.minX + 40), bounds.maxX - 40)
            y = max(p.y, bounds.floorY + 60)
            vy = 0
            setState(.falling)
        }
    }

    // MARK: - State machine

    private func setState(_ new: PetState) {
        guard new != state else { return }
        let old = state
        state = new
        stateTime = 0
        if new == .walk {
            walkPhase = 0
            targetX = CGFloat.random(in: (bounds.minX + 60)...(bounds.maxX - 60))
            if abs(targetX - x) < 80 {
                targetX = x + (targetX > x ? 160 : -160)
                targetX = min(max(targetX, bounds.minX + 60), bounds.maxX - 60)
            }
        }
        if new == .sleep { zzzTimer = 0.4 }
        onStateChange?(old, new)
    }

    private func transition(dt: CGFloat, mousePos: CGPoint, mouseSpeed: CGFloat) {
        if (state == .idle || state == .walk) && configuration.mouseInteractive && playCooldown <= 0 && mouseSpeed > 950 {
            let d = hypot(mousePos.x - x, mousePos.y - (y + 90))
            if d < 260 {
                playCooldown = 6
                facing = mousePos.x > x ? 1 : -1
                setState(.play)
                for _ in 0..<3 {
                    particles.append(Particle(kind: .sparkle,
                                              x: CGFloat.random(in: 50...170),
                                              y: CGFloat.random(in: 150...210),
                                              life: 0.8))
                }
                return
            }
        }
        switch state {
        case .idle:
            decisionTimer -= dt * CGFloat(0.4 + configuration.activity * 1.3)
            if decisionTimer <= 0 {
                decisionTimer = CGFloat.random(in: 2.5...6.5)
                let roll = Double.random(in: 0...1)
                if configuration.autoSleep && quietTime > 25 && roll < 0.35 {
                    setState(.sleep)
                } else if roll < 0.75 {
                    setState(.walk)
                }
            }
        case .walk:
            if configuration.typingReactive && energy >= 6 { setState(.typing); return }
            if abs(x - targetX) < 4 { setState(.idle) }
        case .typing:
            if energy < 2 { setState(.idle) }
        case .petted:
            if stateTime > 1.7 { setState(.idle) }
        case .play:
            if stateTime > 1.3 { setState(.idle) }
        case .sleep:
            break
        case .falling, .dragged:
            break
        }
    }

    private func physics(dt: CGFloat) {
        switch state {
        case .walk:
            let dir: CGFloat = targetX > x ? 1 : -1
            facing = dir
            let speed = configuration.walkSpeed
            let previousX = x
            x += dir * speed * dt
            if (dir > 0 && x >= targetX) || (dir < 0 && x <= targetX) {
                x = targetX
            }
            x = min(max(x, bounds.minX + 40), bounds.maxX - 40)
            // Scale the stride with the pet so that the gait follows its travel on screen.
            let travel = abs(x - previousX)
            walkPhase = (walkPhase + travel / max(configuration.petSize, 1) * 16.5)
                .truncatingRemainder(dividingBy: 2 * .pi)
            y = bounds.floorY
        case .falling:
            let previousY = y
            vy -= configuration.gravity * dt
            y += vy * dt
            if y <= bounds.floorY {
                y = bounds.floorY
                if previousY > bounds.floorY {
                    landingCrater = LandingCrater(position: CGPoint(x: x, y: y), speed: -vy,
                                                  petSize: configuration.petSize)
                }
                landTimer = 0.2
                setState(.idle)
                particles.append(Particle(kind: .sparkle, x: 70, y: 16, life: 0.4))
                particles.append(Particle(kind: .sparkle, x: 150, y: 16, life: 0.4))
            }
        case .typing:
            typePhase += dt * (6 + min(8, energy))
            y = bounds.floorY
            if Int(typePhase * 2) % 7 == 0 && particles.count < 30 && Double.random(in: 0...1) < 0.05 {
                particles.append(Particle(kind: .sparkle, x: CGFloat.random(in: 70...150), y: 70, life: 0.6))
            }
        case .sleep:
            zzzTimer -= dt
            if zzzTimer <= 0 {
                zzzTimer = 1.5
                particles.append(Particle(kind: .zzz, x: 70, y: 128, life: 2.6))
            }
            y = bounds.floorY
        case .idle, .petted, .play:
            y = bounds.floorY
        case .dragged:
            break
        }
    }

    private func updateHeixiu(dt: CGFloat) {
        guard configuration.heixiuEnabled else { hxActive = false; return }
        guard hxActive else { return }
        hxVY -= configuration.gravity * 0.75 * dt
        hxY += hxVY * dt
        hxX += hxVX * dt
        hxVX *= (1 - dt * 0.6)
        if hxX < bounds.minX + 20 { hxX = bounds.minX + 20; hxVX = abs(hxVX) }
        if hxX > bounds.maxX - 20 { hxX = bounds.maxX - 20; hxVX = -abs(hxVX) }
        if hxY <= bounds.floorY {
            hxY = bounds.floorY
            if abs(hxVY) > 60 {
                hxVY = -hxVY * 0.55
                hxSquish = 0.6
            } else {
                hxVY = 0
            }
        }
        hxSquish += (1 - hxSquish) * min(1, dt * 8)
        hxHopTimer -= dt
        if hxHopTimer <= 0 && hxY <= bounds.floorY + 1 {
            hxHopTimer = CGFloat.random(in: 2.5...6)
            hxVY = CGFloat.random(in: 180...300)
            let towardPet = x > hxX ? 1.0 : -1.0
            hxVX = towardPet * CGFloat.random(in: 30...110)
        }
        if abs(hxX - x) > 500 {
            hxVX += (x > hxX ? 1 : -1) * 40 * dt
        }
    }

    private func updateParticles(dt: CGFloat) {
        for i in particles.indices {
            particles[i].age += dt
            switch particles[i].kind {
            case .heart: particles[i].y += 34 * dt
            case .zzz: particles[i].y += 24 * dt
            case .bubble: particles[i].y += 6 * dt
            case .keyGlyph:
                particles[i].x += particles[i].velocity.dx * dt
                particles[i].y += particles[i].velocity.dy * dt
                particles[i].velocity.dy -= 155 * dt
            default: break
            }
        }
        let glyphsEnabled = configuration.typingReactive
        particles.removeAll { particle in
            if particle.age >= particle.life { return true }
            if !glyphsEnabled, case .keyGlyph = particle.kind { return true }
            return false
        }
        if particles.count > 40 { particles.removeFirst(particles.count - 40) }
    }

    private func spawnKeyGlyph(_ glyph: Character) {
        let side: CGFloat = Bool.random() ? 1 : -1
        let typing = state == .typing
        let riseSpeed: CGFloat = typing ? 212 : 178
        particles.append(Particle(kind: .keyGlyph(glyph),
                                  x: 110 + side * CGFloat.random(in: 23...32), y: typing ? 68 : 105,
                                  life: CGFloat.random(in: 0.76...0.91),
                                  velocity: CGVector(dx: side * CGFloat.random(in: 60...72),
                                                     dy: riseSpeed + CGFloat.random(in: 0...24))))
    }

    private func spawnBubble() {
        particles.removeAll { $0.kind == .bubble }
        particles.append(Particle(kind: .bubble, x: 176, y: 150, life: 1.4))
    }

    // MARK: - Pose output

    func pose() -> CatPose {
        var p = CatPose()
        p.stateTime = stateTime
        p.whiteHair = configuration.whiteHair
        p.eyeDX = configuration.mouseInteractive ? eyeDX : 0
        p.eyeDY = configuration.mouseInteractive ? eyeDY : 0
        if blinkAnim >= 0 {
            let t = blinkAnim / 0.24
            p.blink = t < 0.5 ? 1 - t * 2 : (t - 0.5) * 2
        }
        if landTimer > 0 {
            let k = landTimer / 0.2
            p.squashY = 1 - 0.22 * k
            p.squashX = 1 + 0.18 * k
        }
        switch state {
        case .idle:
            p.mode = .sit
        case .walk:
            p.mode = .walk
            p.facing = facing
            p.walkPhase = walkPhase
        case .sleep:
            p.mode = .sleep
            p.blink = 0
            p.squashY *= 1 + sin(stateTime * 1.6) * 0.02
        case .typing:
            p.mode = .typing
            p.typePhase = typePhase
        case .petted:
            p.mode = .petted
            p.squashY *= 1 + sin(stateTime * 10) * 0.02
        case .play:
            p.mode = .play
            p.wiggleX = sin(stateTime * 18) * 3.2
            p.squashY *= 0.9
            p.squashX *= 1.07
            p.facing = facing
        case .falling:
            p.mode = .fall
            p.squashY *= 1.1
            p.squashX *= 0.94
        case .dragged:
            p.mode = .drag
            p.squashY *= 1.05
        }
        return p
    }
}
