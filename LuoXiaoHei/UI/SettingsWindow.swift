import AppKit

final class SettingsWindowController: NSObject {
    private let settings: Settings
    private let onSummon: () -> Void
    private var window: NSWindow?
    private var valueLabels: [String: NSTextField] = [:]

    init(settings: Settings, onSummon: @escaping () -> Void) {
        self.settings = settings
        self.onSummon = onSummon
        super.init()
    }

    func show() {
        if window == nil { build() }
        if let stack = window?.contentView?.subviews.first {
            let h = stack.fittingSize.height
            Log.write("settings content height=\(h)")
            window?.setContentSize(NSSize(width: 360, height: h))
        }
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func build() {
        let settings = self.settings
        let w = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 360, height: 620),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "罗小黑 · 设置"
        if let version = Bundle.main.appVersion { w.title += " · \(version)" }
        w.appearance = NSAppearance(named: .darkAqua)
        w.backgroundColor = NSColor(calibratedRed: 0.078, green: 0.09, blue: 0.10, alpha: 1)
        w.isReleasedWhenClosed = false

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 22, bottom: 20, right: 22)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let heading = makeLabel("罗小黑", size: 20, weight: .bold, color: .white)
        let sub = makeLabel("桌面黑猫 · 实时生效", size: 12, weight: .regular,
                            color: NSColor(calibratedRed: 0.29, green: 0.89, blue: 0.67, alpha: 1))
        stack.addArrangedSubview(heading)
        stack.addArrangedSubview(sub)

        stack.addArrangedSubview(makeSliderRow(key: "petSize", title: "体型大小", min: 90, max: 260,
                                               value: Double(settings.configuration.petSize), unit: "pt") { v in
            settings.configuration.petSize = CGFloat(v)
        })
        stack.addArrangedSubview(makeSliderRow(key: "walkSpeed", title: "走动速度", min: 20, max: 160,
                                               value: Double(settings.configuration.walkSpeed), unit: "pt/s") { v in
            settings.configuration.walkSpeed = CGFloat(v)
        })
        stack.addArrangedSubview(makeSliderRow(key: "activity", title: "活泼程度", min: 0, max: 100,
                                               value: Double(settings.configuration.activity) * 100, unit: "%") { v in
            settings.configuration.activity = CGFloat(v / 100)
        })
        stack.addArrangedSubview(makeSliderRow(key: "gravity", title: "下落重力", min: 400, max: 2600,
                                               value: Double(settings.configuration.gravity), unit: "") { v in
            settings.configuration.gravity = CGFloat(v)
        })

        let toggleGrid = NSStackView()
        toggleGrid.orientation = .vertical
        toggleGrid.alignment = .leading
        toggleGrid.spacing = 8
        toggleGrid.addArrangedSubview(makeToggle("打字反应（小黑打字，字母飞出）", isOn: settings.configuration.typingReactive) {
            settings.configuration.typingReactive = $0
        })
        toggleGrid.addArrangedSubview(makeToggle("鼠标互动（眼神跟随 + 扑玩）", isOn: settings.configuration.mouseInteractive) {
            settings.configuration.mouseInteractive = $0
        })
        toggleGrid.addArrangedSubview(makeToggle("嘿咻分身（双击罗小黑召唤）", isOn: settings.configuration.heixiuEnabled) {
            settings.configuration.heixiuEnabled = $0
        })
        toggleGrid.addArrangedSubview(makeToggle("自动打盹（安静久了会睡觉）", isOn: settings.configuration.autoSleep) {
            settings.configuration.autoSleep = $0
        })
        toggleGrid.addArrangedSubview(makeToggle("白发形态（觉醒配色）", isOn: settings.configuration.whiteHair) {
            settings.configuration.whiteHair = $0
        })
        stack.addArrangedSubview(toggleGrid)

        let btnRow1 = NSStackView()
        btnRow1.spacing = 10
        btnRow1.addArrangedSubview(makeButton("回到鼠标旁") { [weak self] in
            self?.window?.orderOut(nil)
            self?.onSummon()
        })
        btnRow1.addArrangedSubview(makeButton("恢复默认") { [weak self] in
            settings.resetToDefaults()
            self?.window?.close()
            self?.window = nil
            self?.show()
        })
        stack.addArrangedSubview(btnRow1)

        let btnRow2 = NSStackView()
        btnRow2.spacing = 10
        btnRow2.addArrangedSubview(makeButton("输入监控设置…") {
            InputMonitor.openSystemSettings()
        })
        btnRow2.addArrangedSubview(makeButton("退出罗小黑") {
            NSApp.terminate(nil)
        })
        stack.addArrangedSubview(btnRow2)

        let hint = makeLabel("单击摸摸 · 双击召唤嘿咻 · 拖拽举起后松手会掉落", size: 11, weight: .regular,
                             color: NSColor(calibratedWhite: 0.55, alpha: 1))
        stack.addArrangedSubview(hint)

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor),
        ])
        w.contentView = content
        window = w
    }

    private func makeLabel(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = NSFont.systemFont(ofSize: size, weight: weight)
        label.textColor = color
        return label
    }

    private func makeSliderRow(key: String, title: String, min: Double, max: Double,
                               value: Double, unit: String, onChange: @escaping (Double) -> Void) -> NSView {
        let row = NSStackView()
        row.orientation = .vertical
        row.alignment = .leading
        row.spacing = 3

        let top = NSStackView()
        top.spacing = 8
        let titleLabel = makeLabel(title, size: 13, weight: .medium, color: NSColor(calibratedWhite: 0.92, alpha: 1))
        let valueLabel = makeLabel("\(Int(value))\(unit)", size: 12, weight: .regular,
                                   color: NSColor(calibratedRed: 0.29, green: 0.89, blue: 0.67, alpha: 1))
        valueLabels[key] = valueLabel
        top.addArrangedSubview(titleLabel)
        top.addArrangedSubview(valueLabel)
        row.addArrangedSubview(top)

        let slider = NSSlider(value: value, minValue: min, maxValue: max, target: nil, action: nil)
        slider.isContinuous = true
        slider.controlSize = .small
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.widthAnchor.constraint(equalToConstant: 316).isActive = true
        let handler = SliderHandler(label: valueLabel, unit: unit, onChange: onChange)
        slider.target = handler
        slider.action = #selector(SliderHandler.changed(_:))
        objc_setAssociatedObject(slider, "handler", handler, .OBJC_ASSOCIATION_RETAIN)
        row.addArrangedSubview(slider)
        return row
    }

    private func makeToggle(_ title: String, isOn: Bool, onChange: @escaping (Bool) -> Void) -> NSButton {
        let button = NSButton(checkboxWithTitle: title, target: nil, action: nil)
        button.state = isOn ? .on : .off
        button.font = NSFont.systemFont(ofSize: 13)
        button.contentTintColor = NSColor(calibratedRed: 0.29, green: 0.89, blue: 0.67, alpha: 1)
        let handler = ToggleHandler(onChange: onChange)
        button.target = handler
        button.action = #selector(ToggleHandler.changed(_:))
        objc_setAssociatedObject(button, "handler", handler, .OBJC_ASSOCIATION_RETAIN)
        return button
    }

    private func makeButton(_ title: String, action: @escaping () -> Void) -> NSButton {
        let button = NSButton(title: title, target: nil, action: nil)
        button.bezelStyle = .rounded
        button.controlSize = .small
        button.font = NSFont.systemFont(ofSize: 12)
        let handler = ButtonHandler(action: action)
        button.target = handler
        button.action = #selector(ButtonHandler.fire)
        objc_setAssociatedObject(button, "handler", handler, .OBJC_ASSOCIATION_RETAIN)
        return button
    }
}

private final class SliderHandler: NSObject {
    let label: NSTextField
    let unit: String
    let onChange: (Double) -> Void
    init(label: NSTextField, unit: String, onChange: @escaping (Double) -> Void) {
        self.label = label; self.unit = unit; self.onChange = onChange
    }
    @objc func changed(_ sender: NSSlider) {
        label.stringValue = "\(Int(sender.doubleValue))\(unit)"
        onChange(sender.doubleValue)
    }
}

private final class ToggleHandler: NSObject {
    let onChange: (Bool) -> Void
    init(onChange: @escaping (Bool) -> Void) { self.onChange = onChange }
    @objc func changed(_ sender: NSButton) { onChange(sender.state == .on) }
}

private final class ButtonHandler: NSObject {
    let action: () -> Void
    init(action: @escaping () -> Void) { self.action = action }
    @objc func fire() { action() }
}
