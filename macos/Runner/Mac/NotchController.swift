import Cocoa
import SwiftUI

/// The notch panel (PRD_v18 section 4). Apple has no notch API: this is a
/// borderless, non-activating panel over the notch of the built-in display,
/// black like the notch so the notch seems to grow. Off by default (D3);
/// never on screens without a notch.
final class NotchController: NSObject {
  private var panel: NSPanel?
  private let model = MacPanelModel()
  private let state = NotchState()
  private var observers: [NSObjectProtocol] = []
  private var closeTimer: Timer?

  func setEnabled(_ on: Bool) {
    if on { install() } else { remove() }
  }

  /// The built-in screen with a notch, if any.
  private var notchScreen: NSScreen? {
    NSScreen.screens.first { $0.safeAreaInsets.top > 0 && $0.auxiliaryTopLeftArea != nil }
  }

  private func install() {
    guard panel == nil else { return place() }
    let panel = NotchPanel(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    panel.isFloatingPanel = true
    panel.level = .statusBar
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = false
    panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    let view = NotchView(
      model: model, state: state,
      hover: { [weak self] inside in self?.hover(inside) })
    panel.contentView = NSHostingView(rootView: view)
    self.panel = panel
    place()
    observers.append(
      NotificationCenter.default.addObserver(
        forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
      ) { [weak self] _ in self?.place() })
    observers.append(
      NotificationCenter.default.addObserver(
        forName: .gitaWidgetDataChanged, object: nil, queue: .main
      ) { [weak self] _ in self?.state.playing = self?.model.playing ?? false })
    state.playing = model.playing
  }

  private func remove() {
    observers.forEach(NotificationCenter.default.removeObserver)
    observers = []
    panel?.orderOut(nil)
    panel = nil
  }

  /// Centred on the notch; tall enough for the dropped-down panel. Hidden
  /// when there is no notch screen (external display only, lid closed).
  private func place() {
    guard let panel else { return }
    guard let screen = notchScreen else { return panel.orderOut(nil) }
    let size = NSSize(width: NotchMetrics.openWidth + NotchMetrics.stripWidth * 2,
                      height: NotchMetrics.openHeight + screen.safeAreaInsets.top)
    let f = screen.frame
    panel.setFrame(
      NSRect(x: f.midX - size.width / 2, y: f.maxY - size.height,
             width: size.width, height: size.height), display: true)
    state.notchHeight = screen.safeAreaInsets.top
    if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
      state.notchWidth = right.minX - left.maxX
    }
    panel.orderFrontRegardless()
  }

  private func hover(_ inside: Bool) {
    closeTimer?.invalidate()
    if inside {
      model.refresh()
      state.open = true
    } else {
      // A short delay so a pointer passing by does not snap it shut.
      closeTimer = Timer.scheduledTimer(withTimeInterval: NotchMetrics.closeDelay, repeats: false) {
        [weak self] _ in self?.state.open = false
      }
    }
  }
}

/// Never takes focus away from the app the user is in, except when a
/// button inside is clicked.
private final class NotchPanel: NSPanel {
  override var canBecomeKey: Bool { true }
}

enum NotchMetrics {
  static let openWidth: CGFloat = 380
  static let openHeight: CGFloat = 150
  static let stripWidth: CGFloat = 34
  static let closeDelay: TimeInterval = 0.35
  static let radius: CGFloat = 18
}

final class NotchState: ObservableObject {
  @Published var open = false
  @Published var playing = false
  @Published var notchHeight: CGFloat = 32
  @Published var notchWidth: CGFloat = 200
}

struct NotchView: View {
  @ObservedObject var model: MacPanelModel
  @ObservedObject var state: NotchState
  let hover: (Bool) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private var shapeWidth: CGFloat {
    state.open ? NotchMetrics.openWidth
      : state.notchWidth + (state.playing ? NotchMetrics.stripWidth * 2 : 0)
  }

  private var shapeHeight: CGFloat {
    state.open ? state.notchHeight + NotchMetrics.openHeight : state.notchHeight
  }

  var body: some View {
    VStack(spacing: 0) {
      ZStack(alignment: .top) {
        UnevenRoundedRectangle(
          bottomLeadingRadius: NotchMetrics.radius, bottomTrailingRadius: NotchMetrics.radius
        )
        .fill(Color.black)
        if state.open {
          openContent
            .padding(.top, state.notchHeight + 8)
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .transition(.opacity)
        } else if state.playing {
          HStack {
            Image(systemName: "headphones").foregroundStyle(.white)
            Spacer()
            Image(systemName: "waveform").foregroundStyle(.orange)
              .symbolEffect(.variableColor.iterative, isActive: !reduceMotion)
          }
          .font(.system(size: 13, weight: .semibold))
          .padding(.horizontal, 10)
          .frame(height: state.notchHeight)
          .accessibilityLabel("Shravan playing")
        }
      }
      .frame(width: shapeWidth, height: shapeHeight)
      .contentShape(Rectangle())
      .onHover(perform: hover)
      .animation(reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.3), value: state.open)
      .animation(.easeInOut(duration: 0.2), value: state.playing)
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  @ViewBuilder private var openContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      if let v = model.today {
        Text("\(MacStrings.todaysVerse) · Bhagavad-gītā \(v.label)")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.white.opacity(0.6))
        // Never shortened: it scrolls when it is long.
        ScrollView {
          Text(v.text)
            .font(.callout)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      HStack(spacing: 14) {
        Button(MacStrings.read) {
          MacBridge.shared.open(QuickType.route(QuickType.todaysVerse))
        }
        if model.audioLoaded {
          Button { MacBridge.shared.audio("previous") } label: { Image(systemName: "backward.fill") }
            .accessibilityLabel("Previous verse")
          Button { MacBridge.shared.audio("toggle") } label: {
            Image(systemName: model.playing ? "pause.fill" : "play.fill")
          }
          .accessibilityLabel(model.playing ? "Pause" : "Play")
          Button { MacBridge.shared.audio("next") } label: { Image(systemName: "forward.fill") }
            .accessibilityLabel("Next verse")
        } else {
          Button {
            MacBridge.shared.open(QuickType.route(QuickType.startListening))
          } label: { Label(MacStrings.listen, systemImage: "headphones") }
        }
      }
      .buttonStyle(.borderless)
      .foregroundStyle(.white)
      .font(.callout.weight(.medium))
    }
  }
}
