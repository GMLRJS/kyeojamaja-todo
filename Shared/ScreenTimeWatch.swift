import DeviceActivity
import FamilyControls
import Foundation

/// 스크린타임으로 고른 앱이 켜졌는지 지켜본다.
/// 고른 앱마다 감시 하나씩: "이 앱을 threshold만큼 쓰면" 신호 → 알림 → 다시 감시 시작.
enum ScreenTimeWatch {
    /// 몇 초 쓰면 알릴지. 너무 짧으면 애플이 무시한다는 말이 있어 실제 폰에서 재 볼 값.
    static let threshold = DateComponents(second: 3)
    /// 같은 앱은 30분에 한 번만.
    static let cooldown: TimeInterval = 30 * 60

    static let eventName = DeviceActivityEvent.Name("opened")
    static let prefix = "kyeonja.watch."
    private static let selectionKey = "screenTimeSelection"

    static var schedule: DeviceActivitySchedule {
        DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )
    }

    static func loadSelection() -> FamilyActivitySelection {
        guard let data = SharedData.defaults.data(forKey: selectionKey),
              let sel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return FamilyActivitySelection() }
        return sel
    }

    static func saveSelection(_ sel: FamilyActivitySelection) {
        if let data = try? JSONEncoder().encode(sel) {
            SharedData.defaults.set(data, forKey: selectionKey)
        }
    }

    /// 고른 앱 전체를 처음부터 다시 감시한다. (앱 고르기를 바꿀 때)
    static func restartAll() {
        let center = DeviceActivityCenter()
        center.stopMonitoring()
        let sel = loadSelection()
        var i = 0
        for token in sel.applicationTokens {
            let event = DeviceActivityEvent(
                applications: [token], threshold: threshold, includesPastActivity: false)
            try? center.startMonitoring(
                DeviceActivityName(prefix + "\(i)"), during: schedule, events: [eventName: event])
            i += 1
        }
        for token in sel.categoryTokens {
            let event = DeviceActivityEvent(
                categories: [token], threshold: threshold, includesPastActivity: false)
            try? center.startMonitoring(
                DeviceActivityName(prefix + "\(i)"), during: schedule, events: [eventName: event])
            i += 1
        }
    }

    /// 신호를 받은 감시 하나를 지금부터 다시 센다. (안 하면 하루에 한 번만 울림)
    static func rearm(_ activity: DeviceActivityName) {
        let center = DeviceActivityCenter()
        let events = center.events(for: activity)
        guard !events.isEmpty else { return }
        center.stopMonitoring([activity])
        try? center.startMonitoring(activity, during: schedule, events: events)
    }

    /// 30분이 지났으면 true를 돌려주고 시각을 남긴다.
    static func takeCooldown(_ activity: DeviceActivityName) -> Bool {
        let key = "lastNotified." + activity.rawValue
        let now = Date()
        if let last = SharedData.defaults.object(forKey: key) as? Date,
           now.timeIntervalSince(last) < cooldown {
            return false
        }
        SharedData.defaults.set(now, forKey: key)
        return true
    }
}
