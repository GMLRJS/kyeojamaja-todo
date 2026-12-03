import Foundation
import SwiftUI
import WidgetKit

/// 할 일·연결한 앱·마지막 알림 시각을 App Group 안 JSON 파일 하나에 저장한다. (위젯과 같이 씀)
/// 단축어 동작(App Intent)도 같은 앱 프로세스에서 돌기 때문에 이 객체를 그대로 쓴다.
@MainActor
final class TodoStore: ObservableObject {
    static let shared = TodoStore()

    @Published var todos: [TodoItem] = [] { didSet { save() } }
    @Published var apps: [LinkedApp] = [] { didSet { save() } }
    private(set) var lastNotified: [String: Date] = [:]

    private var loading = false

    private init() {
        migrateOldFile()
        reload()
        // 단축어로 앱 밖에서 추가·수정하면 켜져 있는 앱 화면에도 바로 반영.
        SharedData.onExternalChange = {
            Task { @MainActor in TodoStore.shared.reload() }
        }
    }

    /// 첫 버전은 앱 전용 폴더에 저장했다 → 위젯도 읽게 공용 폴더로 옮긴다.
    private func migrateOldFile() {
        let old = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("kyeonja.json")
        let fm = FileManager.default
        if fm.fileExists(atPath: old.path), !fm.fileExists(atPath: SharedData.dataURL.path) {
            try? fm.copyItem(at: old, to: SharedData.dataURL)
        }
    }

    /// 위젯에서 체크·삭제한 걸 반영할 때도 부른다.
    func reload() {
        loading = true
        defer { loading = false }
        let snap = SharedData.load() ?? SharedData.Snapshot()
        if snap.todos != todos { todos = snap.todos }
        if snap.apps != apps { apps = snap.apps }
        lastNotified = snap.lastNotified
    }

    private func save() {
        guard !loading else { return }
        SharedData.save(SharedData.Snapshot(todos: todos, apps: apps, lastNotified: lastNotified))
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: 할 일

    var pendingTodos: [TodoItem] { todos.filter { !$0.done } }
    var doneTodos: [TodoItem] {
        todos.filter(\.done).sorted { ($0.doneAt ?? .distantPast) > ($1.doneAt ?? .distantPast) }
    }

    func add(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todos.append(TodoItem(title: trimmed))
    }

    func toggle(_ id: UUID) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[i].done.toggle()
        todos[i].doneAt = todos[i].done ? Date() : nil
    }

    func update(_ id: UUID, title: String) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todos[i].title = trimmed
    }

    func delete(_ id: UUID) {
        todos.removeAll { $0.id == id }
    }

    func movePending(from source: IndexSet, to destination: Int) {
        var pending = pendingTodos
        pending.move(fromOffsets: source, toOffset: destination)
        todos = pending + todos.filter(\.done)
    }

    func clearDone() {
        todos.removeAll(where: \.done)
    }

    // MARK: 앱

    func app(_ id: String) -> LinkedApp? {
        apps.first { $0.id == id }
    }

    func addApp(_ app: LinkedApp) {
        guard !apps.contains(where: { $0.id == app.id }) else { return }
        apps.append(app)
    }

    func addCustomApp(name: String, emoji: String) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        let e = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        addApp(LinkedApp(id: UUID().uuidString, name: n, emoji: e.isEmpty ? "📱" : String(e.prefix(2))))
    }

    func removeApp(_ id: String) {
        apps.removeAll { $0.id == id }
    }

    func moveApps(from source: IndexSet, to destination: Int) {
        apps.move(fromOffsets: source, toOffset: destination)
    }
}
