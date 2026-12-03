import DeviceActivity
import Foundation
import UserNotifications

/// 스크린타임이 "고른 앱을 몇 초 썼다"고 알려 주면 할 일 알림을 띄운다.
final class Monitor: DeviceActivityMonitor {
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        ScreenTimeWatch.rearm(activity)

        let pending = SharedData.pendingTodos()
        guard !pending.isEmpty, ScreenTimeWatch.takeCooldown(activity) else { return }

        let content = UNMutableNotificationContent()
        content.title = "켜자마자 · 아직 안 한 거"
        let shown = pending.prefix(4).map { "• \($0.title)" }
        var body = shown.joined(separator: "\n")
        if pending.count > shown.count { body += "\n외 \(pending.count - shown.count)개" }
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(identifier: "screentime", content: content, trigger: nil)
        // 확장은 금방 끝나므로 알림이 등록될 때까지 잠깐 기다린다.
        let done = DispatchSemaphore(value: 0)
        UNUserNotificationCenter.current().add(request) { _ in done.signal() }
        _ = done.wait(timeout: .now() + 3)
    }
}
