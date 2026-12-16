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
  private var waiting: Timer?

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    events = WindowEvents(binaryMessenger: registrar.messenger)
  }

  deinit {
    waiting?.invalidate()
    observers.forEach(NotificationCenter.default.removeObserver)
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
    window?.contentMinSize = NSSize(width: Int(width), height: Int(height))
  }

  /// The desktop draws the title bar: the runner keeps the standard one.
  func ownTitleBar() throws -> Bool { false }

  func startMove() throws {
    guard let window, let event = NSApp.currentEvent else { return }
    window.performDrag(with: event)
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
