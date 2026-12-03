import Foundation
import SwiftUI

/// 할 일·연결한 앱·마지막 알림 시각을 기기 안 JSON 파일 하나에 저장한다.
/// 단축어 동작(App Intent)도 같은 앱 프로세스에서 돌기 때문에 이 객체를 그대로 쓴다.
@MainActor
final class TodoStore: ObservableObject {
    static let shared = TodoStore()

    @Published var todos: [TodoItem] = [] { didSet { save() } }
    @Published var apps: [LinkedApp] = [] { didSet { save() } }
    private(set) var lastNotified: [String: Date] = [:]

    private struct Snapshot: Codable {
        var todos: [TodoItem]
        var apps: [LinkedApp]
        var lastNotified: [String: Date]
    }

    private let fileURL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("kyeonja.json")
    private var loading = false

    private init() { load() }

    private func load() {
        loading = true
        defer { loading = false }
        if let data = try? Data(contentsOf: fileURL),
           let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            todos = snap.todos
            apps = snap.apps
            lastNotified = snap.lastNotified
        } else {
            apps = LinkedApp.starter
        }
    }

    private func save() {
        guard !loading else { return }
        let snap = Snapshot(todos: todos, apps: apps, lastNotified: lastNotified)
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    // MARK: 할 일

    var pendingTodos: [TodoItem] { todos.filter { !$0.done } }
    var doneTodos: [TodoItem] {
        todos.filter(\.done).sorted { ($0.doneAt ?? .distantPast) > ($1.doneAt ?? .distantPast) }
    }

    func pending(for appID: String) -> [TodoItem] {
        pendingTodos.filter { $0.appID == appID }
    }

    func add(_ title: String, appID: String?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todos.append(TodoItem(title: trimmed, appID: appID))
    }

    func toggle(_ id: UUID) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[i].done.toggle()
        todos[i].doneAt = todos[i].done ? Date() : nil
    }

    func update(_ id: UUID, title: String, appID: String?) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todos[i].title = trimmed
        todos[i].appID = appID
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

    func app(_ id: String?) -> LinkedApp? {
        guard let id else { return nil }
        return apps.first { $0.id == id }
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
        for i in todos.indices where todos[i].appID == id {
            todos[i].appID = nil
        }
    }

    func moveApps(from source: IndexSet, to destination: Int) {
        apps.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: 알림 기록

    func markNotified(_ appID: String) {
        lastNotified[appID] = Date()
        save()
    }
}
