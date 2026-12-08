import Cocoa
import FlutterMacOS

/// The Mac-only pieces and Flutter talk over one channel (PRD_v18 section 1).
/// Flutter sends the Mac settings and the verse being read; the native side
/// sends back routes to open and audio buttons. The native side never
/// decides access: every route goes through the app's own router (Start
/// Listening through `quickActionRoute`).
final class MacBridge: NSObject {
  static let shared = MacBridge()

  static let readingActivity = "com.onescrollgita.app.reading"

  private var channel: FlutterMethodChannel?
  private var flutterReady = false
  private var pendingRoutes: [String] = []
  private var activity: NSUserActivity?

  let menuBar = MenuBarController()
  let notch = NotchController()
  let hotKey = HotKey()

  private weak var sidebar: SidebarModel?

  func register(with messenger: FlutterBinaryMessenger, sidebar: SidebarModel) {
    self.sidebar = sidebar
    let channel = FlutterMethodChannel(
      name: "com.onescrollgita.app/mac", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
    self.channel = channel
    hotKey.onPress = { [weak self] in self?.open("/search") }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "ready":
      flutterReady = true
      let routes = pendingRoutes
      pendingRoutes = []
      routes.forEach(send)
      result(nil)
    case "configure":
      configure(args)
      result(nil)
    case "recordHotKey":
      hotKey.record { shortcut in result(shortcut?.asMap) }
    case "tabs":
      setTabs(args)
      result(nil)
    case "reading":
      advertise(verseId: call.arguments as? String)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func configure(_ args: [String: Any]) {
    let menuBarOn = args["menuBar"] as? Bool ?? false
    menuBar.setEnabled(menuBarOn)
    // The Dock icon can be hidden only while the menu bar icon is there,
    // so the app can always be reached (D5).
    let hideDock = menuBarOn && (args["hideDock"] as? Bool ?? false)
    NSApp.setActivationPolicy(hideDock ? .accessory : .regular)
    notch.setEnabled(args["notch"] as? Bool ?? false)
    if let map = args["hotKey"] as? [String: Any], let shortcut = HotKey.Shortcut(map) {
      hotKey.register(shortcut)
    } else {
      hotKey.unregister()
    }
  }

  // MARK: Native to Flutter

  /// Opens [route] in the main window, bringing it to the front.
  func open(_ route: String) {
    showMainWindow()
    if flutterReady { send(route) } else { pendingRoutes.append(route) }
  }

  /// Flutter's tabs and the one shown (so the sidebar follows the router).
  private func setTabs(_ args: [String: Any]) {
    guard let sidebar else { return }
    let items = (args["items"] as? [[String: Any]] ?? []).compactMap { d -> SidebarTab? in
      guard let b = d["branch"] as? Int, let l = d["label"] as? String,
        let s = d["symbol"] as? String
      else { return nil }
      return SidebarTab(branch: b, label: l, symbol: s)
    }
    sidebar.applying = true
    if sidebar.tabs != items { sidebar.tabs = items }
    let current = args["current"] as? Int
    if sidebar.selection != current { sidebar.selection = current }
    DispatchQueue.main.async { sidebar.applying = false }
  }

  func selectTab(_ branch: Int) {
    channel?.invokeMethod("tab", arguments: branch)
  }

  func nowPlaying() {
    showMainWindow()
    channel?.invokeMethod("nowPlaying", arguments: nil)
  }

  func audio(_ action: String) {
    channel?.invokeMethod("audio", arguments: action)
  }

  private func send(_ route: String) {
    channel?.invokeMethod("open", arguments: route)
  }

  func showMainWindow() {
    NSApp.activate(ignoringOtherApps: true)
    if let window = NSApp.windows.first(where: { $0 is MainFlutterWindow }) {
      window.makeKeyAndOrderFront(nil)
    }
  }

  // MARK: Handoff (PRD_v18 section 7): only the verse id travels.

  private func advertise(verseId: String?) {
    guard let id = verseId, !id.isEmpty else {
      activity?.invalidate()
      activity = nil
      return
    }
    let a = activity ?? NSUserActivity(activityType: Self.readingActivity)
    a.title = "Bhagavad-gītā"
    a.userInfo = ["verseId": id]
    a.isEligibleForHandoff = true
    a.isEligibleForSearch = false
    a.isEligibleForPublicIndexing = false
    a.needsSave = true
    a.becomeCurrent()
    activity = a
  }

  /// A Handoff from the iPhone: open that verse.
  func continueActivity(_ activity: NSUserActivity) -> Bool {
    guard activity.activityType == Self.readingActivity,
      let id = activity.userInfo?["verseId"] as? String,
      isVerseId(id)
    else { return false }
    open("/gita?verse=\(id)")
    return true
  }
}

/// Labels the native pieces show around the dataset text. Written by
/// Claude Code for the owner to review (docs/review-needed.md).
enum MacStrings {
  static let todaysVerse = "Today's verse"
  static let continueReading = "Continue reading"
  static let read = "Read"
  static let listen = "Listen"
  static let startListening = "Start listening"
  static let search = "Search the Gita"
  static let open = "Open One Scroll Gita"
  static let settings = "Settings…"
  static let quit = "Quit One Scroll Gita"
  static func streak(_ n: Int, today: Bool) -> String {
    if n == 0 { return "Read a verse to start your streak" }
    let days = n == 1 ? "1 day" : "\(n) days"
    return today ? "\(days) streak · read today" : "\(days) streak"
  }
}

/// `bg-02-047` or `bg-01-016-018`: the only ids a Handoff may open.
func isVerseId(_ id: String) -> Bool {
  id.range(of: #"^bg-\d{2}-\d{3}(-\d{3})?$"#, options: .regularExpression) != nil
}
