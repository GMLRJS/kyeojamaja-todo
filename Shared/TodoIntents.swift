import AppIntents
import Foundation

/// 단축어·제어 센터·액션 버튼에서 앱을 열지 않고 지금 화면 위에서 바로 쓰는 동작들.
/// 아이폰이 그 자리에서 입력창(키보드)이나 고르기 목록을 띄워 준다.

struct TodoEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "할 일"
    static var defaultQuery = TodoEntityQuery()

    var id: UUID
    var title: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(title)") }

    init(_ todo: TodoItem) {
        id = todo.id
        title = todo.title
    }
}

struct TodoEntityQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [TodoEntity] {
        SharedData.pendingTodos().filter { identifiers.contains($0.id) }.map(TodoEntity.init)
    }

    func suggestedEntities() async throws -> [TodoEntity] {
        SharedData.pendingTodos().map(TodoEntity.init)
    }
}

struct AddTodoIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 추가"
    static var description = IntentDescription("지금 화면에서 바로 할 일을 적어 넣어요.")
    static var openAppWhenRun = false

    @Parameter(title: "할 일", requestValueDialog: "뭐 해야 돼?")
    var text: String

    func perform() async throws -> some IntentResult {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty {
            SharedData.modify { $0.todos.append(TodoItem(title: t)) }
            SharedData.changed()
        }
        return .result()
    }
}

struct EditTodoPromptIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 수정"
    static var description = IntentDescription("할 일을 골라 그 자리에서 고쳐요.")
    static var openAppWhenRun = false

    @Parameter(title: "할 일", requestValueDialog: "어떤 거 고칠까?")
    var todo: TodoEntity

    @Parameter(title: "새 내용", requestValueDialog: "뭐로 바꿀까?")
    var text: String

    func perform() async throws -> some IntentResult {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty {
            SharedData.modify { snap in
                if let i = snap.todos.firstIndex(where: { $0.id == todo.id }) { snap.todos[i].title = t }
            }
            SharedData.changed()
        }
        return .result()
    }
}

struct CompleteTodoPromptIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 끝내기"
    static var description = IntentDescription("할 일을 골라 끝냄 표시해요.")
    static var openAppWhenRun = false

    @Parameter(title: "할 일", requestValueDialog: "뭐 끝냈어?")
    var todo: TodoEntity

    func perform() async throws -> some IntentResult {
        SharedData.modify { snap in
            if let i = snap.todos.firstIndex(where: { $0.id == todo.id }) {
                snap.todos[i].done = true
                snap.todos[i].doneAt = Date()
            }
        }
        SharedData.changed()
        return .result()
    }
}

struct RemoveTodoPromptIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 삭제"
    static var description = IntentDescription("할 일을 골라 지워요.")
    static var openAppWhenRun = false

    @Parameter(title: "할 일", requestValueDialog: "뭐 지울까?")
    var todo: TodoEntity

    func perform() async throws -> some IntentResult {
        SharedData.modify { snap in snap.todos.removeAll { $0.id == todo.id } }
        SharedData.changed()
        return .result()
    }
}
