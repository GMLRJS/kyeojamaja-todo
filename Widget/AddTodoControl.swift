import AppIntents
import SwiftUI
import WidgetKit

/// 제어 센터·잠금화면 아래 버튼·액션 버튼에 넣는 "할 일 추가" 버튼.
/// 누르면 지금 화면 위에 입력창이 뜬다.
@available(iOS 18.0, *)
struct AddTodoControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "KyeonjaAddTodo") {
            ControlWidgetButton(action: AddTodoIntent()) {
                Label("할 일 추가", systemImage: "plus.circle")
            }
        }
        .displayName("할 일 추가")
        .description("누르면 바로 할 일을 적어요.")
    }
}
