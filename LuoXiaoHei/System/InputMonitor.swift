import AppKit
import Carbon

final class InputMonitor {
    private let showsKeyGlyphs: () -> Bool
    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var retryTimer: Timer?
    var onKey: ((Character?) -> Void)?
    var onGrantChange: ((Bool) -> Void)?
    var granted: Bool { tap != nil }

    init(showsKeyGlyphs: @escaping () -> Bool) {
        self.showsKeyGlyphs = showsKeyGlyphs
    }

    deinit { stop() }

    func start() {
        guard tap == nil, retryTimer == nil else { return }
        let hasPermission = CGPreflightListenEventAccess()
        if hasPermission, installTap() {
            Log.write("input monitoring: granted")
            onGrantChange?(true)
            return
        }
        if !hasPermission {
            Log.write("input monitoring: not granted, requesting")
            CGRequestListenEventAccess()
        }
        retryTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
            self?.recheck()
        }
        onGrantChange?(false)
    }

    func stop() {
        retryTimer?.invalidate()
        retryTimer = nil
        if let runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        runLoopSource = nil
        tap = nil
    }

    private func recheck() {
        guard !granted, CGPreflightListenEventAccess(), installTap() else { return }
        retryTimer?.invalidate()
        retryTimer = nil
        Log.write("input monitoring: granted after retry")
        onGrantChange?(true)
    }

    private func installTap() -> Bool {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        let callback: CGEventTapCallBack = { _, type, event, userInfo in
            guard let userInfo else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<InputMonitor>.fromOpaque(userInfo).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = monitor.tap {
                    CGEvent.tapEnable(tap: tap, enable: true)
                }
                return Unmanaged.passUnretained(event)
            }
            if type == .keyDown && !IsSecureEventInputEnabled() {
                let glyph = monitor.showsKeyGlyphs() ? InputMonitor.keyGlyph(from: event) : nil
                DispatchQueue.main.async { [weak monitor] in
                    guard let monitor, monitor.granted else { return }
                    monitor.onKey?(glyph)
                }
            }
            return Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                          place: .headInsertEventTap,
                                          options: .listenOnly,
                                          eventsOfInterest: mask,
                                          callback: callback,
                                          userInfo: Unmanaged.passUnretained(self).toOpaque()),
              let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            Log.write("input monitoring: tapCreate failed")
            return false
        }
        self.tap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        Log.write("input monitoring: event tap installed")
        return true
    }

    static func keyGlyph(from event: CGEvent) -> Character? {
        guard event.type == .keyDown,
              event.flags.intersection([.maskCommand, .maskControl]).isEmpty else { return nil }

        var units = [UniChar](repeating: 0, count: 8)
        var length = 0
        event.keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &length,
                                       unicodeString: &units)
        guard length > 0, length <= units.count else { return nil }
        let text = String(decoding: units.prefix(length), as: UTF16.self)
        guard text.count == 1, let glyph = text.first,
              glyph.isLetter || glyph.isNumber || glyph.isPunctuation || glyph.isSymbol else { return nil }
        return glyph
    }

    static func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
}
