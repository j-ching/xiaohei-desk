import AppKit

final class StatusMenu: NSObject {
    let menu = NSMenu()
    private let settingsWindow: SettingsWindowController
    private var statusItem: NSStatusItem?
    private var toggleItem: NSMenuItem!
    private var permissionItem: NSMenuItem!
    private weak var controller: PetController?
    private var inputMonitoringGranted = false

    init(controller: PetController, settingsWindow: SettingsWindowController) {
        self.controller = controller
        self.settingsWindow = settingsWindow
        super.init()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem?.button?.image = CatSprites.statusIcon()
        statusItem?.button?.toolTip = "罗小黑桌宠"

        toggleItem = NSMenuItem(title: "隐藏罗小黑", action: #selector(toggleVisible), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let summon = NSMenuItem(title: "召唤到鼠标旁", action: #selector(summon), keyEquivalent: "")
        summon.target = self
        menu.addItem(summon)

        let settings = NSMenuItem(title: "设置…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())
        permissionItem = NSMenuItem(title: "", action: #selector(openPermission), keyEquivalent: "")
        permissionItem.target = self
        menu.addItem(permissionItem)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出罗小黑", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem?.menu = menu
        refresh()
    }

    func setInputMonitoringGranted(_ granted: Bool) {
        inputMonitoringGranted = granted
        refresh()
    }

    func refresh() {
        guard let controller else { return }
        toggleItem.title = controller.visible ? "隐藏罗小黑" : "显示罗小黑"
        if inputMonitoringGranted {
            permissionItem.title = "输入监控：已授权 ✓"
            permissionItem.action = nil
        } else {
            permissionItem.title = "输入监控：未授权（点击去设置）"
            permissionItem.action = #selector(openPermission)
        }
    }

    @objc private func toggleVisible() {
        controller?.setVisible(!(controller?.visible ?? true))
    }
    @objc private func summon() { controller?.summon() }
    @objc private func openSettings() { settingsWindow.show() }
    @objc private func openPermission() { InputMonitor.openSystemSettings() }
    @objc private func quit() { NSApp.terminate(nil) }
}
