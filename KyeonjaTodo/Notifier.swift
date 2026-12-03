import Foundation
import UserNotifications

enum Notifier {
    /// 같은 앱은 30분에 한 번만 알린다.
    static let cooldown: TimeInterval = 30 * 60

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func isAllowed() async -> Bool {
        let s = await UNUserNotificationCenter.current().notificationSettings()
        return s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
    }

    enum Outcome {
        case sent, nothingPending, coolingDown
    }

    /// 앱이 열렸을 때 부른다. 남은 할 일이 있고 30분이 지났으면 알림을 띄운다.
    /// `force`는 연결 안내 화면의 "알림 미리 보기"용 (30분 제한을 무시).
    @MainActor
    @discardableResult
    static func fire(for app: LinkedApp, store: TodoStore, force: Bool = false) async -> Outcome {
        let pending = store.pending(for: app.id)
        guard !pending.isEmpty else { return .nothingPending }

        if !force, let last = store.lastNotified[app.id],
           Date().timeIntervalSince(last) < cooldown {
            return .coolingDown
        }

        let content = UNMutableNotificationContent()
        content.title = "\(app.emoji) \(app.name) 켰네"
        let shown = pending.prefix(4).map { "• \($0.title)" }
        var body = "아직 안 한 거\n" + shown.joined(separator: "\n")
        if pending.count > shown.count {
            body += "\n외 \(pending.count - shown.count)개"
        }
        content.body = body
        content.sound = .default
        content.threadIdentifier = app.id

        // 같은 앱 알림은 새 것으로 덮어써서 알림센터에 쌓이지 않게.
        let request = UNNotificationRequest(identifier: "open-\(app.id)", content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
        store.markNotified(app.id)
        return .sent
    }
}
