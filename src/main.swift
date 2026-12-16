import Cocoa

let args = CommandLine.arguments
if args.contains("--check") {
  print("Accessibility:", AXIsProcessTrusted())
  let start = Date()
  let sources = try inputs()
  print("Input owners:", sources, "cold ms:", Int(-start.timeIntervalSinceNow * 1000))
  for client in Client.allCases {
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: client.rawValue) {
      let pid = app.processIdentifier
      print(
        client, pid, "verified muted state:", (try? findControl(client, pid: pid).state()) as Any)
    }
  }
  exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
let menu = NSMenu()
let message = menu.addItem(withTitle: "", action: nil, keyEquivalent: "")
menu.addItem(
  withTitle: "Quit OffAir", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
status.menu = menu
func show(_ title: String, _ detail: String) {
  status.button?.title = title
  status.button?.toolTip = detail
  message.title = detail
  if title != "OffAir" || detail.hasPrefix("Ready") {
    print(detail)
    fflush(stdout)
  }
}

let worker = DispatchQueue(label: "io.github.mohitsv.offair", qos: .userInitiated)
let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
_ = AXIsProcessTrustedWithOptions(options)
let monitor = ActivityMonitor { title, detail in
  DispatchQueue.main.async {
    show(title, detail)
    if title == "OffAir ⛔" { NSSound.beep() }
  }
}
var authorized: Bool?
let poll = DispatchSource.makeTimerSource(queue: worker)
poll.schedule(deadline: .now(), repeating: .milliseconds(150), leeway: .milliseconds(15))
poll.setEventHandler {
  guard AXIsProcessTrusted() else {
    if authorized == false { return }
    if authorized == true { monitor.unavailable() }
    authorized = false
    DispatchQueue.main.async {
      show("OffAir ⚠️", "Allow OffAir in System Settings → Privacy & Security → Accessibility")
    }
    return
  }
  if authorized != true {
    authorized = true
    DispatchQueue.main.async { show("OffAir", "Ready • Watching dictation activity") }
  }
  do {
    let active = try inputs()
    monitor.observe(active, now: ProcessInfo.processInfo.systemUptime)
    toolbar.warm(active)
  } catch {
    monitor.unavailable()
  }
}
poll.resume()
app.run()
