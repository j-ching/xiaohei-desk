import AppKit

final class PetController {
    private let brain: PetBrain
    private let panel: PetPanel
    private let catView: CatView
    private let hxPanel: PetPanel
    private let hxView: HeixiuView
    private let craterPanel: PetPanel
    private let craterView: CraterView
    private var timer: Timer?
    private var screenObserver: NSObjectProtocol?
    private var lastMouse = NSEvent.mouseLocation
    private var dragOffset = CGSize.zero
    private var dragStartOrigin = CGPoint.zero
    private var dragDistance: CGFloat = 0
    private var lastTick = Date()
    private(set) var visible = true
    var onVisibilityChange: (() -> Void)?
    var contextMenu: NSMenu?

    var panelFrame: CGRect { panel.frame }

    init(configuration: PetConfiguration) {
        brain = PetBrain(configuration: configuration)
        let size = configuration.petSize
        let rect = CGRect(x: 0, y: 0, width: size * 220 / 240, height: size * 1.12)
        panel = PetPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        catView = CatView(frame: rect)
        hxPanel = PetPanel(contentRect: CGRect(x: 0, y: 0, width: 48, height: 48),
                           styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        hxView = HeixiuView(frame: hxPanel.frame)
        let craterRect = CGRect(x: 0, y: 0, width: 1, height: 1)
        craterPanel = PetPanel(contentRect: craterRect, styleMask: [.borderless, .nonactivatingPanel],
                               backing: .buffered, defer: false)
        craterView = CraterView(frame: craterRect)
        configure(panel: panel)
        configure(panel: hxPanel)
        configure(panel: craterPanel)
        panel.contentView = catView
        hxPanel.contentView = hxView
        hxPanel.ignoresMouseEvents = true
        craterPanel.contentView = craterView
        craterPanel.ignoresMouseEvents = true
        catView.brain = brain
        hxView.brain = brain
        craterView.brain = brain

        if let screen = NSScreen.main {
            let vf = screen.visibleFrame
            brain.placeAt(x: vf.midX, floorY: vf.minY)
            brain.updateBounds(WorldBounds(minX: vf.minX, maxX: vf.maxX, floorY: vf.minY))
        }
        panel.setFrameOrigin(CGPoint(x: brain.x - panel.frame.width / 2, y: brain.y))
        brain.onStateChange = { old, new in
            Log.write("state \(old.rawValue) -> \(new.rawValue)")
        }

        catView.onMouseDown = { [weak self] e in self?.handleMouseDown(e) }
        catView.onMouseDragged = { [weak self] e in self?.handleMouseDragged(e) }
        catView.onMouseUp = { [weak self] e in self?.handleMouseUp(e) }
        catView.onRightClick = { [weak self] e in
            guard let self, let menu = self.contextMenu else { return }
            NSMenu.popUpContextMenu(menu, with: e, for: self.catView)
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.syncBounds()
        }
    }

    deinit {
        timer?.invalidate()
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
    }

    private func configure(panel: NSPanel) {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isExcludedFromWindowsMenu = true
    }

    func start() {
        guard timer == nil else { return }
        panel.orderFrontRegardless()
        lastTick = Date()
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        Log.write("pet started, size=\(brain.configuration.petSize)")
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func setVisible(_ v: Bool) {
        visible = v
        if v {
            panel.orderFrontRegardless()
            if brain.hxActive { hxPanel.orderFrontRegardless() }
        } else {
            panel.orderOut(nil)
            hxPanel.orderOut(nil)
        }
        updateCraterPanel()
        onVisibilityChange?()
    }

    func summon() {
        brain.enqueue(.summon(NSEvent.mouseLocation))
    }

    func keyDown(_ glyph: Character?) {
        brain.enqueue(.keyDown(visible ? glyph : nil))
    }

    func apply(_ configuration: PetConfiguration) {
        brain.configuration = configuration
        applySize()
    }

    private func applySize() {
        let size = brain.configuration.petSize
        let w = size * 220 / 240, h = size * 1.12
        panel.setFrame(CGRect(x: brain.x - w / 2, y: brain.y, width: w, height: h), display: true)
        catView.frame = CGRect(x: 0, y: 0, width: w, height: h)
        let hs = size * 0.30
        hxPanel.setFrame(CGRect(x: brain.hxX - hs / 2, y: brain.hxY, width: hs, height: hs), display: true)
        hxView.frame = CGRect(x: 0, y: 0, width: hs, height: hs)
    }

    private func syncBounds() {
        let screen = panel.screen ?? NSScreen.main ?? NSScreen.screens[0]
        let vf = screen.visibleFrame
        brain.updateBounds(WorldBounds(minX: vf.minX, maxX: vf.maxX, floorY: vf.minY))
    }

    private func tick() {
        let now = Date()
        let dt = min(0.1, CGFloat(now.timeIntervalSince(lastTick)))
        lastTick = now
        guard dt > 0 else { return }

        let mouse = NSEvent.mouseLocation
        let speed = hypot(mouse.x - lastMouse.x, mouse.y - lastMouse.y) / dt
        lastMouse = mouse

        syncBounds()
        brain.update(dt: dt, mousePos: mouse, mouseSpeed: speed)

        let w = panel.frame.width
        let origin = CGPoint(x: brain.x - w / 2, y: brain.y)
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
        catView.needsDisplay = true
        updateCraterPanel()

        if brain.hxActive && brain.configuration.heixiuEnabled {
            let hs = hxPanel.frame.width
            hxPanel.setFrameOrigin(CGPoint(x: brain.hxX - hs / 2, y: brain.hxY))
            if visible && hxPanel.parent == nil && !hxPanel.isVisible { hxPanel.orderFrontRegardless() }
            hxView.needsDisplay = true
        } else if hxPanel.isVisible {
            hxPanel.orderOut(nil)
        }
    }

    private func updateCraterPanel() {
        guard visible, let crater = brain.landingCrater else {
            if craterPanel.isVisible { craterPanel.orderOut(nil) }
            return
        }

        let frame = crater.frame
        if craterPanel.frame != frame { craterPanel.setFrame(frame, display: false) }
        craterView.needsDisplay = true
        if !craterPanel.isVisible { craterPanel.order(.below, relativeTo: panel.windowNumber) }
    }

    // MARK: - Drag & click

    private func handleMouseDown(_ event: NSEvent) {
        dragOffset = CGSize(width: NSEvent.mouseLocation.x - panel.frame.minX,
                            height: NSEvent.mouseLocation.y - panel.frame.minY)
        dragStartOrigin = panel.frame.origin
        dragDistance = 0
    }

    private func handleMouseDragged(_ event: NSEvent) {
        let mouse = NSEvent.mouseLocation
        let origin = CGPoint(x: mouse.x - dragOffset.width, y: mouse.y - dragOffset.height)
        dragDistance = max(dragDistance, hypot(origin.x - dragStartOrigin.x, origin.y - dragStartOrigin.y))
        if dragDistance > 5 {
            if brain.state != .dragged { brain.enqueue(.dragBegan) }
            panel.setFrameOrigin(origin)
            brain.enqueue(.dragMoved(CGPoint(x: origin.x + panel.frame.width / 2, y: origin.y)))
        }
    }

    private func handleMouseUp(_ event: NSEvent) {
        if dragDistance > 5 {
            brain.enqueue(.dragEnded)
        } else {
            brain.enqueue(.click(count: event.clickCount))
        }
    }
}
