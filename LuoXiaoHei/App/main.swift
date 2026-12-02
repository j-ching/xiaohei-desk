import AppKit

// MARK: - Entry

let args = CommandLine.arguments
if args.contains("--version") {
    print("罗小黑 \(Bundle.main.appVersion ?? "unknown")")
    print(Bundle.main.bundleURL.path)
    exit(0)
}
if let i = args.firstIndex(of: "--render-previews"), i + 1 < args.count {
    renderPreviews(to: args[i + 1])
    exit(0)
}
if args.contains("--selftest") {
    runSelfTest()
}

let app = NSApplication.shared
let delegate = AppDelegate(uiSmoke: args.contains("--ui-smoke"))
app.delegate = delegate
app.run()
