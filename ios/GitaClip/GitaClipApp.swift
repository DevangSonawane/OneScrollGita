// One Scroll Gita App Clip (docs/PRD_v17.md section 1): opens the verse of a
// shared link (https://onescrollgita.asynk.in/v/2.47) without installing the
// app. Native SwiftUI, no Flutter. The verse text is the watch's file
// (ios/GitaWatch/Shared/gita_watch.json, written only by
// tool/build_watch_scripture.dart), shown exactly as it is. No network.

import StoreKit
import SwiftUI

@main
struct GitaClipApp: App {
  @StateObject private var model = ClipModel()

  var body: some Scene {
    WindowGroup {
      ClipVerseView()
        .environmentObject(model)
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
          model.open(activity.webpageURL)
        }
        .onOpenURL { model.open($0) }
    }
  }
}

final class ClipModel: ObservableObject {
  /// Today's verse until a link says otherwise.
  @Published private(set) var verse: Verse? = Scripture.shared.daily()
  @Published var language: String =
    (Locale.preferredLanguages.first ?? "en").hasPrefix("hi") ? "hi" : "en"
  @Published var showOverlay = false

  func open(_ url: URL?) {
    if let url, let ref = ClipLink.reference(in: url),
      let found = Scripture.shared.verse(chapter: ref.chapter, verse: ref.verse)
    {
      verse = found
    }
    if let id = verse?.id {
      // The full app opens this verse when its first launch ends (PRD_v17).
      SharedState.defaults.set(id, forKey: ClipLink.handoffKey)
    }
    showOverlay = true
  }
}

/// Reads the verse reference from a shared link.
enum ClipLink {
  /// Read once by the full app (HomeWidgetRepository.kClipVerse).
  static let handoffKey = "clip_verse_id"

  /// `/v/2.47`, `/v/1.16-18` (the first verse of a range), or `?v=2.47`
  /// (Apple's default App Clip link).
  static func reference(in url: URL) -> (chapter: Int, verse: Int)? {
    let parts = url.pathComponents
    var label: String?
    if let i = parts.firstIndex(of: "v"), i + 1 < parts.count {
      label = parts[i + 1]
    } else {
      label = URLComponents(url: url, resolvingAgainstBaseURL: false)?
        .queryItems?.first { $0.name == "v" }?.value
    }
    guard let label else { return nil }
    let head = label.split(separator: "-").first.map(String.init) ?? label
    let nums = head.split(separator: ".")
    guard nums.count == 2, let c = Int(nums[0]), let v = Int(nums[1]) else { return nil }
    return (c, v)
  }
}

extension Scripture {
  /// The entry holding [verse] of [chapter]: a verse inside a range opens
  /// the range, as in the app.
  func verse(chapter: Int, verse: Int) -> Verse? {
    verses.first { $0.chapter == chapter && $0.verseStart <= verse && verse <= $0.verseEnd }
  }
}
