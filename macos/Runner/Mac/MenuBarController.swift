import Cocoa
import SwiftUI

/// The menu bar extra (PRD_v18 section 5). Off by default; turned on in
/// Settings → Mac.
final class MenuBarController: NSObject {
  private var item: NSStatusItem?
  private let popover = NSPopover()
  private let model = MacPanelModel()

  override init() {
    super.init()
    popover.behavior = .transient
    popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    popover.contentViewController = NSHostingController(
      rootView: MenuBarView(model: model, close: { [weak self] in self?.popover.close() }))
  }

  var isEnabled: Bool { item != nil }

  func setEnabled(_ on: Bool) {
    if on, item == nil {
      let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
      let image = NSImage(systemSymbolName: "book.closed", accessibilityDescription: "One Scroll Gita")
      image?.isTemplate = true
      item.button?.image = image
      item.button?.target = self
      item.button?.action = #selector(toggle)
      self.item = item
    } else if !on, let item {
      popover.close()
      NSStatusBar.system.removeStatusItem(item)
      self.item = nil
    }
  }

  @objc private func toggle() {
    guard let button = item?.button else { return }
    if popover.isShown {
      popover.close()
    } else {
      model.refresh()
      popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
      popover.contentViewController?.view.window?.makeKey()
    }
  }
}

/// What the menu bar and notch panel show, read from the widget data the
/// app writes (dataset text only).
final class MacPanelModel: ObservableObject {
  @Published var today: WidgetStore.Verse?
  @Published var resume: WidgetStore.Verse?
  @Published var listen: WidgetStore.Listen?
  @Published var streak = 0
  @Published var readToday = false

  init() {
    refresh()
    NotificationCenter.default.addObserver(
      forName: .gitaWidgetDataChanged, object: nil, queue: .main
    ) { [weak self] _ in self?.refresh() }
  }

  func refresh() {
    let store = WidgetStore.shared
    today = store.todaysVerse()
    resume = store.continueReading()
    listen = store.listen()
    streak = store.streak()
    readToday = store.readToday()
  }

  var playing: Bool { listen?.active == true && listen?.playing == true }
  var audioLoaded: Bool { listen?.active == true }
}

enum QuickType {
  static let todaysVerse = "com.onescrollgita.app.quick.todays-verse"
  static let continueReading = "com.onescrollgita.app.quick.continue-reading"
  static let startListening = "com.onescrollgita.app.quick.start-listening"
  static func route(_ type: String) -> String { "/quick?type=\(type)" }
}

struct MenuBarView: View {
  @ObservedObject var model: MacPanelModel
  let close: () -> Void
  @State private var query = ""

  private func open(_ route: String) {
    close()
    MacBridge.shared.open(route)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let v = model.today {
        VStack(alignment: .leading, spacing: 6) {
          Text("\(MacStrings.todaysVerse) · \(v.label)")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
          ScrollView {
            Text(v.text)
              .font(.body)
              .frame(maxWidth: .infinity, alignment: .leading)
              .textSelection(.enabled)
          }
          .frame(maxHeight: 180)
          Button(MacStrings.read) { open(QuickType.route(QuickType.todaysVerse)) }
        }
        Divider()
      }
      Label(MacStrings.streak(model.streak, today: model.readToday), systemImage: "flame")
        .font(.callout)
      if let r = model.resume {
        Button {
          open(QuickType.route(QuickType.continueReading))
        } label: {
          Label("\(MacStrings.continueReading) · \(r.label)", systemImage: "book")
        }
        .buttonStyle(.plain)
      }
      HStack {
        if model.audioLoaded {
          Button {
            MacBridge.shared.audio("previous")
          } label: { Image(systemName: "backward.fill") }
          .accessibilityLabel("Previous verse")
          Button {
            MacBridge.shared.audio("toggle")
          } label: { Image(systemName: model.playing ? "pause.fill" : "play.fill") }
          .accessibilityLabel(model.playing ? "Pause" : "Play")
          Button {
            MacBridge.shared.audio("next")
          } label: { Image(systemName: "forward.fill") }
          .accessibilityLabel("Next verse")
          if let l = model.listen {
            Text(l.label.isEmpty ? l.title : "\(l.title) · \(l.label)")
              .font(.caption)
              .lineLimit(1)
          }
        } else {
          Button {
            open(QuickType.route(QuickType.startListening))
          } label: {
            Label(MacStrings.startListening, systemImage: "headphones")
          }
          .buttonStyle(.plain)
        }
      }
      TextField(MacStrings.search, text: $query)
        .textFieldStyle(.roundedBorder)
        .onSubmit {
          let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
          query = ""
          let encoded = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
          open(q.isEmpty ? "/search" : "/search?q=\(encoded)")
        }
      Divider()
      HStack {
        Button(MacStrings.open) { open("/home") }
        Spacer()
        Button(MacStrings.quit) { NSApp.terminate(nil) }
      }
      .buttonStyle(.borderless)
      .font(.callout)
    }
    .padding(14)
    .frame(width: 320)
  }
}
