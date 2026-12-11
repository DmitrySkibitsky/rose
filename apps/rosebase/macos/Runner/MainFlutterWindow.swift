import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // The engine starts only with a window on the screen: it is transparent
    // until rose_shell's plugin has put it in its place, or failed to.
    alphaValue = 0
    DispatchQueue.main.asyncAfter(deadline: .now() + 5) { self.alphaValue = 1 }

    super.awakeFromNib()
  }
}
