import Foundation

/// 알림 간격 설정. 앱·스크린타임 감지가 같이 읽는다.
enum AlertSettings {
    static let minutesKey = "alertMinutes"
    static let perAppKey = "alertPerApp"
    static let choices = Array(stride(from: 10, through: 120, by: 10))

    /// 몇 분에 한 번 알릴지 (10분 단위, 기본 30분)
    static var minutes: Int {
        let m = SharedData.defaults.integer(forKey: minutesKey)
        return m > 0 ? m : 30
    }

    /// true: 앱마다 따로 센다 / false: 어느 앱이든 합쳐서 한 번
    static var perApp: Bool {
        SharedData.defaults.object(forKey: perAppKey) as? Bool ?? true
    }

    static func label(_ m: Int) -> String {
        if m < 60 { return "\(m)분" }
        return m % 60 == 0 ? "\(m / 60)시간" : "\(m / 60)시간 \(m % 60)분"
    }

    /// 지금 알려도 되면 true를 돌려주고 시각을 남긴다.
    /// `appKey`는 앱마다 따로 셀 때 쓰는 이름.
    static func take(_ appKey: String) -> Bool {
        let key = "lastNotified." + (perApp ? appKey : "all")
        let now = Date()
        if let last = SharedData.defaults.object(forKey: key) as? Date,
           now.timeIntervalSince(last) < TimeInterval(minutes * 60) {
            return false
        }
        SharedData.defaults.set(now, forKey: key)
        return true
    }
}
