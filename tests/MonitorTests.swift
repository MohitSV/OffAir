import Cocoa

@main struct ActivityTests {
  static func main() throws {
    let mock = Process()
    mock.executableURL = URL(fileURLWithPath: CommandLine.arguments[1])
    try mock.run()
    defer {
      mock.terminate()
      mock.waitUntilExit()
    }
    Thread.sleep(forTimeInterval: 0.8)
    let button = try findControl(.slack, pid: mock.processIdentifier)
    let flow: [pid_t: String] = [-1: "com.electron.wispr-flow.helper"]
    for id in ["com.tinyspeck.slackmacgap.helper", "com.microsoft.teams2.modulehost"] {
      var titles = [String]()
      let monitor = ActivityMonitor { title, _ in titles.append(title) }
      let call = [mock.processIdentifier: id]
      let both = call.merging(flow) { a, _ in a }
      monitor.observe(call, now: 0)
      monitor.observe(flow, now: 1)
      precondition(titles.isEmpty)
      monitor.observe(both, now: 2)
      precondition(titles.last == "OffAir 🟢" && (try? button.state()) == true)
      monitor.observe(both, now: 3)
      monitor.observe(call, now: 4)
      monitor.observe(both, now: 4.3)
      precondition((try? button.state()) == true)
      monitor.observe(call, now: 5)
      monitor.unavailable()
      monitor.observe(call, now: 6)
      precondition((try? button.state()) == true)
      monitor.observe(call, now: 6.7)
      precondition((try? button.state()) == false)
      try button.setMuted(true)
      monitor.observe(both, now: 8)
      monitor.observe(call, now: 9)
      precondition((try? button.state()) == true)
      try button.setMuted(false)
      monitor.observe(both.merging([-2: "unknown"]) { a, _ in a }, now: 10)
      precondition(titles.last == "OffAir ⛔" && (try? button.state()) == false)
      print("Activity checks passed for", id)
    }
  }
}
