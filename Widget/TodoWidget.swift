import SwiftUI
import WidgetKit

struct TodoEntry: TimelineEntry {
    let date: Date
    let todos: [TodoItem]
}

struct TodoProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodoEntry {
        TodoEntry(date: .now, todos: [TodoItem(title: "엄마한테 사진 보내기"), TodoItem(title: "릴스 올리기")])
    }

    func getSnapshot(in context: Context, completion: @escaping (TodoEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : TodoEntry(date: .now, todos: SharedData.pendingTodos()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodoEntry>) -> Void) {
        completion(Timeline(entries: [TodoEntry(date: .now, todos: SharedData.pendingTodos())], policy: .never))
    }
}

struct TodoWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodoEntry

    private var limit: Int {
        switch family {
        case .systemSmall: 3
        case .systemLarge: 9
        default: 4
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            HStack {
                Text("할 일 \(entry.todos.count)")
                    .font(.headline)
                Spacer()
                Link(destination: URL(string: "kyeonja://add")!) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
            }

            if entry.todos.isEmpty {
                Spacer()
                Text("다 했어요")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ForEach(entry.todos.prefix(limit)) { todo in
                    row(todo)
                }
                if entry.todos.count > limit {
                    Text("외 \(entry.todos.count - limit)개")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func row(_ todo: TodoItem) -> some View {
        HStack(spacing: 8) {
            Button(intent: ToggleTodoIntent(id: todo.id)) {
                Image(systemName: "circle")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            // 글자를 누르면 앱에서 수정 화면이 열린다.
            Link(destination: URL(string: "kyeonja://edit/\(todo.id.uuidString)")!) {
                Text(todo.title)
                    .font(.subheadline)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if family != .systemSmall {
                Button(intent: DeleteTodoIntent(id: todo.id)) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TodoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "KyeonjaTodo", provider: TodoProvider()) { entry in
            TodoWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("할 일")
        .description("바로 체크·삭제하고, 글자를 누르면 수정할 수 있어요.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct KyeonjaWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodoWidget()
        if #available(iOS 18.0, *) {
            AddTodoControl()
        }
    }
}
