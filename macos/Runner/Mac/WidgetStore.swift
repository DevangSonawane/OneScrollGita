import FlutterMacOS
import Foundation
import WidgetKit

extension Notification.Name {
  /// The app wrote new widget data: the menu bar and notch panel refresh.
  static let gitaWidgetDataChanged = Notification.Name("gitaWidgetDataChanged")
}

/// The Mac answer to the `home_widget` channel (the package has no macOS
/// side). Same keys and App Group as the iPhone, so
/// lib/data/widgets/home_widget_repository.dart is unchanged (PRD_v18
/// section 6). The menu bar, notch panel and desktop widgets read it.
final class WidgetStore {
  static let appGroup = "group.com.onescrollgita.app"
  static let shared = WidgetStore()

  /// The App Group when the build is signed with it, else the app's own
  /// defaults (local debug builds have no App Group).
  var defaults: UserDefaults {
    UserDefaults(suiteName: Self.appGroup) ?? .standard
  }

  private var channel: FlutterMethodChannel?

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "home_widget", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
    self.channel = channel
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "setAppGroupId":
      result(true)
    case "saveWidgetData":
      guard let id = args["id"] as? String else { return result(false) }
      if let data = args["data"], !(data is NSNull) {
        defaults.set(data, forKey: id)
      } else {
        defaults.removeObject(forKey: id)
      }
      result(true)
    case "getWidgetData":
      guard let id = args["id"] as? String else { return result(nil) }
      let value = defaults.object(forKey: id) ?? args["defaultValue"]
      result(value is NSNull ? nil : value)
    case "updateWidget":
      if let kind = args["ios"] as? String {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
      }
      NotificationCenter.default.post(name: .gitaWidgetDataChanged, object: nil)
      result(true)
    default:
      // Android-only and background calls: nothing to do on the Mac.
      result(nil)
    }
  }

  // MARK: Reading what the app wrote (dataset text only, never changed).

  struct Verse: Decodable, Equatable {
    let id: String
    let label: String
    let text: String
    let date: String?
  }

  struct Listen: Decodable, Equatable {
    let chapter: Int
    let title: String
    let label: String
    let active: Bool?
    let playing: Bool?
  }

  private func decode<T: Decodable>(_ key: String, as type: T.Type) -> T? {
    guard let raw = defaults.string(forKey: key), let data = raw.data(using: .utf8) else {
      return nil
    }
    return try? JSONDecoder().decode(T.self, from: data)
  }

  static func dayString(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
  }

  /// Today's verse from the list the app wrote (one per day, chosen by the
  /// app's own daily-verse rule; nothing is computed here).
  func todaysVerse(now: Date = Date()) -> Verse? {
    let items = decode("daily_verses", as: [Verse].self) ?? []
    let today = Self.dayString(now)
    return items.first { $0.date == today }
  }

  /// The resume position first (as the app writes it).
  func continueReading() -> Verse? {
    decode("history_items", as: [Verse].self)?.first
  }

  func listen() -> Listen? {
    decode("listen_state", as: Listen.self)
  }

  /// Same rule as the iPhone streak widget (ios/VerseWidgets): today, or
  /// yesterday when today is not read yet, counting back.
  func streak(now: Date = Date()) -> Int {
    let read = Set(decode("streak_days", as: [String].self) ?? [])
    let cal = Calendar.current
    var cursor = cal.startOfDay(for: now)
    if !read.contains(Self.dayString(cursor)) {
      guard let y = cal.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
      cursor = y
    }
    var n = 0
    while read.contains(Self.dayString(cursor)) {
      n += 1
      guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
      cursor = prev
    }
    return n
  }

  func readToday(now: Date = Date()) -> Bool {
    let read = Set(decode("streak_days", as: [String].self) ?? [])
    return read.contains(Self.dayString(now))
  }
}
