import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = .clear

    // PRD_v18 section 3: AppKit's sidebar and toolbar around the Flutter
    // page, so the window is a real Mac window (Liquid Glass on macOS 26).
    let split = MacSplitViewController(flutter: flutterViewController)
    let frame = self.frame
    self.contentViewController = split
    self.setFrame(frame, display: false)
    titleVisibility = .hidden
    styleMask.insert(.fullSizeContentView)
    toolbar = split.makeToolbar()
    toolbarStyle = .unified
    minSize = NSSize(width: 760, height: 600)
    setContentSize(NSSize(width: 1180, height: 800))
    center()
    setFrameAutosaveName("OneScrollGitaMain")
    tabbingMode = .disallowed

    RegisterGeneratedPlugins(registry: flutterViewController)
    let messenger = flutterViewController.engine.binaryMessenger
    WidgetStore.shared.register(with: messenger)
    MacBridge.shared.register(with: messenger, sidebar: split.sidebar)

    super.awakeFromNib()
  }
}
