import AppIntents
import Foundation

// Spotlight and Shortcuts on the Mac (PRD_v18 section 7): the iPhone's
// intents (ios/Runner/AppDelegate.swift), same titles. Each opens the app
// and goes through its router; Start Listening through quickActionRoute.

private func openQuick(_ type: String) {
  MacBridge.shared.open(QuickType.route("com.onescrollgita.app.quick.\(type)"))
}

struct VerseOfTheDayIntent: AppIntent {
  static let title: LocalizedStringResource = "Verse of the day"
  static let description = IntentDescription("Hear today's verse from the Bhagavad-gītā.")
  static let openAppWhenRun = false

  func perform() async throws -> some IntentResult & ProvidesDialog {
    guard let verse = WidgetStore.shared.todaysVerse() else {
      return .result(dialog: "Open One Scroll Gita once to load today's verse.")
    }
    return .result(dialog: "Bhagavad-gītā \(verse.label). \(verse.text)")
  }
}

struct OpenTodaysVerseIntent: AppIntent {
  static let title: LocalizedStringResource = "Open Today's Verse"
  static let description = IntentDescription("Open today's verse from the Bhagavad-gītā in One Scroll Gita.")
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    openQuick("todays-verse")
    return .result()
  }
}

struct OpenRandomVerseIntent: AppIntent {
  static let title: LocalizedStringResource = "Open a Random Verse"
  static let description = IntentDescription("Open a random verse from the Bhagavad-gītā in One Scroll Gita.")
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    openQuick("random-verse")
    return .result()
  }
}

struct OpenContinueReadingIntent: AppIntent {
  static let title: LocalizedStringResource = "Continue Reading"
  static let description = IntentDescription("Open the verse you read last in One Scroll Gita.")
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    openQuick("continue-reading")
    return .result()
  }
}

struct OpenBookmarksIntent: AppIntent {
  static let title: LocalizedStringResource = "Open Bookmarks"
  static let description = IntentDescription("Open your bookmarked verses in One Scroll Gita.")
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    openQuick("bookmarks")
    return .result()
  }
}

struct StartListeningIntent: AppIntent {
  static let title: LocalizedStringResource = "Start Listening"
  static let description = IntentDescription(
    "Resume listening to the Bhagavad-gītā recitation in One Scroll Gita (Shravan).")
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    openQuick("start-listening")
    return .result()
  }
}

/// Mac only: open a verse by chapter and verse number ("Open verse 2.47").
struct OpenVerseIntent: AppIntent {
  static let title: LocalizedStringResource = "Open Verse"
  static let description = IntentDescription("Open a verse of the Bhagavad-gītā by chapter and verse.")
  static let openAppWhenRun = true

  @Parameter(title: "Chapter", inclusiveRange: (1, 18))
  var chapter: Int

  @Parameter(title: "Verse", inclusiveRange: (1, 78))
  var verse: Int

  @MainActor func perform() async throws -> some IntentResult {
    // The app's reader opens the range that holds this verse, or ignores
    // a verse the chapter does not have.
    let id = String(format: "bg-%02d-%03d", chapter, verse)
    MacBridge.shared.open("/gita?verse=\(id)")
    return .result()
  }
}

struct GitaAppShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: VerseOfTheDayIntent(),
      phrases: [
        "Verse of the day in \(.applicationName)",
        "Today's verse in \(.applicationName)",
      ],
      shortTitle: "Verse of the Day",
      systemImageName: "text.book.closed")
    AppShortcut(
      intent: OpenTodaysVerseIntent(),
      phrases: ["Open today's verse in \(.applicationName)"],
      shortTitle: "Today's Verse",
      systemImageName: "sun.max")
    AppShortcut(
      intent: OpenRandomVerseIntent(),
      phrases: ["Open a random verse in \(.applicationName)"],
      shortTitle: "Random Verse",
      systemImageName: "shuffle")
    AppShortcut(
      intent: OpenContinueReadingIntent(),
      phrases: ["Continue reading in \(.applicationName)"],
      shortTitle: "Continue Reading",
      systemImageName: "book")
    AppShortcut(
      intent: OpenBookmarksIntent(),
      phrases: ["Open my bookmarks in \(.applicationName)"],
      shortTitle: "Bookmarks",
      systemImageName: "bookmark")
    AppShortcut(
      intent: StartListeningIntent(),
      phrases: ["Start listening in \(.applicationName)"],
      shortTitle: "Start Listening",
      systemImageName: "headphones")
    AppShortcut(
      intent: OpenVerseIntent(),
      phrases: ["Open a verse in \(.applicationName)"],
      shortTitle: "Open Verse",
      systemImageName: "text.magnifyingglass")
  }
}
