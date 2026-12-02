import AppKit

extension Bundle {
    var appVersion: String? { object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = Settings()
    private let onboarding = Onboarding()
    private let uiSmoke: Bool
    private var controller: PetController?
    private var statusMenu: StatusMenu?
    private var inputMonitor: InputMonitor?
    private var activityToken: NSObjectProtocol?

    init(uiSmoke: Bool) {
        self.uiSmoke = uiSmoke
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        activityToken = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep], reason: "Desktop pet animation")
        let settings = self.settings
        let controller = PetController(configuration: settings.configuration)
        let settingsWindow = SettingsWindowController(settings: settings) { [weak controller] in
            controller?.summon()
        }
        let statusMenu = StatusMenu(controller: controller, settingsWindow: settingsWindow)
        self.controller = controller
        self.statusMenu = statusMenu
        controller.contextMenu = statusMenu.menu
        controller.onVisibilityChange = { [weak statusMenu] in statusMenu?.refresh() }
        settings.onChange = { [weak controller] configuration in controller?.apply(configuration) }
        controller.start()

        if uiSmoke {
            onboarding.show(near: controller.panelFrame)
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                settingsWindow.show()
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    Log.write("ui-smoke ok")
                    NSApp.terminate(nil)
                }
            }
        } else {
            let inputMonitor = InputMonitor { settings.configuration.typingReactive }
            self.inputMonitor = inputMonitor
            inputMonitor.onKey = { [weak controller] glyph in controller?.keyDown(glyph) }
            inputMonitor.onGrantChange = { [weak statusMenu, weak onboarding] granted in
                statusMenu?.setInputMonitoringGranted(granted)
                if granted { onboarding?.dismiss() }
            }
            inputMonitor.start()
            if !inputMonitor.granted { onboarding.show(near: controller.panelFrame) }
        }
        let bundle = Bundle.main
        Log.write("app launched, pid=\(ProcessInfo.processInfo.processIdentifier), " +
                  "version=\(bundle.appVersion ?? "unknown"), path=\(bundle.bundleURL.path)")
    }

    func applicationWillTerminate(_ notification: Notification) {
        inputMonitor?.stop()
        controller?.stop()
        if let activityToken { ProcessInfo.processInfo.endActivity(activityToken) }
        Log.write("app terminated")
    }
}
