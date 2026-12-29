import AppIntents
import Foundation
import WidgetKit

/// 위젯에서 체크박스를 누르면 앱을 열지 않고 바로 시트에 저장하는 iOS 17 AppIntent.
struct ToggleTodoIntent: AppIntent {
    static var title: LocalizedStringResource = "이땃쥐 할 일 체크"
    static var description = IntentDescription("위젯에서 할 일이나 일정을 완료 처리해요.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "항목 ID")
    var taskId: String

    @Parameter(title: "날짜")
    var targetDate: String

    @Parameter(title: "완료 여부")
    var nextCompleted: Bool

    init() {}

    init(taskId: String, targetDate: String, nextCompleted: Bool) {
        self.taskId = taskId
        self.targetDate = targetDate
        self.nextCompleted = nextCompleted
    }

    func perform() async throws -> some IntentResult {
        // 먼저 위젯 캐시에 낙관적 반영 → 화면이 바로 체크된 모습으로 바뀌어요.
        _ = WidgetService.applyOptimisticToggle(id: taskId, date: targetDate, completed: nextCompleted)
        WidgetCenter.shared.reloadTimelines(ofKind: yireWidgetKind)

        let ok = await WidgetService.toggle(id: taskId, date: targetDate, completed: nextCompleted)
        if ok {
            if let fresh = try? await WidgetService.fetch() {
                WidgetService.saveCache(fresh)
            }
        } else {
            // 저장 실패 시 원래 상태로 되돌려요.
            _ = WidgetService.applyOptimisticToggle(id: taskId, date: targetDate, completed: !nextCompleted)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: yireWidgetKind)
        return .result()
    }
}
