import AppKit
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    var item: NSStatusItem!
    var previous: String?
    var timer: Timer?
    var notificationsReady = false
    var notificationsAllowed = false
    var notificationError: String?
    let statusURL = URL(fileURLWithPath: "/var/db/local.gfn-optimizer/status.json")
    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.notificationsAllowed = granted
                self?.notificationError = error?.localizedDescription
                self?.notificationsReady = true
                self?.update()
            }
        }
        update()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.update() }
    }
    func update() {
        var mode = "unavailable"
        if let data = try? Data(contentsOf: statusURL),
           let state = try? JSONDecoder().decode(Status.self, from: data),
           (0..<10).contains(Date().timeIntervalSince(state.timestamp)) {
            mode = state.mode.rawValue
        }
        let title: String
        let body: String
        switch mode {
        case "active":
            title = "GFN-spelläge aktivt"
            body = "AWDL är pausat och verifierat av. AirDrop och trådlös kontinuitet är tillfälligt otillgängliga."
            item.button?.title = "GFN ●"
        case "idle":
            title = "GFN-spelläge av – AWDL återställt"
            body = "Nätverksinterfacet har återställts till sitt ursprungsläge. Om du stängt av Platstjänster: slå på dem igen i Systeminställningar."
            item.button?.title = "GFN ○"
        default:
            title = "GFN-spelläge kräver åtgärd"
            body = "Hjälpprocessen saknas eller kunde inte verifiera nätverksläget. Kontrollera installationen; spelläget är inte bekräftat."
            item.button?.title = "GFN !"
        }
        item.button?.toolTip = title + "\n" + body
        let menu = NSMenu()
        let heading = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        heading.isEnabled = false; menu.addItem(heading)
        if notificationsReady && (!notificationsAllowed || notificationError != nil) {
            item.button?.title = (item.button?.title ?? "GFN") + " !"
            menu.addItem(withTitle: "Notiser av eller fel – öppna inställningar…", action: #selector(notificationSettings), keyEquivalent: "")
            item.button?.toolTip = title + "\nNotiser är avstängda eller misslyckades. Kontrollera Notiser i Systeminställningar."
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Öppna Platstjänster…", action: #selector(location), keyEquivalent: "")
        menu.addItem(withTitle: "Visa instruktioner…", action: #selector(instructions), keyEquivalent: "")
        menu.addItem(withTitle: "Skicka testnotis", action: #selector(testNotification), keyEquivalent: "")
        item.menu = menu
        if notificationsReady && previous != mode {
            notify(title, body)
            previous = mode
        }
    }
    func notify(_ title: String, _ body: String) {
        guard notificationsAllowed else { return }
        let content = UNMutableNotificationContent()
        content.title = title; content.body = body; content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)) { [weak self] error in
            if let error {
                DispatchQueue.main.async {
                    self?.notificationError = error.localizedDescription
                    self?.update()
                }
            }
        }
    }
    @objc func notificationSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.notificationsAllowed = settings.authorizationStatus == .authorized
                self?.update()
            }
        }
    }
    @objc func location() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")!)
    }
    @objc func instructions() {
        NSWorkspace.shared.open(Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/Instructions.txt"))
    }
    @objc func testNotification() { notify("GFN Optimizer", "Notiser fungerar. Menyraden visar alltid det verifierade läget.") }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

@main struct OptimizerApp {
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { application.run() }
    }
}
