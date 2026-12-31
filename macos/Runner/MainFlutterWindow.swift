import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var accessibilityChannel: FlutterEventChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.title = "BiliBeats"
    self.contentMinSize = NSSize(width: 800, height: 600)
    self.setContentSize(initialContentSize())
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    let channel = FlutterEventChannel(
      name: "bilibeats/window_accessibility",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    channel.setStreamHandler(TransparencyPreferenceStream())
    accessibilityChannel = channel

    super.awakeFromNib()
  }

  private func initialContentSize() -> NSSize {
    // Start at 3:2 and scale to the available display, without locking resize.
    let preferred = NSSize(width: 1260, height: 840)
    guard let visible = (screen ?? NSScreen.main)?.visibleFrame else {
      return preferred
    }
    let available = contentRect(forFrameRect: visible.insetBy(dx: 24, dy: 24)).size
    let scale = min(1, available.width / preferred.width, available.height / preferred.height)
    return NSSize(
      width: max(contentMinSize.width, (preferred.width * scale).rounded(.down)),
      height: max(contentMinSize.height, (preferred.height * scale).rounded(.down))
    )
  }
}

private final class TransparencyPreferenceStream: NSObject, FlutterStreamHandler {
  private let workspace = NSWorkspace.shared
  private var observer: NSObjectProtocol?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    stopListening()
    events(workspace.accessibilityDisplayShouldReduceTransparency)
    observer = workspace.notificationCenter.addObserver(
      forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
      object: nil,
      queue: .main
    ) { _ in
      events(NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency)
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    stopListening()
    return nil
  }

  private func stopListening() {
    if let observer = observer {
      workspace.notificationCenter.removeObserver(observer)
      self.observer = nil
    }
  }

  deinit {
    stopListening()
  }
}
