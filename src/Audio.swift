import Cocoa
import CoreAudio

enum GuardError: Error { case audio, inaccessible, ambiguous, unconfirmed, changed }
func readAudio<T>(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector, _ seed: T) throws
  -> T
{
  var address = AudioObjectPropertyAddress(
    mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: 0)
  var result = seed
  var size = UInt32(MemoryLayout<T>.size)
  let status = withUnsafeMutableBytes(of: &result) {
    AudioObjectGetPropertyData(id, &address, 0, nil, &size, $0.baseAddress!)
  }
  guard status == noErr, size == MemoryLayout<T>.size else { throw GuardError.audio }
  return result
}

func inputs() throws -> [pid_t: String] {
  let system = AudioObjectID(kAudioObjectSystemObject)
  var address = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyProcessObjectList, mScope: kAudioObjectPropertyScopeGlobal,
    mElement: 0)
  var size: UInt32 = 0
  guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else {
    throw GuardError.audio
  }
  var ids = [AudioObjectID](repeating: 0, count: Int(size) / 4)
  guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else {
    throw GuardError.audio
  }
  var active = [pid_t: String]()
  for id in ids.prefix(Int(size) / 4) {
    if try readAudio(id, kAudioProcessPropertyIsRunningInput, UInt32(0)) == 0 { continue }
    let pid = try readAudio(id, kAudioProcessPropertyPID, pid_t(0))
    let bundle = try readAudio(
      id, kAudioProcessPropertyBundleID, Optional<Unmanaged<CFString>>.none)
    active[pid] = (bundle?.takeRetainedValue() as String?) ?? "unknown"
  }
  return active
}

enum Client: String, CaseIterable {
  case slack = "com.tinyspeck.slackmacgap"
  case teams = "com.microsoft.teams2"
  case chrome = "com.google.Chrome"

  static func identify(_ id: String) -> Client? {
    allCases.first { id == $0.rawValue || id.hasPrefix($0.rawValue + ".") }
  }
}

func classify(_ sources: [pid_t: String]) throws -> Client? {
  if sources.isEmpty { return nil }
  guard sources.count == 1, let id = sources.values.first,
    let client = Client.identify(id)
  else { throw GuardError.ambiguous }
  return client
}

func owningApp(_ client: Client, _ source: pid_t) throws -> pid_t {
  let apps = NSRunningApplication.runningApplications(withBundleIdentifier: client.rawValue)
  var pid = source
  for _ in 0..<10 {
    if apps.contains(where: { $0.processIdentifier == pid }) { return pid }
    var query = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    guard sysctl(&query, 4, &info, &size, nil, 0) == 0, size > 0 else { break }
    pid = info.kp_eproc.e_ppid
    if pid <= 1 { break }
  }
  throw GuardError.ambiguous
}

// A dictation client may capture audio in a helper with a child bundle ID.
let dictationIDs =
  ["com.electron.wispr-flow"]
  + (ProcessInfo.processInfo.environment["OFFAIR_EXTRA_IDS"] ?? "")
  .split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
  .filter { $0.contains(".") && !$0.hasSuffix(".") && Client.identify($0) == nil }

func isDictation(_ id: String) -> Bool {
  Client.identify(id) == nil && dictationIDs.contains { id == $0 || id.hasPrefix($0 + ".") }
}
