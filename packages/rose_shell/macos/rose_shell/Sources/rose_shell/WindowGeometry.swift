import Cocoa
import FlutterMacOS

/// Puts the window where it was and reports where the user puts it, in
/// points, with the y axis up as macOS counts it.
final class WindowGeometry: WindowApi {
  /// A drag or a resize notifies per step; the app hears of the geometry
  /// once it has rested this long.
  private static let reportDelay = 0.3

  private let registrar: FlutterPluginRegistrar
  private let events: WindowEvents
  private var observers: [NSObjectProtocol] = []
  private var buttonObservers: [NSObjectProtocol] = []
  private var waiting: Timer?
  /// The app's title bar's height, in points; nil until the app says.
  private var titleBarHeight: CGFloat?

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    events = WindowEvents(binaryMessenger: registrar.messenger)
  }

  deinit {
    waiting?.invalidate()
    (observers + buttonObservers).forEach(NotificationCenter.default.removeObserver)
  }

  private var window: NSWindow? { registrar.view?.window }

  func restore(saved: WindowState) throws {
    guard let window else { return }
    if let x = saved.x, let y = saved.y, let width = saved.width, let height = saved.height,
      width > 0, height > 0
    {
      let frame = NSRect(x: Int(x), y: Int(y), width: Int(width), height: Int(height))
      window.setFrame(frame, display: true)
      // Its screen may be gone.
      if !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) {
        window.center()
      }
    }
    if saved.maximized == true, !window.isZoomed { window.zoom(nil) }
    // The runner keeps the window transparent until it is in its place.
    window.alphaValue = 1
    observe(window)
  }

  func setMinimumSize(width: Int64, height: Int64) throws {
    guard let window else { return }
    let minimum = NSSize(width: Int(width), height: Int(height))
    window.contentMinSize = minimum
    // AppKit holds the user's next resize to it, but leaves a window that is
    // already smaller as it is.
    guard !window.styleMask.contains(.fullScreen) else { return }
    let least = window.frameRect(forContentRect: NSRect(origin: .zero, size: minimum)).size
    let old = window.frame
    guard old.width < least.width || old.height < least.height else { return }
    var frame = old
    frame.size.width = max(old.width, least.width)
    frame.size.height = max(old.height, least.height)
    // It grows to the right and down, then is moved back onto its screen.
    frame.origin.y = old.maxY - frame.height
    if let screen = window.screen?.visibleFrame {
      frame.origin.x = max(min(frame.origin.x, screen.maxX - frame.width), screen.minX)
      frame.origin.y = min(max(frame.origin.y, screen.minY), screen.maxY - frame.height)
    }
    window.setFrame(frame, display: true)
  }

  /// Hides the window's title and lays the app's view under the title bar,
  /// which turns transparent: the app draws its own there, and the window's
  /// buttons stay the desktop's, over it (`setTitleBarHeight`).
  func ownTitleBar() throws -> Bool {
    guard let window else { return false }
    window.styleMask.insert(.fullSizeContentView)
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    observeButtons(window)
    return true
  }

  func startMove() throws {
    guard let window, let event = NSApp.currentEvent else { return }
    window.performDrag(with: event)
  }

  /// The window's edges stay the desktop's: the title bar covers none.
  func startResize(edge: WindowEdge) throws {}

  /// What the user chose in the system settings (Desktop & Dock, "Double-click
  /// a window's title bar to"): zoom by default.
  func doubleClickTitleBar() throws {
    guard let window else { return }
    switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
    case "Minimize": window.miniaturize(nil)
    case "None": break
    default: window.zoom(nil)
    }
  }

  func setTitleBarHeight(height: Double) throws {
    titleBarHeight = CGFloat(height)
    placeButtons()
  }

  func minimize() throws { window?.miniaturize(nil) }

  func toggleMaximize() throws { window?.zoom(nil) }

  func close() throws { window?.performClose(nil) }

  private func observe(_ window: NSWindow) {
    guard observers.isEmpty else { return }
    let center = NotificationCenter.default
    for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
      observers.append(
        center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
          self?.reportSoon()
        })
    }
    // A change made just before closing still reaches the app.
    observers.append(
      center.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) {
        [weak self] _ in
        guard let self, self.waiting != nil else { return }
        self.report()
      })
  }

  /// Places the window's buttons again whenever AppKit lays out the title
  /// bar anew: after a resize and out of full screen.
  private func observeButtons(_ window: NSWindow) {
    guard buttonObservers.isEmpty else { return }
    let center = NotificationCenter.default
    for name in [NSWindow.didResizeNotification, NSWindow.didExitFullScreenNotification] {
      buttonObservers.append(
        center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
          self?.placeButtons()
        })
    }
  }

  /// Centres the window's buttons in the app's title bar, which is taller
  /// than the desktop's: the view that holds them grows to its height, and
  /// each button keeps its place along the bar.
  private func placeButtons() {
    guard let window, let height = titleBarHeight, !window.styleMask.contains(.fullScreen),
      let close = window.standardWindowButton(.closeButton),
      let container = close.superview?.superview
    else { return }
    var frame = container.frame
    frame.size.height = height
    frame.origin.y = window.frame.height - height
    container.frame = frame
    for type in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      guard let button = window.standardWindowButton(type), let bar = button.superview else {
        continue
      }
      var place = button.frame
      place.origin.y = (bar.frame.height - place.height) / 2
      button.setFrameOrigin(place.origin)
    }
  }

  private func reportSoon() {
    waiting?.invalidate()
    waiting = Timer.scheduledTimer(withTimeInterval: Self.reportDelay, repeats: false) {
      [weak self] _ in self?.report()
    }
  }

  private func report() {
    waiting?.invalidate()
    waiting = nil
    // A full screen is a space of its own, not a place to open in.
    guard let window, !window.styleMask.contains(.fullScreen) else { return }
    var state = WindowState()
    state.maximized = window.isZoomed
    if !window.isZoomed {
      state.x = Int64(window.frame.minX)
      state.y = Int64(window.frame.minY)
      state.width = Int64(window.frame.width)
      state.height = Int64(window.frame.height)
    }
    // No answer is waited for: an app that is closing may give none.
    let events = events
    let reported = state
    Task { @MainActor in try? await events.changed(state: reported) }
  }
}
