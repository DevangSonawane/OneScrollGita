import Flutter
import UIKit

// Apple's own UIKit Liquid Glass controls, shown in Flutter as platform
// views on iOS 26 and later (docs/PRD_v7.md section 4e). Flutter owns all
// state and navigation: each view shows what Flutter sends and reports taps
// back. Older iOS and Android use the Flutter versions instead.
//
// - Tab bar: UITabBarController's own tab bar, with the Shravan mini player
//   as its bottom accessory.
// - Reader top bar: chapter button, summary button, EN | हि (one glass group).
// - Button: a glass (or plain) UIButton, optionally with a native menu.
// - Switch: UISwitch for settings toggles.
// - Toast pill: a glass capsule that drops in from the top (streak).
// - Glass panel: the background of the Go to verse sheet (PRD_v14 section 9);
//   Flutter draws the sheet's content on top.
// - Action sheet: UIAlertController for long-press menus.

enum NativeGlass {
  static let prefix = "com.onescrollgita.app/"

  static func register(with registry: FlutterPluginRegistry) {
    guard #available(iOS 26.0, *) else { return }
    if let r = registry.registrar(forPlugin: "NativeGlassViews") {
      let m = r.messenger()
      func add(_ name: String, _ make: @escaping NativeViewFactory.Make) {
        r.register(
          NativeViewFactory(messenger: m, viewType: prefix + name, make: make),
          withId: prefix + name,
          gestureRecognizersBlockingPolicy: FlutterPlatformViewGestureRecognizersBlockingPolicyEager
        )
      }
      add("native_tab_bar") { NativeTabBarView(frame: $0, channel: $1, args: $2) }
      add("native_reader_bar") { NativeReaderBarView(frame: $0, channel: $1, args: $2) }
      add("native_button") { NativeButtonView(frame: $0, channel: $1, args: $2) }
      add("native_nav_bar") { NativeNavBarView(frame: $0, channel: $1, args: $2) }
      add("native_segmented") { NativeSegmentedView(frame: $0, channel: $1, args: $2) }
      add("native_switch") { NativeSwitchView(frame: $0, channel: $1, args: $2) }
      add("native_toast") { NativeToastView(frame: $0, channel: $1, args: $2) }
      add("native_glass_panel") { NativeGlassPanelView(frame: $0, channel: $1, args: $2) }
    }
    if let r = registry.registrar(forPlugin: "NativeActionSheet") {
      NativeActionSheet.register(with: r)
    }
  }

  static func color(_ value: Any?) -> UIColor? {
    guard let argb = (value as? NSNumber)?.intValue else { return nil }
    return UIColor(
      red: CGFloat((argb >> 16) & 0xFF) / 255,
      green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: CGFloat((argb >> 24) & 0xFF) / 255
    )
  }

  static func image(_ name: Any?) -> UIImage? {
    guard let name = name as? String, !name.isEmpty else { return nil }
    return UIImage(systemName: name)
  }
}

final class NativeViewFactory: NSObject, FlutterPlatformViewFactory {
  typealias Make = (CGRect, FlutterMethodChannel, [String: Any]) -> FlutterPlatformView

  private let messenger: FlutterBinaryMessenger
  private let viewType: String
  private let make: Make

  init(messenger: FlutterBinaryMessenger, viewType: String, make: @escaping Make) {
    self.messenger = messenger
    self.viewType = viewType
    self.make = make
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    let channel = FlutterMethodChannel(
      name: "\(viewType)_\(viewId)",
      binaryMessenger: messenger
    )
    return make(frame, channel, args as? [String: Any] ?? [:])
  }
}

/// The root view of each platform view: tells its owner about layout and
/// window changes.
final class NativeHostView: UIView {
  var onLayout: (() -> Void)?
  var onWindow: (() -> Void)?

  override func layoutSubviews() {
    super.layoutSubviews()
    onLayout?()
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    onWindow?()
  }

  /// The view controller that owns this view (Flutter's).
  var owningController: UIViewController? {
    var r: UIResponder? = next
    while let current = r {
      if let vc = current as? UIViewController { return vc }
      r = current.next
    }
    return nil
  }
}

/// Shared plumbing: the channel, `update` calls from Flutter, light/dark,
/// and size reports back to Flutter.
class NativeChannelView: NSObject, FlutterPlatformView {
  let channel: FlutterMethodChannel
  let host = NativeHostView()
  private var reported: CGSize = .zero

  init(frame: CGRect, channel: FlutterMethodChannel, args: [String: Any]) {
    self.channel = channel
    super.init()
    host.frame = frame
    host.backgroundColor = .clear
    setUp()
    update(args)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(nil); return }
      if call.method == "update", let a = call.arguments as? [String: Any] {
        self.update(a)
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { host }

  /// Builds the subviews once.
  func setUp() {}

  /// Applies Flutter's state.
  func apply(_ a: [String: Any]) {}

  private func update(_ a: [String: Any]) {
    let dark = (a["dark"] as? NSNumber)?.boolValue ?? false
    host.overrideUserInterfaceStyle = dark ? .dark : .light
    if (a["measure"] as? NSNumber)?.boolValue == true { reported = .zero }
    apply(a)
    host.setNeedsLayout()
  }

  func send(_ method: String, _ arguments: Any? = nil) {
    channel.invokeMethod(method, arguments: arguments)
  }

  /// Tells Flutter the size this view needs (only when it changes).
  func report(_ size: CGSize) {
    let s = CGSize(width: ceil(size.width), height: ceil(size.height))
    guard s.width > 0, s.height > 0, s != reported else { return }
    reported = s
    send("size", ["width": Double(s.width), "height": Double(s.height)])
  }
}

// MARK: - Tab bar

/// An empty, see-through tab: Flutter draws the screens.
@available(iOS 26.0, *)
private final class NativeTabContent: UIViewController {
  var onInsets: (() -> Void)?

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .clear
    view.isUserInteractionEnabled = false
  }

  override func viewSafeAreaInsetsDidChange() {
    super.viewSafeAreaInsetsDidChange()
    onInsets?()
  }
}

@available(iOS 26.0, *)
final class NativeTabBarView: NativeChannelView, UITabBarControllerDelegate {
  private let controller = UITabBarController()
  private let haptic = UISelectionFeedbackGenerator()
  private var itemsKey: [String] = []
  private var miniPlayer: NativeMiniPlayerView?
  private var wasMinimized = false

  override func setUp() {
    controller.delegate = self
    controller.view.backgroundColor = .clear
    controller.view.frame = host.bounds
    controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    host.addSubview(controller.view)
    host.onLayout = { [weak self] in self?.measure() }
    host.onWindow = { [weak self] in self?.attach() }
  }

  /// Joins Flutter's view controller so the bar gets safe areas and trait
  /// changes like any system tab bar.
  private func attach() {
    guard controller.parent == nil, let parent = host.owningController else { return }
    parent.addChild(controller)
    controller.didMove(toParent: parent)
  }

  /// The height the bar (and the mini player above it) needs.
  private func measure() {
    let bar = controller.tabBar
    var top = bar.center.y - bar.bounds.height / 2
    if let mini = miniPlayer, mini.window != nil {
      // The accessory's glass capsule sits a little outside its content.
      top = min(top, mini.convert(mini.bounds, to: host).minY - 8)
    }
    let covered = host.bounds.height - top
    let inset = controller.selectedViewController?.view.safeAreaInsets.bottom ?? 0
    report(CGSize(width: host.bounds.width, height: max(covered, inset)))
  }

  /// How small the bar gets while reading down.
  private static let compactScale: CGFloat = 0.8

  /// Shrinks the bar towards the bottom edge, or undoes it.
  private func setCompact(_ compact: Bool, duration: TimeInterval) {
    let bar = controller.tabBar
    var transform = CGAffineTransform.identity
    if compact {
      // Keep the glass bottom where it was: scale about the bar's bottom.
      let lift = bar.bounds.height * (1 - Self.compactScale) / 2
      let inset = controller.view.safeAreaInsets.bottom
      let drop = lift - inset * (1 - Self.compactScale) / 2
      transform = CGAffineTransform(translationX: 0, y: max(0, drop))
        .scaledBy(x: Self.compactScale, y: Self.compactScale)
    }
    let change = {
      bar.transform = transform
    }
    if duration > 0 {
      UIView.animate(
        withDuration: duration, delay: 0, usingSpringWithDamping: 1,
        initialSpringVelocity: 0, options: [.beginFromCurrentState, .allowUserInteraction],
        animations: change)
    } else {
      change()
    }
  }

  private static func key(_ list: [[String: Any]]) -> [String] {
    list.map { d in
      [d["label"], d["symbol"], d["selectedSymbol"]]
        .map { ($0 as? String) ?? "" }
        .joined(separator: "|")
    }
  }

  override func apply(_ a: [String: Any]) {
    controller.overrideUserInterfaceStyle = host.overrideUserInterfaceStyle
    let tint = NativeGlass.color(a["tint"])
    controller.tabBar.tintColor = tint

    let list = (a["items"] as? [[String: Any]]) ?? []
    if Self.key(list) != itemsKey {
      itemsKey = Self.key(list)
      let tabs: [UIViewController] = list.enumerated().map { i, d in
        let vc = NativeTabContent()
        vc.onInsets = { [weak self] in self?.host.setNeedsLayout() }
        // Icons only, no names under them (owner, 2026-12-03). VoiceOver
        // still reads the name.
        let item = UITabBarItem(
          title: nil,
          image: NativeGlass.image(d["symbol"]),
          tag: i
        )
        item.accessibilityLabel = d["label"] as? String
        item.selectedImage = NativeGlass.image(d["selectedSymbol"]) ?? item.image
        vc.tabBarItem = item
        return vc
      }
      controller.setViewControllers(tabs, animated: false)
    }
    let selected = (a["selected"] as? NSNumber)?.intValue ?? 0
    if selected >= 0, selected < list.count, controller.selectedIndex != selected {
      controller.selectedIndex = selected
    }
    // Reading down: the whole bar gets smaller with every tab still there,
    // as in Instagram, and grows back on scrolling up.
    let minimized = (a["minimized"] as? NSNumber)?.boolValue ?? false
    if minimized != wasMinimized {
      wasMinimized = minimized
      let ms = (a["durationMs"] as? NSNumber)?.doubleValue ?? 0
      setCompact(minimized, duration: ms / 1000)
    }

    // The Shravan mini player docks into the bar, as in Apple Music.
    if let m = a["accessory"] as? [String: Any] {
      let mini: NativeMiniPlayerView
      if let existing = miniPlayer {
        mini = existing
      } else {
        mini = NativeMiniPlayerView()
        mini.onAction = { [weak self] id in self?.send("accessory", id) }
        miniPlayer = mini
        controller.setBottomAccessory(UITabAccessory(contentView: mini), animated: true)
      }
      mini.update(m, tint: tint)
    } else if miniPlayer != nil {
      miniPlayer = nil
      controller.setBottomAccessory(nil, animated: true)
    }
  }

  func tabBarController(
    _ tabBarController: UITabBarController,
    shouldSelect viewController: UIViewController
  ) -> Bool {
    if let i = tabBarController.viewControllers?.firstIndex(of: viewController) {
      // A light tick when switching tabs, as the Flutter pill did.
      if i != tabBarController.selectedIndex { haptic.selectionChanged() }
      send("select", i)
    }
    return true
  }
}

/// The mini player's content inside the tab bar accessory.
final class NativeMiniPlayerView: UIView {
  var onAction: ((String) -> Void)?

  private let numeral = UILabel()
  private let title = UILabel()
  private let subtitle = UILabel()
  private let play = UIButton(type: .system)
  private let close = UIButton(type: .system)

  override init(frame: CGRect) {
    super.init(frame: frame)
    numeral.font = .systemFont(ofSize: 13, weight: .semibold)
    numeral.textAlignment = .center
    numeral.layer.cornerRadius = 15
    numeral.layer.masksToBounds = true
    numeral.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate(Self.soft([
      numeral.widthAnchor.constraint(equalToConstant: 30),
      numeral.heightAnchor.constraint(equalToConstant: 30),
    ]))
    numeral.isAccessibilityElement = false

    title.font = .preferredFont(forTextStyle: .subheadline)
    title.adjustsFontForContentSizeCategory = true
    title.maximumContentSizeCategory = .accessibilityMedium
    subtitle.font = .preferredFont(forTextStyle: .caption1)
    subtitle.adjustsFontForContentSizeCategory = true
    subtitle.maximumContentSizeCategory = .accessibilityMedium
    subtitle.textColor = .secondaryLabel
    let text = UIStackView(arrangedSubviews: [title, subtitle])
    text.axis = .vertical
    text.spacing = 0
    text.isAccessibilityElement = true
    text.accessibilityTraits = .button

    play.addAction(UIAction { [weak self] _ in self?.onAction?("toggle") }, for: .primaryActionTriggered)
    close.setImage(UIImage(systemName: "xmark"), for: .normal)
    close.tintColor = .secondaryLabel
    close.accessibilityLabel = "Close player"
    close.addAction(UIAction { [weak self] _ in self?.onAction?("close") }, for: .primaryActionTriggered)
    for b in [play, close] {
      b.translatesAutoresizingMaskIntoConstraints = false
      NSLayoutConstraint.activate(Self.soft([
        b.widthAnchor.constraint(equalToConstant: 44),
        b.heightAnchor.constraint(equalToConstant: 44),
      ]))
    }

    let row = UIStackView(arrangedSubviews: [numeral, text, play, close])
    row.axis = .horizontal
    row.alignment = .center
    row.spacing = 10
    row.translatesAutoresizingMaskIntoConstraints = false
    addSubview(row)
    NSLayoutConstraint.activate(Self.soft([
      row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
      row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
      row.topAnchor.constraint(equalTo: topAnchor),
      row.bottomAnchor.constraint(equalTo: bottomAnchor),
    ]))

    let tap = UITapGestureRecognizer(target: self, action: #selector(open))
    text.addGestureRecognizer(tap)
    text.isUserInteractionEnabled = true
    numeral.isUserInteractionEnabled = false
    text.accessibilityHint = "Opens the player"
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

  /// Just below required, so the brief zero-size moment while UIKit sets up
  /// the accessory never breaks a constraint.
  private static func soft(_ list: [NSLayoutConstraint]) -> [NSLayoutConstraint] {
    list.forEach { $0.priority = .init(999) }
    return list
  }

  @objc private func open() { onAction?("open") }

  override func accessibilityActivate() -> Bool {
    onAction?("open")
    return true
  }

  func update(_ m: [String: Any], tint: UIColor?) {
    numeral.text = m["numeral"] as? String
    numeral.textColor = tint
    numeral.backgroundColor = tint?.withAlphaComponent(0.15)
    title.text = m["title"] as? String
    subtitle.text = m["subtitle"] as? String
    title.superview?.accessibilityLabel = "Now playing: \(title.text ?? "")"
    let playing = (m["playing"] as? NSNumber)?.boolValue ?? false
    play.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill"), for: .normal)
    play.tintColor = .label
    play.accessibilityLabel = playing ? "Pause" : "Play"
  }
}

// MARK: - Reader top bar

/// Chapter button, summary button and EN | हि, in one glass group so they
/// share one backdrop (one surface in the glass budget).
@available(iOS 26.0, *)
final class NativeReaderBarView: NativeChannelView {
  private let group = UIVisualEffectView(effect: UIGlassContainerEffect())
  private let chapter = UIButton(configuration: .glass())
  private let info = UIButton(configuration: .glass())
  private let languageGlass = UIVisualEffectView(effect: UIGlassEffect())
  private let language = UISegmentedControl(items: ["EN", "हि"])
  /// While reading down the page the three controls melt into this one
  /// small pill with the verse number (PRD_v14 section 7).
  private let compact = UIButton(configuration: .glass())
  private var collapsed = false

  override func setUp() {
    group.frame = host.bounds
    group.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    host.addSubview(group)
    group.contentView.addSubview(chapter)
    group.contentView.addSubview(info)
    group.contentView.addSubview(languageGlass)
    group.contentView.addSubview(compact)
    compact.alpha = 0
    compact.addAction(UIAction { [weak self] _ in self?.send("tap", "expand") }, for: .primaryActionTriggered)
    languageGlass.contentView.addSubview(language)
    languageGlass.cornerConfiguration = .capsule()

    chapter.addAction(UIAction { [weak self] _ in self?.send("tap", "chapter") }, for: .primaryActionTriggered)
    info.addAction(UIAction { [weak self] _ in self?.send("tap", "info") }, for: .primaryActionTriggered)
    language.addAction(UIAction { [weak self] _ in
      guard let self = self else { return }
      self.send("language", self.language.selectedSegmentIndex == 1 ? "hi" : "en")
    }, for: .valueChanged)
    language.accessibilityLabel = "Translation language"
    host.onLayout = { [weak self] in self?.layout() }
  }

  /// Where the small pill sits: centred, as wide as its verse number.
  private func compactFrame() -> CGRect {
    let b = host.bounds
    let fit = compact.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: b.height))
    let w = min(max(fit.width, 72), b.width)
    return CGRect(x: (b.width - w) / 2, y: 0, width: w, height: b.height)
  }

  private func layout() {
    let b = host.bounds
    let h = b.height
    compact.frame = compactFrame()
    if collapsed {
      // Everything gathers into the small pill, so the glass merges there.
      let c = compact.frame
      for v in [chapter, info, languageGlass] as [UIView] { v.frame = c }
      language.frame = languageGlass.bounds.insetBy(dx: 4, dy: 4)
      return
    }
    let fit = language.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: h))
    let segW = max(fit.width + 8, 92)
    languageGlass.frame = CGRect(x: b.width - segW, y: 0, width: segW, height: h)
    language.frame = languageGlass.bounds.insetBy(dx: 4, dy: 4)
    info.frame = CGRect(x: b.width - segW - 8 - h, y: 0, width: h, height: h)
    chapter.frame = CGRect(x: 0, y: 0, width: max(0, b.width - segW - h - 16), height: h)
  }

  private func setCollapsed(_ value: Bool) {
    guard value != collapsed else { return }
    collapsed = value
    let full: [UIView] = [chapter, info, languageGlass]
    let change = {
      self.layout()
      for v in full { v.alpha = value ? 0 : 1 }
      self.compact.alpha = value ? 1 : 0
    }
    for v in full { v.isUserInteractionEnabled = !value }
    compact.isUserInteractionEnabled = value
    if host.window == nil {
      change()
    } else if UIAccessibility.isReduceMotionEnabled {
      // Reduced motion: a cross-fade, no movement.
      layout()
      UIView.animate(withDuration: 0.2) {
        for v in full { v.alpha = value ? 0 : 1 }
        self.compact.alpha = value ? 1 : 0
      }
    } else {
      UIView.animate(springDuration: 0.45, bounce: 0.2, animations: change)
    }
    UIAccessibility.post(notification: .layoutChanged, argument: nil)
  }

  override func apply(_ a: [String: Any]) {
    let tint = NativeGlass.color(a["tint"])

    var c = UIButton.Configuration.glass()
    c.title = a["chapterTitle"] as? String
    c.titleLineBreakMode = .byTruncatingTail
    c.image = UIImage(systemName: "chevron.down", withConfiguration: UIImage.SymbolConfiguration(scale: .small))
    c.imagePlacement = .trailing
    c.imagePadding = 4
    c.baseForegroundColor = .label
    c.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { t in
      var t = t
      t.font = UIFont.preferredFont(forTextStyle: .subheadline)
      return t
    }
    chapter.configuration = c
    chapter.accessibilityLabel = a["chapterLabel"] as? String

    var i = UIButton.Configuration.glass()
    i.image = UIImage(systemName: "info.circle")
    i.baseForegroundColor = .label
    info.configuration = i
    info.accessibilityLabel = a["infoLabel"] as? String

    language.selectedSegmentIndex = (a["language"] as? String) == "hi" ? 1 : 0
    language.selectedSegmentTintColor = tint?.withAlphaComponent(0.25)

    var k = UIButton.Configuration.glass()
    k.title = a["verse"] as? String
    k.baseForegroundColor = .label
    k.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { t in
      var t = t
      t.font = UIFont.preferredFont(forTextStyle: .subheadline).withWeight(.semibold)
      return t
    }
    compact.configuration = k
    compact.accessibilityLabel = a["compactLabel"] as? String
    setCollapsed((a["collapsed"] as? NSNumber)?.boolValue ?? false)
  }
}

private extension UIFont {
  func withWeight(_ weight: UIFont.Weight) -> UIFont {
    let d = fontDescriptor.addingAttributes([
      .traits: [UIFontDescriptor.TraitKey.weight: weight],
    ])
    return UIFont(descriptor: d, size: pointSize)
  }
}

// MARK: - Button

/// A UIButton: glass, tinted glass or plain, with an optional native menu.
@available(iOS 26.0, *)
final class NativeButtonView: NativeChannelView {
  private let button = UIButton(type: .system)

  override func setUp() {
    button.frame = host.bounds
    button.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    host.addSubview(button)
    button.addAction(UIAction { [weak self] _ in
      guard let self = self, self.button.menu == nil else { return }
      self.send("tap")
    }, for: .primaryActionTriggered)
    host.onLayout = { [weak self] in
      guard let self = self else { return }
      let fit = self.button.sizeThatFits(
        CGSize(width: CGFloat.greatestFiniteMagnitude, height: self.host.bounds.height)
      )
      self.report(CGSize(width: fit.width, height: self.host.bounds.height))
    }
  }

  override func apply(_ a: [String: Any]) {
    let tint = NativeGlass.color(a["tint"])
    var c: UIButton.Configuration
    switch a["style"] as? String {
    case "prominentGlass": c = .prominentGlass()
    case "plain": c = .plain()
    default: c = .glass()
    }
    c.title = a["title"] as? String
    c.titleLineBreakMode = .byTruncatingTail
    if let img = NativeGlass.image(a["symbol"]) {
      c.image = img
      c.imagePlacement = (a["trailing"] as? NSNumber)?.boolValue == true ? .trailing : .leading
      c.imagePadding = 6
      c.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .subheadline)
    }
    c.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { t in
      var t = t
      t.font = UIFont.preferredFont(forTextStyle: .headline)
      return t
    }
    if let fg = NativeGlass.color(a["foreground"]) { c.baseForegroundColor = fg }
    button.configuration = c
    button.tintColor = tint
    button.accessibilityLabel = a["label"] as? String

    if let items = a["menu"] as? [[String: Any]], !items.isEmpty {
      button.menu = UIMenu(children: items.map { d in
        let id = (d["id"] as? String) ?? ""
        return UIAction(
          title: (d["title"] as? String) ?? "",
          image: NativeGlass.image(d["symbol"]),
          attributes: (d["destructive"] as? NSNumber)?.boolValue == true ? .destructive : []
        ) { [weak self] _ in self?.send("menu", id) }
      })
      button.showsMenuAsPrimaryAction = true
    } else {
      button.menu = nil
      button.showsMenuAsPrimaryAction = false
    }
  }
}

// MARK: - Navigation bar

/// Apple's own UINavigationBar (iOS 26 Liquid Glass): a back chevron in its
/// glass circle, an optional inline title, and trailing items that iOS puts
/// together in one shared glass capsule (purport: heart, bookmark, Aa). The
/// bar itself is see-through; Flutter draws the page under it.
@available(iOS 26.0, *)
final class NativeNavBarView: NativeChannelView {
  private let bar = UINavigationBar()
  private let item = UINavigationItem()
  private var trailingKey: [String] = []
  private var trailing: [UIBarButtonItem] = []

  override func setUp() {
    let look = UINavigationBarAppearance()
    look.configureWithTransparentBackground()
    bar.standardAppearance = look
    bar.compactAppearance = look
    bar.scrollEdgeAppearance = look
    bar.setItems([item], animated: false)
    host.addSubview(bar)
    host.onLayout = { [weak self] in self?.layout() }
  }

  private func layout() {
    let width = host.bounds.width
    let fit = bar.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
    let height = max(fit.height, 44)
    bar.frame = CGRect(
      x: 0, y: max(0, (host.bounds.height - height) / 2), width: width, height: height
    )
    report(CGSize(width: width, height: height))
  }

  override func apply(_ a: [String: Any]) {
    let tint = NativeGlass.color(a["tint"])
    bar.tintColor = NativeGlass.color(a["foreground"]) ?? .label
    item.title = a["title"] as? String
    if let fg = NativeGlass.color(a["titleColor"]) {
      let look = bar.standardAppearance.copy()
      look.titleTextAttributes[.foregroundColor] = fg
      bar.standardAppearance = look
      bar.compactAppearance = look
      bar.scrollEdgeAppearance = look
    }

    if (a["back"] as? NSNumber)?.boolValue ?? true {
      if item.leftBarButtonItem == nil {
        let back = UIBarButtonItem(
          image: UIImage(systemName: "chevron.backward"),
          primaryAction: UIAction { [weak self] _ in self?.send("back") }
        )
        item.leftBarButtonItem = back
      }
      item.leftBarButtonItem?.accessibilityLabel = (a["backLabel"] as? String) ?? "Back"
    } else {
      item.leftBarButtonItem = nil
    }

    let list = (a["items"] as? [[String: Any]]) ?? []
    let key = list.map { ($0["id"] as? String) ?? "" }
    if key != trailingKey {
      trailingKey = key
      trailing = list.map { d in
        let id = (d["id"] as? String) ?? ""
        return UIBarButtonItem(primaryAction: UIAction { [weak self] _ in
          self?.send("item", id)
        })
      }
      // One group: iOS 26 draws the group in a single glass capsule.
      item.trailingItemGroups = trailing.isEmpty
        ? []
        : [UIBarButtonItemGroup(barButtonItems: trailing, representativeItem: nil)]
    }
    for (i, d) in list.enumerated() where i < trailing.count {
      let b = trailing[i]
      let selected = (d["selected"] as? NSNumber)?.boolValue ?? false
      if let title = d["title"] as? String {
        b.title = title
        b.image = nil
      } else {
        let name = selected ? (d["selectedSymbol"] as? String ?? d["symbol"]) : d["symbol"]
        b.image = NativeGlass.image(name)
        b.title = nil
      }
      b.tintColor = selected ? tint : nil
      b.accessibilityLabel = d["label"] as? String
      b.accessibilityTraits = selected ? [.button, .selected] : .button
    }
    host.setNeedsLayout()
  }
}

// MARK: - Segmented control

/// Apple's UISegmentedControl (EN | हि, theme). Compact ones sit in their
/// own glass capsule; full-width ones (settings) are the plain system control.
@available(iOS 26.0, *)
final class NativeSegmentedView: NativeChannelView {
  private let glass = UIVisualEffectView(effect: UIGlassEffect())
  private let control = UISegmentedControl()
  private var labels: [String] = []
  private var compact = false
  private let haptic = UISelectionFeedbackGenerator()

  override func setUp() {
    glass.cornerConfiguration = .capsule()
    host.addSubview(glass)
    host.addSubview(control)
    control.addAction(UIAction { [weak self] _ in
      guard let self = self else { return }
      self.haptic.selectionChanged()
      self.send("select", self.control.selectedSegmentIndex)
    }, for: .valueChanged)
    host.onLayout = { [weak self] in self?.layout() }
  }

  private func layout() {
    let b = host.bounds
    let fit = control.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: 0))
    if compact {
      glass.isHidden = false
      glass.frame = b
      control.frame = b.insetBy(dx: 4, dy: 4)
      report(CGSize(width: fit.width + 8, height: max(fit.height + 8, 44)))
    } else {
      glass.isHidden = true
      control.frame = CGRect(x: 0, y: (b.height - fit.height) / 2, width: b.width, height: fit.height)
      report(CGSize(width: b.width, height: max(fit.height, 44)))
    }
  }

  override func apply(_ a: [String: Any]) {
    compact = (a["compact"] as? NSNumber)?.boolValue ?? false
    let list = (a["labels"] as? [String]) ?? []
    if list != labels {
      labels = list
      control.removeAllSegments()
      for (i, title) in list.enumerated() {
        control.insertSegment(withTitle: title, at: i, animated: false)
        if compact { control.setWidth(44, forSegmentAt: i) }
      }
    }
    let selected = (a["selected"] as? NSNumber)?.intValue ?? 0
    if control.selectedSegmentIndex != selected { control.selectedSegmentIndex = selected }
    if compact {
      control.selectedSegmentTintColor = NativeGlass.color(a["tint"])?.withAlphaComponent(0.25)
    }
    control.accessibilityLabel = a["label"] as? String
  }
}

// MARK: - Switch

/// Apple's UISwitch (Liquid Glass thumb on iOS 26), for settings toggles.
@available(iOS 26.0, *)
final class NativeSwitchView: NativeChannelView {
  private let control = UISwitch()

  override func setUp() {
    host.addSubview(control)
    control.addAction(UIAction { [weak self] _ in
      guard let self = self else { return }
      self.send("toggle", self.control.isOn)
    }, for: .valueChanged)
    host.onLayout = { [weak self] in
      guard let self = self else { return }
      let fit = self.control.intrinsicContentSize
      let b = self.host.bounds
      self.control.frame = CGRect(
        x: (b.width - fit.width) / 2,
        y: (b.height - fit.height) / 2,
        width: fit.width,
        height: fit.height
      )
      self.report(CGSize(width: fit.width, height: max(b.height, 44)))
    }
  }

  override func apply(_ a: [String: Any]) {
    let on = (a["value"] as? NSNumber)?.boolValue ?? false
    if control.isOn != on { control.setOn(on, animated: control.window != nil) }
    control.isEnabled = (a["enabled"] as? NSNumber)?.boolValue ?? true
    control.onTintColor = NativeGlass.color(a["tint"])
    control.accessibilityLabel = a["label"] as? String
  }
}

// MARK: - Toast pill

/// A glass capsule with a symbol, a title and a softer line, like the
/// system's own banners. A tap sends "tap".
@available(iOS 26.0, *)
final class NativeToastView: NativeChannelView {
  private let glass: UIVisualEffectView = {
    let effect = UIGlassEffect()
    effect.isInteractive = true
    return UIVisualEffectView(effect: effect)
  }()
  private let icon = UIImageView()
  private let title = UILabel()
  private let subtitle = UILabel()
  private let row = UIStackView()
  private var maxWidth: CGFloat = 360
  private var bounced = false

  override func setUp() {
    glass.cornerConfiguration = .capsule()
    host.addSubview(glass)
    icon.contentMode = .scaleAspectFit
    icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .subheadline, scale: .medium)
    icon.setContentHuggingPriority(.required, for: .horizontal)
    title.font = .systemFont(ofSize: 15, weight: .semibold)
    title.textColor = .label
    subtitle.font = .systemFont(ofSize: 15, weight: .regular)
    subtitle.textColor = .secondaryLabel
    title.setContentCompressionResistancePriority(.required, for: .horizontal)
    for l in [title, subtitle] {
      l.numberOfLines = 1
      l.lineBreakMode = .byTruncatingTail
    }
    row.axis = .horizontal
    row.alignment = .center
    row.spacing = 8
    row.setCustomSpacing(10, after: icon)
    for v in [icon, title, subtitle] { row.addArrangedSubview(v) }
    glass.contentView.addSubview(row)
    glass.isAccessibilityElement = true
    glass.accessibilityTraits = .button
    glass.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    host.onLayout = { [weak self] in self?.layout() }
    // One bounce of the symbol when the pill first appears. Symbol effects
    // follow the system Reduce Motion setting on their own.
    host.onWindow = { [weak self] in
      guard let self = self, !self.bounced, self.host.window != nil else { return }
      self.bounced = true
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
        self.icon.addSymbolEffect(.bounce, options: .nonRepeating)
      }
    }
  }

  @objc private func tapped() { send("tap") }

  private func layout() {
    let b = host.bounds
    let pad: CGFloat = 18
    let fit = row.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
    let width = min(fit.width + pad * 2, maxWidth)
    glass.frame = b
    row.frame = CGRect(x: pad, y: 0, width: max(b.width - pad * 2, 0), height: b.height)
    report(CGSize(width: width, height: max(b.height, 44)))
  }

  override func apply(_ a: [String: Any]) {
    if let w = (a["maxWidth"] as? NSNumber)?.doubleValue { maxWidth = CGFloat(w) }
    icon.image = NativeGlass.image(a["symbol"])
    icon.tintColor = NativeGlass.color(a["tint"])
    icon.isHidden = icon.image == nil
    title.text = a["title"] as? String
    subtitle.text = a["subtitle"] as? String
    subtitle.isHidden = (subtitle.text ?? "").isEmpty
    glass.accessibilityLabel = a["label"] as? String
  }
}

// MARK: - Glass panel

/// One plain glass surface, tinted with the app's surface colour so the
/// content on it stays warm and readable. Takes no touches: Flutter hit
/// tests the sheet's content and keeps this view out of it.
@available(iOS 26.0, *)
final class NativeGlassPanelView: NativeChannelView {
  private let glass = UIVisualEffectView(effect: UIGlassEffect())

  override func setUp() {
    host.isUserInteractionEnabled = false
    glass.isUserInteractionEnabled = false
    glass.clipsToBounds = true
    glass.layer.cornerCurve = .continuous
    host.addSubview(glass)
    host.onLayout = { [weak self] in
      guard let self = self else { return }
      self.glass.frame = self.host.bounds
    }
  }

  override func apply(_ a: [String: Any]) {
    let effect = UIGlassEffect()
    effect.tintColor = NativeGlass.color(a["fill"])
    glass.effect = effect
    glass.layer.cornerRadius = CGFloat((a["radius"] as? NSNumber)?.doubleValue ?? 28)
  }
}

// MARK: - Action sheet

/// Long-press menus as the system action sheet.
final class NativeActionSheet: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: NativeGlass.prefix + "native_actions",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(NativeActionSheet(), channel: channel)
  }

  private static func topController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "show",
          let a = call.arguments as? [String: Any],
          let top = Self.topController()
    else {
      result(FlutterMethodNotImplemented)
      return
    }
    var done = false
    let finish: (Any?) -> Void = { value in
      guard !done else { return }
      done = true
      result(value)
    }
    let sheet = UIAlertController(
      title: a["title"] as? String,
      message: a["message"] as? String,
      preferredStyle: .actionSheet
    )
    for d in (a["actions"] as? [[String: Any]]) ?? [] {
      let id = (d["id"] as? String) ?? ""
      let destructive = (d["destructive"] as? NSNumber)?.boolValue == true
      sheet.addAction(UIAlertAction(
        title: d["title"] as? String,
        style: destructive ? .destructive : .default
      ) { _ in finish(id) })
    }
    sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in finish(nil) })
    if let p = sheet.popoverPresentationController {
      p.sourceView = top.view
      if let r = a["rect"] as? [String: Any] {
        func v(_ k: String) -> CGFloat { CGFloat((r[k] as? NSNumber)?.doubleValue ?? 0) }
        p.sourceRect = CGRect(x: v("x"), y: v("y"), width: v("width"), height: v("height"))
      } else {
        p.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY, width: 0, height: 0)
      }
    }
    top.present(sheet, animated: true)
  }
}
