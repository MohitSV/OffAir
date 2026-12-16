import Cocoa

class Fake: Mic {
  var value = false
  var presses = 0
  var stuck = false
  func state() throws -> Bool { value }
  func setMuted(_ target: Bool) throws {
    presses += 1
    if !stuck { value = target }
  }
}
func check(_ flag: Bool) { precondition(flag) }
@main struct Checks {
  static func main() throws {
    let f = Fake()
    let first = try Session(f)
    check(f.value)
    try first.finish()
    check(!f.value && f.presses == 2)
    f.value = true
    try Session(f).finish()
    check(f.value && f.presses == 2)
    f.value = false
    let manual = try Session(f)
    f.value = false
    try manual.finish()
    check(f.presses == 3)
    f.stuck = true
    check((try? Session(f)) == nil)
    check(try classify([:]) == nil)
    check(try classify([1: "com.google.Chrome.helper"]) == .chrome)
    check(try classify([1: "com.microsoft.teams2"]) == .teams)
    check(try classify([1: Client.slack.rawValue]) == .slack)
    check((try? classify([1: "unsupported"])) == nil)
    check((try? classify([1: Client.slack.rawValue, 2: Client.teams.rawValue])) == nil)
    check(muted("Unmute (⌘ Shift M)", for: .teams) == true)
    check(muted("Mute yourself", for: .slack) == false)
    check(muted("Turn off microphone (⌘ + d)", for: .chrome) == false)
    check(muted("Mute notifications", for: .slack) == nil)
    print("Session, input and label checks passed")
    check(isDictation("com.electron.wispr-flow.helper"))
    check(!isDictation("com.electron.wispr-flow-other"))
    check(!isDictation("com.microsoft.teams2.modulehost"))
    if CommandLine.arguments.contains("--unit") {
      check(isDictation("test.dictator.helper"))
      var statuses = [String]()
      let control = Fake()
      let monitor = ActivityMonitor(begin: { _ in try Session(control) }) { status, _ in
        statuses.append(status)
      }
      let call: [pid_t: String] = [1: Client.teams.rawValue]
      let both: [pid_t: String] = [1: Client.teams.rawValue, 2: "test.dictator"]
      monitor.observe(call, now: 0)
      monitor.observe([2: "test.dictator"], now: 1)
      check(statuses.isEmpty)
      monitor.observe(both, now: 2)
      check(control.value && control.presses == 1)
      monitor.observe(call, now: 3)
      monitor.observe(both, now: 3.1)
      check(control.value && control.presses == 1)
      monitor.observe(call, now: 4)
      monitor.observe(call, now: 4.7)
      check(!control.value && control.presses == 2)
      print("Dictation activity checks passed")
      return
    }
    let mock = Process()
    mock.executableURL = URL(fileURLWithPath: CommandLine.arguments[1])
    try mock.run()
    defer {
      mock.terminate()
      mock.waitUntilExit()
    }
    Thread.sleep(forTimeInterval: 0.8)
    let button = try findControl(.slack, pid: mock.processIdentifier)
    check(try !button.state())
    let real = try Session(button)
    check(try button.state())
    try Session(button).finish()
    check(try button.state())
    try real.finish()
    check(try !button.state())
    print("Live Accessibility fixture passed")
  }
}
