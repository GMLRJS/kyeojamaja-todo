import Foundation

struct TodoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var appID: String?
    var done = false
    var createdAt = Date()
    var doneAt: Date?
}

/// 할 일에 붙이는 "앱 꼬리표". 단축어 자동화에서 이 앱을 고른다.
struct LinkedApp: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var name: String
    var emoji: String

    var label: String { "\(emoji) \(name)" }
}

extension LinkedApp {
    static let presets: [LinkedApp] = [
        .init(id: "instagram", name: "인스타그램", emoji: "📷"),
        .init(id: "youtube", name: "유튜브", emoji: "▶️"),
        .init(id: "kakaotalk", name: "카카오톡", emoji: "💬"),
        .init(id: "naver", name: "네이버", emoji: "🟢"),
        .init(id: "threads", name: "스레드", emoji: "🧵"),
        .init(id: "tiktok", name: "틱톡", emoji: "🎵"),
        .init(id: "x", name: "X", emoji: "✖️"),
        .init(id: "coupang", name: "쿠팡", emoji: "🛒"),
        .init(id: "baemin", name: "배달의민족", emoji: "🛵"),
        .init(id: "safari", name: "사파리", emoji: "🧭"),
        .init(id: "mail", name: "메일", emoji: "✉️"),
        .init(id: "bank", name: "은행 앱", emoji: "🏦"),
    ]

    static let starter = Array(presets.prefix(3))
}
