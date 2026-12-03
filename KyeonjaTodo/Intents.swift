import AppIntents

/// 단축어에서 고를 수 있는 "연결한 앱".
struct LinkedAppEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "연결한 앱"
    static var defaultQuery = LinkedAppQuery()

    var id: String
    var name: String
    var emoji: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(emoji) \(name)")
    }

    init(_ app: LinkedApp) {
        id = app.id
        name = app.name
        emoji = app.emoji
    }
}

struct LinkedAppQuery: EntityQuery {
    @MainActor
    func entities(for identifiers: [String]) async throws -> [LinkedAppEntity] {
        TodoStore.shared.apps
            .filter { identifiers.contains($0.id) }
            .map(LinkedAppEntity.init)
    }

    @MainActor
    func suggestedEntities() async throws -> [LinkedAppEntity] {
        TodoStore.shared.apps.map(LinkedAppEntity.init)
    }
}

/// 단축어 자동화 "○○ 앱이 열릴 때"에 넣는 동작.
struct CheckTodosIntent: AppIntent {
    static var title: LocalizedStringResource = "할 일 확인"
    static var description = IntentDescription(
        "이 앱에 묶어 둔 안 끝난 할 일이 있으면 알림으로 알려줘요. 같은 앱은 30분에 한 번만 알려요."
    )
    static var openAppWhenRun = false

    @Parameter(title: "앱")
    var app: LinkedAppEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$app) 할 일 확인")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let store = TodoStore.shared
        if let linked = store.app(app.id) {
            await Notifier.fire(for: linked, store: store)
        }
        return .result()
    }
}
