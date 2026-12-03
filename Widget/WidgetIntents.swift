import AppIntents
import WidgetKit

/// 위젯에서 동그라미를 누르면 끝냄 처리.
struct ToggleTodoIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 체크"
    @Parameter(title: "할 일 ID") var id: String

    init() {}
    init(id: UUID) { self.id = id.uuidString }

    func perform() async throws -> some IntentResult {
        SharedData.modify { snap in
            if let i = snap.todos.firstIndex(where: { $0.id.uuidString == id }) {
                snap.todos[i].done.toggle()
                snap.todos[i].doneAt = snap.todos[i].done ? Date() : nil
            }
        }
        return .result()
    }
}

/// 위젯에서 휴지통을 누르면 삭제.
struct DeleteTodoIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 삭제"
    @Parameter(title: "할 일 ID") var id: String

    init() {}
    init(id: UUID) { self.id = id.uuidString }

    func perform() async throws -> some IntentResult {
        SharedData.modify { snap in
            snap.todos.removeAll { $0.id.uuidString == id }
        }
        return .result()
    }
}
