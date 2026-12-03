import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: TodoStore
    @State private var draft = ""
    @State private var showApps = false
    @State private var editing: TodoItem?
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            List {
                if store.pendingTodos.isEmpty {
                    Text("할 일을 아래에 쭉 적어 보세요.\n오른쪽 위에서 고른 앱을 켜면 남은 할 일이 떠요.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                } else {
                    Section {
                        ForEach(store.pendingTodos) { todo in
                            row(todo)
                        }
                        .onMove(perform: store.movePending)
                        .onDelete { offsets in
                            let ids = offsets.map { store.pendingTodos[$0].id }
                            ids.forEach(store.delete)
                        }
                    }
                }

                if !store.doneTodos.isEmpty {
                    Section {
                        ForEach(store.doneTodos) { todo in
                            row(todo)
                        }
                    } header: {
                        HStack {
                            Text("끝낸 일")
                            Spacer()
                            Button("비우기") { withAnimation { store.clearDone() } }
                                .font(.caption)
                        }
                    }
                }
            }
            .animation(.default, value: store.todos)
            .navigationTitle("오늘 할 일")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showApps = true } label: {
                        Label("할 일이 뜰 앱", systemImage: "app.badge")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { inputBar }
            .sheet(isPresented: $showApps) {
                AppsView().environmentObject(store)
            }
            .sheet(item: $editing) { todo in
                EditTodoView(todo: todo).environmentObject(store)
            }
            .onOpenURL(perform: openFromWidget)
        }
    }

    // MARK: 한 줄

    private func row(_ todo: TodoItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: todo.done ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(todo.done ? Color.accentColor : Color.secondary)
            Text(todo.title)
                .strikethrough(todo.done)
                .foregroundStyle(todo.done ? .secondary : .primary)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { store.toggle(todo.id) }
        .contextMenu {
            Button { editing = todo } label: { Label("수정", systemImage: "pencil") }
            Button(role: .destructive) { store.delete(todo.id) } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }

    // MARK: 입력창

    private var inputBar: some View {
        VStack(spacing: 8) {
            HStack {
                TextField("할 일 적기", text: $draft)
                    .focused($inputFocused)
                    .submitLabel(.done)
                    .onSubmit(add)
                if !draft.isEmpty {
                    Button(action: add) {
                        Image(systemName: "arrow.up.circle.fill").font(.title2)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.thinMaterial, in: Capsule())
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .padding(.top, 4)
        .background(.bar)
    }

    /// 위젯의 + → kyeonja://add, 할 일 글자 → kyeonja://edit/<id>
    private func openFromWidget(_ url: URL) {
        guard url.scheme == "kyeonja" else { return }
        store.reload()
        switch url.host {
        case "add":
            showApps = false
            editing = nil
            inputFocused = true
        case "edit":
            let id = url.lastPathComponent
            showApps = false
            editing = store.todos.first { $0.id.uuidString == id }
        default:
            break
        }
    }

    private func add() {
        store.add(draft)
        draft = ""
        inputFocused = true   // 이어서 적기 편하게 키보드 유지
    }
}

struct EditTodoView: View {
    @EnvironmentObject private var store: TodoStore
    @Environment(\.dismiss) private var dismiss
    let todo: TodoItem
    @State private var title: String

    init(todo: TodoItem) {
        self.todo = todo
        _title = State(initialValue: todo.title)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("할 일", text: $title)
            }
            .navigationTitle("수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        store.update(todo.id, title: title)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
