import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let window = NSWindow(
  contentRect: NSRect(x: 100, y: 100, width: 300, height: 120), styleMask: [.titled],
  backing: .buffered, defer: false)
window.title = "OffAir local test"
class Fixture: NSObject {
  @objc func toggle(_ sender: NSButton) {
    sender.title = sender.title == "Mute" ? "Unmute" : "Mute"
  }
}
let fixture = Fixture()
for (index, name) in ["Mute", "Leave huddle"].enumerated() {
  let b = NSButton(title: name, target: fixture, action: #selector(Fixture.toggle(_:)))
  b.frame = NSRect(x: index * 145, y: 40, width: 145, height: 40)
  window.contentView!.addSubview(b)
}
window.orderFrontRegardless()
app.run()
