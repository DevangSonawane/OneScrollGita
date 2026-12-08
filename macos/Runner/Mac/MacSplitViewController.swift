import Cocoa
import FlutterMacOS
import SwiftUI

/// The Mac window (PRD_v18 section 3): AppKit's own sidebar and toolbar,
/// with Flutter as the page. On macOS 26 the system draws the sidebar and
/// toolbar in Liquid Glass; earlier versions get the standard sidebar
/// material. The sidebar only reports which tab was chosen; Flutter's
/// router decides what to show.
final class MacSplitViewController: NSSplitViewController, NSToolbarDelegate,
  NSSearchFieldDelegate
{
  let sidebar = SidebarModel()
  private let flutter: FlutterViewController

  init(flutter: FlutterViewController) {
    self.flutter = flutter
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) { fatalError("not used") }

  override func viewDidLoad() {
    super.viewDidLoad()
    let side = NSSplitViewItem(
      sidebarWithViewController: NSHostingController(rootView: SidebarView(model: sidebar)))
    side.minimumThickness = 200
    side.maximumThickness = 280
    side.canCollapse = true
    side.allowsFullHeightLayout = true
    let page = NSSplitViewItem(viewController: flutter)
    page.minimumThickness = 520
    addSplitViewItem(side)
    addSplitViewItem(page)
  }

  // MARK: Toolbar

  static let searchItem = NSToolbarItem.Identifier("search")

  func makeToolbar() -> NSToolbar {
    let toolbar = NSToolbar(identifier: "OneScrollGitaToolbar")
    toolbar.delegate = self
    toolbar.displayMode = .iconOnly
    toolbar.allowsUserCustomization = false
    return toolbar
  }

  func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
    [.toggleSidebar, .sidebarTrackingSeparator, .flexibleSpace, Self.searchItem]
  }

  func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
    toolbarDefaultItemIdentifiers(toolbar)
  }

  func toolbar(
    _ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
    willBeInsertedIntoToolbar flag: Bool
  ) -> NSToolbarItem? {
    guard id == Self.searchItem else { return nil }
    let item = NSSearchToolbarItem(itemIdentifier: id)
    item.searchField.placeholderString = MacStrings.search
    item.searchField.delegate = self
    item.searchField.sendsWholeSearchString = true
    item.searchField.target = self
    item.searchField.action = #selector(search(_:))
    return item
  }

  @objc private func search(_ field: NSSearchField) {
    let q = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !q.isEmpty else { return }
    let encoded = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
    MacBridge.shared.open("/search?q=\(encoded)")
  }
}

/// One tab as the sidebar shows it (from Flutter: the same tabs as the
/// phone's bar).
struct SidebarTab: Identifiable, Equatable {
  let branch: Int
  let label: String
  let symbol: String
  var id: Int { branch }
}

final class SidebarModel: ObservableObject {
  @Published var tabs: [SidebarTab] = []
  @Published var selection: Int?
  /// Set by Flutter, so a change it caused is not sent back.
  var applying = false
}

struct SidebarView: View {
  @ObservedObject var model: SidebarModel
  @StateObject private var panel = MacPanelModel()

  var body: some View {
    List(selection: $model.selection) {
      Section {
        ForEach(model.tabs) { tab in
          Label(tab.label, systemImage: tab.symbol).tag(Optional(tab.branch))
        }
      } header: {
        Text("One Scroll Gita")
      }
    }
    .listStyle(.sidebar)
    .onChange(of: model.selection) { _, branch in
      guard let branch, !model.applying else { return }
      MacBridge.shared.selectTab(branch)
    }
    .safeAreaInset(edge: .bottom) {
      if panel.audioLoaded, let l = panel.listen {
        SidebarPlayer(model: panel, listen: l)
          .padding(10)
      }
    }
  }
}

/// While Shravan plays: the chapter and verse with play/pause; a click
/// opens the player.
private struct SidebarPlayer: View {
  @ObservedObject var model: MacPanelModel
  let listen: WidgetStore.Listen

  var body: some View {
    HStack(spacing: 10) {
      Button {
        MacBridge.shared.nowPlaying()
      } label: {
        VStack(alignment: .leading, spacing: 2) {
          Text(listen.title).font(.callout.weight(.medium)).lineLimit(1)
          if !listen.label.isEmpty {
            Text(listen.label).font(.caption).foregroundStyle(.secondary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("Open the player")
      Button {
        MacBridge.shared.audio("toggle")
      } label: {
        Image(systemName: model.playing ? "pause.fill" : "play.fill")
          .frame(width: 28, height: 28)
      }
      .buttonStyle(.borderless)
      .accessibilityLabel(model.playing ? "Pause" : "Play")
    }
    .padding(10)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
  }
}
