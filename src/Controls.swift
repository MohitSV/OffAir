import Cocoa

func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
  var value: CFTypeRef?
  guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else {
    return nil
  }
  return value
}

func label(_ item: AXUIElement) -> String {
  for key in ["AXDescription", "AXTitle", "AXHelp"] {
    if let value = attribute(item, key) as? String, !value.isEmpty { return value.lowercased() }
  }
  return ""
}

func muted(_ name: String, for client: Client) -> Bool? {
  let normalized = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
  let base = normalized.components(separatedBy: " (")[0].components(separatedBy: " [")[0]
  if client == .chrome {
    if base == "turn off microphone" { return false }
    if base == "turn on microphone" { return true }
  } else {
    for suffix in ["", " mic", " microphone", " yourself", " my microphone", " your microphone"] {
      if base == "mute" + suffix { return false }
      if base == "unmute" + suffix { return true }
    }
  }
  return nil
}

struct Control {
  let client: Client
  let window: AXUIElement
  let button: AXUIElement
  let leave: AXUIElement
  func state() throws -> Bool {
    guard let parent = attribute(button, "AXWindow"), CFEqual(parent, window),
      let other = attribute(leave, "AXWindow"), CFEqual(other, window),
      attribute(button, "AXEnabled") as? Bool == true,
      let current = muted(label(button), for: client)
    else { throw GuardError.changed }
    return current
  }
  func setMuted(_ target: Bool) throws {
    guard try state() != target,
      AXUIElementPerformAction(button, kAXPressAction as CFString) == .success
    else { throw GuardError.changed }
    for _ in 0..<25 {
      Thread.sleep(forTimeInterval: 0.04)
      if (try? state()) == target { return }
    }
    throw GuardError.unconfirmed
  }
}

func findControl(_ client: Client, pid: pid_t) throws -> Control {
  let app = AXUIElementCreateApplication(pid)
  AXUIElementSetMessagingTimeout(app, 0.3)
  AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
  guard let windows = attribute(app, "AXWindows") as? [AXUIElement] else {
    throw GuardError.inaccessible
  }
  var matches = [Control]()
  let deadline = Date().addingTimeInterval(4)
  for window in windows {
    var stack = [(window, client != .chrome)]
    var buttons = [AXUIElement]()
    var exits = [AXUIElement]()
    while let (item, allowed) = stack.popLast() {
      guard Date() < deadline else { throw GuardError.inaccessible }
      var eligible = allowed
      let role = attribute(item, "AXRole") as? String
      if client == .chrome && role == "AXWebArea" {
        let url = attribute(item, "AXURL")
        let host = (url as? URL)?.host ?? URL(string: url as? String ?? "")?.host
        if host != "meet.google.com" { continue }
        eligible = true
      }
      if role == "AXButton" || role == "AXCheckBox" || role == "AXToggle" {
        guard eligible else { continue }
        let name = label(item)
        if muted(name, for: client) != nil { buttons.append(item) }
        if ["leave huddle", "leave call", "leave meeting", "leave", "hang up"].contains(
          name.components(separatedBy: " (")[0])
        {
          exits.append(item)
        }
      } else if let children = attribute(item, "AXChildren") as? [AXUIElement] {
        stack.append(contentsOf: children.map { ($0, eligible) })
      }
    }
    if buttons.count == 1 && exits.count == 1 {
      matches.append(Control(client: client, window: window, button: buttons[0], leave: exits[0]))
    }
  }
  guard matches.count == 1 else { throw GuardError.ambiguous }
  return matches[0]
}
