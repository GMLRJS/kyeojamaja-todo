import Foundation
import WidgetKit

/// 앱·위젯·스크린타임 감지가 함께 쓰는 저장소 (App Group).
enum SharedData {
    static let groupID = "group.dev.kyeonja.app7341"

    static var container: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var dataURL: URL { container.appendingPathComponent("kyeonja.json") }

    static var defaults: UserDefaults { UserDefaults(suiteName: groupID) ?? .standard }

    struct Snapshot: Codable {
        var todos: [TodoItem] = []
        var apps: [LinkedApp] = []
        var lastNotified: [String: Date] = [:]
    }

    static func load() -> Snapshot? {
        guard let data = try? Data(contentsOf: dataURL) else { return nil }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }

    static func save(_ snap: Snapshot) {
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: dataURL, options: .atomic)
        }
    }

    /// 위젯에서 체크·삭제할 때 쓰는 짧은 수정.
    static func modify(_ change: (inout Snapshot) -> Void) {
        var snap = load() ?? Snapshot()
        change(&snap)
        save(snap)
    }

    /// 앱이 켜져 있을 때 메모리 속 목록을 다시 읽게 하는 연결고리 (앱이 채워 둔다).
    static var onExternalChange: (() -> Void)?

    /// 앱 밖(단축어·위젯)에서 바꾼 뒤 부른다.
    static func changed() {
        WidgetCenter.shared.reloadAllTimelines()
        onExternalChange?()
    }

    static func pendingTodos() -> [TodoItem] {
        (load()?.todos ?? []).filter { !$0.done }
    }
}
