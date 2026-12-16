import Foundation

// All observations and Accessibility operations run on the same serial queue.
final class ActivityMonitor {
  private var session: Session?
  private var quietSince: TimeInterval?
  private var warning = false
  private var retryAt: TimeInterval = 0
  private var owner: [pid_t: String] = [:]
  private let report: (String, String) -> Void

  private let begin: ([pid_t: String]) throws -> Session
  init(
    begin: @escaping ([pid_t: String]) throws -> Session = prepare,
    report: @escaping (String, String) -> Void
  ) {
    self.begin = begin
    self.report = report
  }

  private func warn(_ detail: String) {
    if !warning { report("OffAir ⛔", detail) }
    warning = true
  }

  func unavailable() {
    quietSince = nil
    warn("Microphone activity unavailable • check call manually")
  }

  func observe(_ active: [pid_t: String], now: TimeInterval) {
    let calls = meetingInputs(active)
    guard active.values.contains(where: isDictation) else {
      retryAt = 0
      guard let current = session else {
        if warning { report("OffAir", "Ready • Check previous call manually") }
        warning = false
        return
      }
      if current.changed {
        if quietSince == nil {
          quietSince = now
          report("OffAir …", "Checking dictation has stopped")
          return
        }
        guard now - quietSince! >= 0.6 else { return }
      }
      quietSince = nil
      session = nil
      warning = false
      do {
        guard calls.isEmpty || calls == owner else { throw GuardError.changed }
        try current.finish()
        report("OffAir", "Ready • Watching dictation activity")
      } catch { warn("Check call manually • restoration unconfirmed") }
      return
    }

    if let current = session {
      let resumed = quietSince != nil
      quietSince = nil
      guard calls.isEmpty || calls == owner else {
        warn("Meeting changed • check microphone manually")
        return
      }
      if resumed || warning {
        if (try? current.mic.state()) == true {
          warning = false
          report("OffAir 🟢", "Meeting mute verified")
        } else {
          warn("Meeting mute unconfirmed")
        }
      }
      return
    }

    guard !calls.isEmpty, now >= retryAt else { return }
    guard let client = try? classify(calls) else {
      warn("Unrecognized or multiple inputs • check call manually")
      return
    }
    let name: String
    switch client {
    case .teams: name = "Teams"
    case .slack: name = "Slack"
    case .chrome: name = "Google Meet"
    }
    if !warning { report("OffAir …", "Dictation active • wait for \(name) mute") }
    do {
      session = try begin(calls)
      owner = calls
      warning = false
      report("OffAir 🟢", "\(name) mute verified • watching dictation")
    } catch {
      warn("Dictation active • \(name) mute unconfirmed (\(error))")
      // Allow an opening meeting window to finish loading. Never repeat a failed press.
      retryAt = (error as? GuardError) == .ambiguous ? now + 1 : .infinity
    }
  }
}
