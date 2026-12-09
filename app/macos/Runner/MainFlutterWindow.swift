import Cocoa
import FlutterMacOS
import Network
import UserNotifications
import WebKit

class MainFlutterWindow: NSWindow {
  private(set) var bridge: DesktopBridge?

  override func awakeFromNib() {
    let project = FlutterDartProject()
    // The Dart side reads --autostart, --hidden, and --data-dir from its
    // arguments.
    project.dartEntrypointArguments = Array(CommandLine.arguments.dropFirst())
    let flutterViewController = FlutterViewController(project: project)
    self.contentViewController = flutterViewController
    self.title = "BlueGate VPN"
    self.setContentSize(NSSize(width: 820, height: 680))
    // The smallest window the pages are laid out for.
    self.contentMinSize = NSSize(width: 400, height: 480)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    bridge = DesktopBridge(
      messenger: flutterViewController.engine.binaryMessenger, window: self)

    super.awakeFromNib()
  }
}

/// The native side of lib/desktop/desktop_bridge.dart (channel
/// "app/desktop"), as windows/runner/desktop_bridge.cpp and
/// linux/runner/desktop_bridge.cc are elsewhere: the window's close button,
/// the menu bar icon and its menu, notifications, starting at sign-in
/// (a LaunchAgent), and the browser sign-in's web view proxy. While the
/// window is hidden the app lives in the menu bar only, without a Dock
/// icon.
class DesktopBridge: NSObject, NSWindowDelegate, UNUserNotificationCenterDelegate {
  private let channel: FlutterMethodChannel
  private weak var window: NSWindow?
  private var statusItem: NSStatusItem?
  private var iconPath = ""
  private var allowClose = false

  private static let label = "com.bluegate.firefoxvpn"

  init(messenger: FlutterBinaryMessenger, window: NSWindow) {
    channel = FlutterMethodChannel(name: "app/desktop", binaryMessenger: messenger)
    self.window = window
    super.init()
    window.delegate = self
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    UNUserNotificationCenter.current().delegate = self
    NotificationCenter.default.addObserver(
      self, selector: #selector(didFinishLaunching(_:)),
      name: NSApplication.didFinishLaunchingNotification, object: nil)
  }

  @objc private func didFinishLaunching(_ notification: Notification) {
    // Started at sign-in, or by an update of the app that was in the menu
    // bar: stay in the menu bar, without a Dock icon (the menu bar icon
    // follows in a moment, from setTray).
    if CommandLine.arguments.contains("--autostart") || CommandLine.arguments.contains("--hidden") {
      NSApp.setActivationPolicy(.accessory)
      hide()
    }
    // Opening the app again (Finder, the Dock, Spotlight) brings the
    // window up, also from the menu bar.
    NSAppleEventManager.shared().setEventHandler(
      self, andSelector: #selector(reopen(_:withReplyEvent:)),
      forEventClass: AEEventClass(kCoreEventClass),
      andEventID: AEEventID(kAEReopenApplication))
  }

  @objc private func reopen(
    _ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor
  ) {
    show()
    channel.invokeMethod("shown", arguments: nil)
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "setTray":
      setTray(args)
    case "notify":
      notify(title: args["title"] as? String ?? "", body: args["body"] as? String ?? "")
    case "setAutostart":
      if !setAutostart(args["enabled"] as? Bool ?? false) {
        result(FlutterError(code: "autostart_failed", message: "LaunchAgent could not be updated", details: nil))
        return
      }
    case "pickProgram":
      result(pickProgram(title: args["title"] as? String ?? ""))
      return
    case "show":
      show()
    case "hide":
      hide()
    case "wrapLicenseKey":
      if let key = args["key"] as? String, let wrapped = wrapLicenseKey(key) {
        result(wrapped)
      } else {
        result(FlutterError(code: "key_wrap_failed", message: "Keychain store failed", details: nil))
      }
      return
    case "unwrapLicenseKey":
      if let wrapped = args["wrapped"] as? String, let key = unwrapLicenseKey(wrapped) {
        result(key)
      } else {
        result(FlutterError(code: "key_wrap_failed", message: "Keychain read failed", details: nil))
      }
      return
    case "setWebViewProxy":
      result(setWebViewProxy(args["address"] as? String))
      return
    case "quit":
      allowClose = true
      if let item = statusItem {
        NSStatusBar.system.removeStatusItem(item)
      }
      result(nil)
      NSApp.terminate(nil)
      return
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    result(nil)
  }

  /// The program the user picks in the system's open dialog, or nil
  /// when they cancel (audit important 27: this method was missing
  /// on macOS, so the Dart call threw MissingPluginException).
  private func pickProgram(title: String) -> String? {
    let panel = NSOpenPanel()
    panel.title = title
    panel.canChooseFiles = true
    panel.canChooseDirectories = false
    panel.allowsMultipleSelection = false
    panel.treatsFilePackagesAsDirectories = false
    NSApp.activate(ignoringOtherApps: true)
    guard panel.runModal() == .OK, let url = panel.url else { return nil }
    // A picked .app is the bundle; the bypass identity is the executable
    // inside it (CFBundleExecutable), which is what the kernel reports
    // for the running program. The bundle path itself would never match.
    if url.pathExtension == "app", let executable = Bundle(url: url)?.executableURL {
      return executable.path
    }
    return url.path
  }

  /// The browser sign-in's web view goes through the core's sign-in proxy
  /// (an address, "127.0.0.1:port"), or straight out again (nil). It is set
  /// on the default website data store, which the app's web views use, for
  /// the connections they start from then on. It needs macOS 14; earlier,
  /// it answers false and the view connects by itself.
  private func setWebViewProxy(_ address: String?) -> Bool {
    guard #available(macOS 14.0, *) else { return false }
    let store = WKWebsiteDataStore.default()
    guard let address = address, !address.isEmpty else {
      store.proxyConfigurations = []
      return true
    }
    guard let colon = address.lastIndex(of: ":"),
      let number = UInt16(address[address.index(after: colon)...]),
      let port = NWEndpoint.Port(rawValue: number)
    else { return false }
    let host = NWEndpoint.Host(String(address[..<colon]))
    store.proxyConfigurations = [
      ProxyConfiguration(httpCONNECTProxy: .hostPort(host: host, port: port))
    ]
    return true
  }

  // License data key in the login Keychain (package 7): one fixed
  // account, updated on every wrap — a fresh random account per wrap
  // leaked an orphaned Keychain item each time.
  private func wrapLicenseKey(_ keyB64: String) -> String? {
    guard let key = Data(base64Encoded: keyB64) else { return nil }
    let account = "license-key"
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "com.bluegate.firefoxvpn.license",
      kSecAttrAccount as String: account,
    ]
    let attrs: [String: Any] = [
      kSecValueData as String: key,
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
    ]
    var status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
    if status == errSecItemNotFound {
      status = SecItemAdd(query.merging(attrs) { _, new in new } as CFDictionary, nil)
    }
    guard status == errSecSuccess else { return nil }
    return "keychain:\(account)"
  }

  private func unwrapLicenseKey(_ wrapped: String) -> String? {
    guard wrapped.hasPrefix("keychain:") else { return nil }
    let account = String(wrapped.dropFirst("keychain:".count))
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "com.bluegate.firefoxvpn.license",
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
      let key = item as? Data
    else { return nil }
    return key.base64EncodedString()
  }

  func windowShouldClose(_ sender: NSWindow) -> Bool {
    if allowClose {
      return true
    }
    channel.invokeMethod("closeRequested", arguments: nil)
    return false
  }

  private func show() {
    NSApp.setActivationPolicy(.regular)
    window?.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  private func hide() {
    window?.orderOut(nil)
    if statusItem != nil {
      NSApp.setActivationPolicy(.accessory)
    }
  }

  // The menu bar icon: the state's icon and the menu, which a click opens,
  // as menu bar icons do.
  private func setTray(_ args: [String: Any]) {
    if statusItem == nil {
      statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    }
    guard let item = statusItem else {
      return
    }
    let path = args["icon"] as? String ?? ""
    if path != iconPath, let image = NSImage(contentsOfFile: path) {
      image.size = NSSize(width: 18, height: 18)
      item.button?.image = image
      iconPath = path
    }
    item.button?.toolTip = args["tooltip"] as? String
    let menu = buildMenu(args["items"] as? [[String: Any]] ?? [])
    menu.userInterfaceLayoutDirection =
      (args["rtl"] as? Bool ?? false) ? .rightToLeft : .leftToRight
    item.menu = menu
  }

  private func buildMenu(_ entries: [[String: Any]]) -> NSMenu {
    let menu = NSMenu()
    menu.autoenablesItems = false
    for entry in entries {
      if entry["separator"] as? Bool ?? false {
        menu.addItem(.separator())
        continue
      }
      let item = NSMenuItem(title: entry["label"] as? String ?? "", action: nil, keyEquivalent: "")
      item.isEnabled = entry["enabled"] as? Bool ?? true
      item.state = (entry["checked"] as? Bool ?? false) ? .on : .off
      if let children = entry["children"] as? [[String: Any]], !children.isEmpty {
        item.submenu = buildMenu(children)
      } else {
        item.tag = entry["id"] as? Int ?? 0
        item.target = self
        item.action = #selector(menuItemChosen(_:))
      }
      menu.addItem(item)
    }
    return menu
  }

  @objc private func menuItemChosen(_ sender: NSMenuItem) {
    if sender.tag > 0 {
      channel.invokeMethod("trayMenu", arguments: sender.tag)
    }
  }

  // A notification; clicking it opens the window, as the menu's Open does.
  private func notify(title: String, body: String) {
    let center = UNUserNotificationCenter.current()
    center.requestAuthorization(options: [.alert]) { granted, _ in
      guard granted else {
        return
      }
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      center.add(
        UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    DispatchQueue.main.async {
      self.channel.invokeMethod("trayClicked", arguments: nil)
    }
    completionHandler()
  }

  // The LaunchAgent that starts this copy of the app at sign-in, in the
  // menu bar.
  private func setAutostart(_ enabled: Bool) -> Bool {
    let url = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent("Library/LaunchAgents/\(DesktopBridge.label).plist")
    guard enabled, let executable = Bundle.main.executablePath else {
      if enabled { return false }
      do {
        try FileManager.default.removeItem(at: url)
      } catch let error as NSError where error.code == NSFileNoSuchFileError {
        return true
      } catch {
        return false
      }
      return true
    }
    let agent: [String: Any] = [
      "Label": DesktopBridge.label,
      "ProgramArguments": [executable, "--autostart"],
      "RunAtLoad": true,
      "ProcessType": "Interactive",
    ]
    do {
      try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      let data = try PropertyListSerialization.data(
        fromPropertyList: agent, format: .xml, options: 0)
      try data.write(to: url, options: .atomic)
      return true
    } catch {
      return false
    }
  }
}
