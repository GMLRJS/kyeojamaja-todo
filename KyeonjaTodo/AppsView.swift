import SwiftUI
import UserNotifications

/// 연결한 앱 목록 + 추가 + 앱별 단축어 연결 안내.
struct AppsView: View {
    @EnvironmentObject private var store: TodoStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var notificationsAllowed = true
    @State private var showCustom = false
    @State private var customName = ""
    @State private var customEmoji = ""

    private var addable: [LinkedApp] {
        LinkedApp.presets.filter { p in !store.apps.contains { $0.id == p.id } }
    }

    var body: some View {
        NavigationStack {
            List {
                if !notificationsAllowed {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("알림이 꺼져 있어요").font(.headline)
                            Text("알림을 켜야 앱을 켤 때 할 일을 알려줄 수 있어요.")
                                .font(.callout).foregroundStyle(.secondary)
                            Button("설정에서 켜기") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                    openURL(url)
                                }
                            }
                        }
                    }
                }

                Section {
                    ForEach(store.apps) { app in
                        NavigationLink {
                            AppGuideView(app: app).environmentObject(store)
                        } label: {
                            HStack {
                                Text(app.label)
                                Spacer()
                                let n = store.pending(for: app.id).count
                                if n > 0 {
                                    Text("\(n)개 남음").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { store.apps[$0].id }.forEach(store.removeApp)
                    }
                    .onMove(perform: store.moveApps)
                } header: {
                    Text("연결한 앱")
                } footer: {
                    Text("앱을 눌러 단축어 연결 방법을 보세요. 앱마다 한 번만 하면 돼요.")
                }

                Section("앱 추가") {
                    ForEach(addable) { app in
                        Button {
                            store.addApp(app)
                        } label: {
                            Label(app.label, systemImage: "plus.circle")
                        }
                    }
                    Button {
                        showCustom = true
                    } label: {
                        Label("직접 추가", systemImage: "square.and.pencil")
                    }
                }
            }
            .navigationTitle("앱 연결")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) { Button("닫기") { dismiss() } }
            }
            .alert("앱 직접 추가", isPresented: $showCustom) {
                TextField("앱 이름 (예: 토스)", text: $customName)
                TextField("이모지 (예: 💸)", text: $customEmoji)
                Button("추가") {
                    store.addCustomApp(name: customName, emoji: customEmoji)
                    customName = ""; customEmoji = ""
                }
                Button("취소", role: .cancel) { customName = ""; customEmoji = "" }
            }
            .task { notificationsAllowed = await Notifier.isAllowed() }
        }
    }
}

struct AppGuideView: View {
    @EnvironmentObject private var store: TodoStore
    @Environment(\.openURL) private var openURL
    let app: LinkedApp
    @State private var previewMessage: String?

    private var steps: [String] {
        [
            "아래 [단축어 앱 열기]를 눌러요.",
            "아래쪽 **자동화** 탭 → 오른쪽 위 **+** 를 눌러요.",
            "**앱**을 고르고, **선택**에서 \(app.name)을 체크해요. **열림**만 켜 둬요.",
            "**즉시 실행**을 고르고, **실행 시 알림**은 꺼요. → **다음**",
            "**새로운 빈 자동화** → **동작 추가** → 검색창에 **켜자마자** → **할 일 확인**",
            "동작 안의 파란 **앱** 글자를 눌러 **\(app.label)** 를 골라요. → **완료**",
        ]
    }

    var body: some View {
        List {
            Section {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(i + 1)")
                            .font(.subheadline.bold())
                            .frame(width: 22, height: 22)
                            .background(Color.accentColor.opacity(0.15), in: Circle())
                        Text(.init(step))
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("\(app.name)을 켤 때 알려주게 하기")
            } footer: {
                Text("아이폰은 다른 앱이 켜지는 걸 직접 알 수 없어서, 단축어 자동화가 대신 알려줘요. 같은 앱은 30분에 한 번만 알림이 와요.")
            }

            Section {
                Button {
                    if let url = URL(string: "shortcuts://") { openURL(url) }
                } label: {
                    Label("단축어 앱 열기", systemImage: "arrow.up.forward.app")
                }

                Button {
                    Task {
                        switch await Notifier.fire(for: app, store: store, force: true) {
                        case .sent: previewMessage = nil
                        case .nothingPending:
                            previewMessage = "\(app.name)에 묶인 안 끝난 할 일이 없어서 알림이 안 와요. 할 일을 하나 적고 다시 눌러 보세요."
                        case .coolingDown: previewMessage = nil
                        }
                    }
                } label: {
                    Label("알림 미리 보기", systemImage: "bell.badge")
                }
                if let previewMessage {
                    Text(previewMessage).font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(app.label)
        .navigationBarTitleDisplayMode(.inline)
    }
}
