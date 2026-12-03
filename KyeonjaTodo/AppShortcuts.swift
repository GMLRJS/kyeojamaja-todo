import AppIntents

/// 사용자가 단축어를 직접 안 만들어도 단축어 앱·액션 버튼·제어 센터에 바로 나타나는 동작들.
struct KyeonjaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTodoIntent(),
            phrases: ["\(.applicationName)에 할 일 추가", "\(.applicationName) 추가"],
            shortTitle: "할 일 추가",
            systemImageName: "plus.circle"
        )
        AppShortcut(
            intent: EditTodoPromptIntent(),
            phrases: ["\(.applicationName) 할 일 수정"],
            shortTitle: "할 일 수정",
            systemImageName: "pencil"
        )
        AppShortcut(
            intent: CompleteTodoPromptIntent(),
            phrases: ["\(.applicationName) 할 일 끝내기"],
            shortTitle: "할 일 끝내기",
            systemImageName: "checkmark.circle"
        )
        AppShortcut(
            intent: RemoveTodoPromptIntent(),
            phrases: ["\(.applicationName) 할 일 삭제"],
            shortTitle: "할 일 삭제",
            systemImageName: "trash"
        )
    }
}
