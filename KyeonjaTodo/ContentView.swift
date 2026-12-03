import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: TodoStore
    @State private var draft = ""
    @State private var draftApp: String?
    @State private var showApps = false
    @State private var editing: TodoItem?
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            List {
                if store.pendingTodos.isEmpty {
                    Text("할 일을 아래에 적어 보세요.\n앱을 골라 두면 그 앱을 켤 때 알려줘요.")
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
                        Label("앱 연결", systemImage: "app.badge")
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
        }
    }

    // MARK: 한 줄

    private func row(_ todo: TodoItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: todo.done ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(todo.done ? Color.accentColor : Color.secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text(todo.title)
                    .strikethrough(todo.done)
                    .foregroundStyle(todo.done ? .secondary : .primary)
                if let app = store.app(todo.appID) {
                    Text(app.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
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
            if inputFocused || draftApp != nil {
                AppChips(selection: $draftApp)
            }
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

    private func add() {
        store.add(draft, appID: draftApp)
        draft = ""
        draftApp = nil
        inputFocused = true   // 이어서 적기 편하게 키보드 유지
    }
}

/// 꼬리표로 붙일 앱 고르기 (가로 스크롤).
struct AppChips: View {
    @EnvironmentObject private var store: TodoStore
    @Binding var selection: String?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("앱 없음", selected: selection == nil) { selection = nil }
                ForEach(store.apps) { app in
                    chip(app.label, selected: selection == app.id) {
                        selection = (selection == app.id) ? nil : app.id
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func chip(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }
}

struct EditTodoView: View {
    @EnvironmentObject private var store: TodoStore
    @Environment(\.dismiss) private var dismiss
    let todo: TodoItem
    @State private var title: String
    @State private var appID: String?

    init(todo: TodoItem) {
        self.todo = todo
        _title = State(initialValue: todo.title)
        _appID = State(initialValue: todo.appID)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("할 일", text: $title)
                Section("이 앱을 켤 때 알려주기") {
                    AppChips(selection: $appID)
                }
            }
            .navigationTitle("수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        store.update(todo.id, title: title, appID: appID)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
