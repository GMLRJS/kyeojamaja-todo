import FamilyControls
import SwiftUI
import UserNotifications

/// 할 일이 뜰 앱 목록 + 추가 + 앱별 단축어 연결 안내.
struct AppsView: View {
    @EnvironmentObject private var store: TodoStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var notificationsAllowed = true
    @State private var showCustom = false
    @State private var customName = ""
    @State private var customEmoji = ""
    @State private var selection = ScreenTimeWatch.loadSelection()
    @State private var showPicker = false
    @State private var screenTimeError: String?
    @AppStorage(AlertSettings.minutesKey, store: SharedData.defaults) private var alertMinutes = 30
    @AppStorage(AlertSettings.perAppKey, store: SharedData.defaults) private var alertPerApp = true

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
                    if selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty {
                        Text("아직 고른 앱이 없어요.")
                            .font(.callout).foregroundStyle(.secondary)
                    }
                    ForEach(Array(selection.applicationTokens), id: \.self) { token in
                        Label(token)
                    }
                    ForEach(Array(selection.categoryTokens), id: \.self) { token in
                        Label(token)
                    }
                    Button {
                        Task { await pickApps() }
                    } label: {
                        Label("앱 고르기", systemImage: "checklist")
                    }
                    if let screenTimeError {
                        Text(screenTimeError).font(.callout).foregroundStyle(.red)
                    }
                } header: {
                    Text("할 일이 뜰 앱")
                } footer: {
                    Text("고른 앱을 켜고 몇 초 지나면 남은 할 일이 알림으로 떠요. 처음 한 번 스크린타임 허용만 누르면 돼요.")
                }

                Section {
                    Picker("알림 간격", selection: $alertMinutes) {
                        ForEach(AlertSettings.choices, id: \.self) { m in
                            Text(AlertSettings.label(m)).tag(m)
                        }
                    }
                    Picker("간격 세는 법", selection: $alertPerApp) {
                        Text("앱마다 따로").tag(true)
                        Text("모든 앱 합쳐서").tag(false)
                    }
                } header: {
                    Text("알림 간격")
                } footer: {
                    Text(alertPerApp
                         ? "인스타를 켜서 알림이 왔어도 유튜브를 켜면 또 와요. 같은 앱은 \(AlertSettings.label(alertMinutes))에 한 번."
                         : "어느 앱에서든 알림이 한 번 오면 \(AlertSettings.label(alertMinutes)) 동안은 다른 앱을 켜도 안 와요.")
                }

                Section {
                    if store.apps.isEmpty {
                        Text("단축어로 연결한 앱이 없어요.")
                            .font(.callout).foregroundStyle(.secondary)
                    }
                    ForEach(store.apps) { app in
                        NavigationLink {
                            AppGuideView(app: app).environmentObject(store)
                        } label: {
                            Text(app.label)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { store.apps[$0].id }.forEach(store.removeApp)
                    }
                    .onMove(perform: store.moveApps)
                } header: {
                    Text("켜자마자 바로 뜨게 하기 (단축어, 선택)")
                } footer: {
                    Text("위 방식은 몇 초 늦게 떠요. 켜는 순간 바로 뜨길 원하는 앱만 여기 추가하고 단축어를 연결하세요. 앱을 누르면 방법이 나와요.")
                }

                Section("단축어용 앱 추가") {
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
            .navigationTitle("할 일이 뜰 앱")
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
            .familyActivityPicker(
                headerText: "할 일을 띄울 앱을 골라요",
                isPresented: $showPicker,
                selection: $selection
            )
            .onChange(of: selection) { _, newValue in
                ScreenTimeWatch.saveSelection(newValue)
                ScreenTimeWatch.restartAll()
            }
        }
    }

    /// 처음이면 스크린타임 허용을 받고, 앱 고르는 창을 연다.
    private func pickApps() async {
        do {
            if AuthorizationCenter.shared.authorizationStatus != .approved {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            }
            screenTimeError = nil
            showPicker = true
        } catch {
            screenTimeError = "스크린타임 허용이 안 됐어요. 설정 → 스크린타임이 켜져 있는지 확인해 주세요."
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
                Text("\(app.name)을 켤 때 할 일 띄우기")
            } footer: {
                Text("아이폰은 다른 앱이 켜지는 걸 직접 알 수 없어서, 단축어 자동화가 대신 알려줘요. 알림 간격은 앞 화면에서 바꿀 수 있어요.")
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
                            previewMessage = "남은 할 일이 없어서 알림이 안 와요. 할 일을 하나 적고 다시 눌러 보세요."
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
