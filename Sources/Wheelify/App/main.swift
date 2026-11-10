import AppKit
import Foundation

if CommandLine.arguments.contains("--self-test") {
    let ok = MainActor.assumeIsolated { SelfTests.runAll() }
    exit(ok ? 0 : 1)
}

if let idx = CommandLine.arguments.firstIndex(of: "--capture-marketing"),
   idx + 1 < CommandLine.arguments.count {
    let outDir = CommandLine.arguments[idx + 1]
    let ok = MainActor.assumeIsolated { SelfTests.captureMarketingScreenshots(to: outDir) }
    exit(ok ? 0 : 1)
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.run()
