import Carbon.HIToolbox
import Cocoa

/// The global shortcut the user records in Settings → Mac (D4: none by
/// default). Carbon's RegisterEventHotKey needs no Accessibility permission
/// and works in the sandbox.
final class HotKey {
  struct Shortcut {
    let keyCode: UInt32
    let modifiers: UInt32  // Carbon modifier flags
    let label: String

    init(keyCode: UInt32, modifiers: UInt32, label: String) {
      self.keyCode = keyCode
      self.modifiers = modifiers
      self.label = label
    }

    init?(_ map: [String: Any]) {
      guard let k = map["keyCode"] as? Int, let m = map["modifiers"] as? Int else { return nil }
      self.init(keyCode: UInt32(k), modifiers: UInt32(m), label: map["label"] as? String ?? "")
    }

    var asMap: [String: Any] {
      ["keyCode": Int(keyCode), "modifiers": Int(modifiers), "label": label]
    }
  }

  var onPress: (() -> Void)?

  private var ref: EventHotKeyRef?
  private var handler: EventHandlerRef?
  private var monitor: Any?

  func register(_ shortcut: Shortcut) {
    unregister()
    installHandler()
    let id = EventHotKeyID(signature: OSType(0x4753_4354), id: 1)  // 'GSCT'
    RegisterEventHotKey(
      shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(), 0, &ref)
  }

  func unregister() {
    if let ref { UnregisterEventHotKey(ref) }
    ref = nil
  }

  private func installHandler() {
    guard handler == nil else { return }
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let me = Unmanaged.passUnretained(self).toOpaque()
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, data in
        guard let data else { return noErr }
        let hotKey = Unmanaged<HotKey>.fromOpaque(data).takeUnretainedValue()
        DispatchQueue.main.async { hotKey.onPress?() }
        return noErr
      }, 1, &spec, me, &handler)
  }

  /// Waits for the next key press with at least one of ⌘ ⌥ ⌃ (Esc cancels).
  func record(_ done: @escaping (Shortcut?) -> Void) {
    if let monitor { NSEvent.removeMonitor(monitor) }
    monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
      guard let self else { return event }
      if event.keyCode == UInt16(kVK_Escape) {
        self.finishRecording()
        done(nil)
        return nil
      }
      let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
      guard !flags.intersection([.command, .option, .control]).isEmpty else { return nil }
      self.finishRecording()
      done(
        Shortcut(
          keyCode: UInt32(event.keyCode),
          modifiers: Self.carbon(flags),
          label: Self.label(flags, event.charactersIgnoringModifiers ?? "")))
      return nil
    }
  }

  private func finishRecording() {
    if let monitor { NSEvent.removeMonitor(monitor) }
    monitor = nil
  }

  private static func carbon(_ flags: NSEvent.ModifierFlags) -> UInt32 {
    var m: UInt32 = 0
    if flags.contains(.command) { m |= UInt32(cmdKey) }
    if flags.contains(.option) { m |= UInt32(optionKey) }
    if flags.contains(.control) { m |= UInt32(controlKey) }
    if flags.contains(.shift) { m |= UInt32(shiftKey) }
    return m
  }

  private static func label(_ flags: NSEvent.ModifierFlags, _ key: String) -> String {
    var s = ""
    if flags.contains(.control) { s += "⌃" }
    if flags.contains(.option) { s += "⌥" }
    if flags.contains(.shift) { s += "⇧" }
    if flags.contains(.command) { s += "⌘" }
    return s + (key == " " ? "Space" : key.uppercased())
  }
}
