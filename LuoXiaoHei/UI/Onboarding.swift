import AppKit

final class Onboarding {
    private var panel: NSPanel?

    func show(near petFrame: CGRect) {
        guard panel == nil else { return }
        let w: CGFloat = 300, h: CGFloat = 132
        let p = NSPanel(contentRect: CGRect(x: 0, y: 0, width: w, height: h),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.level = .floating
        p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let effect = NSVisualEffectView(frame: CGRect(x: 0, y: 0, width: w, height: h))
        effect.material = .hudWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 14
        effect.layer?.masksToBounds = true

        let title = NSTextField(labelWithString: "让罗小黑感知你的键盘")
        title.font = NSFont.systemFont(ofSize: 14, weight: .bold)
        title.textColor = .white
        title.frame = CGRect(x: 16, y: h - 34, width: w - 32, height: 20)

        let body = NSTextField(wrappingLabelWithString: "授予「输入监控」后，罗小黑会跟着你打字。按键字符仅在本机短暂显示，可在设置中关闭打字反应。")
        body.font = NSFont.systemFont(ofSize: 11.5)
        body.textColor = NSColor(calibratedWhite: 0.85, alpha: 1)
        body.frame = CGRect(x: 16, y: 44, width: w - 32, height: 52)

        let grant = NSButton(title: "去授权", target: self, action: #selector(grantTapped))
        grant.bezelStyle = .rounded
        grant.frame = CGRect(x: w - 178, y: 12, width: 80, height: 26)
        grant.contentTintColor = NSColor(calibratedRed: 0.29, green: 0.89, blue: 0.67, alpha: 1)

        let later = NSButton(title: "稍后再说", target: self, action: #selector(laterTapped))
        later.bezelStyle = .rounded
        later.frame = CGRect(x: w - 92, y: 12, width: 80, height: 26)

        effect.addSubview(title)
        effect.addSubview(body)
        effect.addSubview(grant)
        effect.addSubview(later)
        p.contentView = effect

        var origin = CGPoint(x: petFrame.midX - w / 2, y: petFrame.maxY + 14)
        if let vf = NSScreen.main?.visibleFrame {
            origin.x = min(max(origin.x, vf.minX + 8), vf.maxX - w - 8)
            origin.y = min(origin.y, vf.maxY - h - 8)
        }
        p.setFrameOrigin(origin)
        p.orderFrontRegardless()
        panel = p
        Log.write("onboarding shown")
    }

    func dismiss() {
        panel?.orderOut(nil)
        panel = nil
    }

    @objc private func grantTapped() {
        InputMonitor.openSystemSettings()
    }
    @objc private func laterTapped() {
        dismiss()
    }
}
