import Foundation

protocol Mic {
  func state() throws -> Bool
  func setMuted(_ target: Bool) throws
}
extension Control: Mic {}

struct Session {
  let mic: Mic
  let changed: Bool

  init(_ control: Mic) throws {
    mic = control
    changed = try !control.state()
    if changed { try control.setMuted(true) }
    guard try control.state() else { throw GuardError.unconfirmed }
  }

  func finish() throws {
    if changed, try mic.state() { try mic.setMuted(false) }
  }
}

func meetingInputs(_ sources: [pid_t: String]) -> [pid_t: String] {
  sources.filter { !isDictation($0.value) }
}

// Accessed only on the serial worker. Teams can hide its toolbar during dictation.
struct TeamsToolbar {
  private var cached: (pid_t, Control)?
  private var nextCheck = Date.distantPast
  mutating func reset() {
    cached = nil
    nextCheck = .distantPast
  }
  mutating func resolve(_ pid: pid_t) throws -> Control {
    if let (owner, control) = cached, owner == pid, (try? control.state()) != nil {
      return control
    }
    cached = nil
    let control = try findControl(.teams, pid: pid)
    _ = try control.state()
    cached = (pid, control)
    return control
  }
  mutating func warm(_ active: [pid_t: String]) {
    let calls = meetingInputs(active)
    guard (try? classify(calls)) == .teams, let source = calls.keys.first else {
      reset()
      return
    }
    guard !active.values.contains(where: isDictation), Date() >= nextCheck else { return }
    nextCheck = Date().addingTimeInterval(1.5)
    _ = try? resolve(owningApp(.teams, source))
  }
}
var toolbar = TeamsToolbar()

func prepare(_ sources: [pid_t: String]) throws -> Session {
  guard let client = try classify(sources), let source = sources.keys.first else {
    throw GuardError.changed
  }
  #if GUARD_TEST
    let pid = source
  #else
    let pid = try owningApp(client, source)
  #endif
  let control = try client == .teams ? toolbar.resolve(pid) : findControl(client, pid: pid)
  #if !GUARD_TEST
    let snapshot = try inputs()
    guard snapshot.values.contains(where: isDictation), meetingInputs(snapshot) == sources else {
      throw GuardError.changed
    }
  #endif
  let session = try Session(control)
  #if !GUARD_TEST
    let now = try meetingInputs(inputs())
    guard now.isEmpty || now == sources else { throw GuardError.changed }
  #endif
  return session
}
