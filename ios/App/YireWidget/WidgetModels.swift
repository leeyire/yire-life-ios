import Foundation

// MARK: - GET /api/widget 모델

struct WidgetPayload: Codable {
    var ok: Bool?
    var today: String?
    var year: Int?
    var month: Int?
    var day: Int?
    var daysInMonth: Int?
    var firstWeekday: Int?
    var eventDays: [Int]?
    var schedules: [WidgetTask]?
    var todos: [WidgetTask]?
    var todaySpent: Int?
    var monthSpent: Int?
    var monthBudget: Int?
    var monthSpentPercent: Int?
    var dailyBudget: Int?
    var dailyBudgetRemaining: Int?
    var daysLeft: Int?
    var payday: String?
    var updatedAt: Double?

    static var sample: WidgetPayload {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current
        let now = Date()
        let comps = cal.dateComponents([.year, .month, .day], from: now)
        let y = comps.year ?? 2026
        let m = comps.month ?? 12
        let d = comps.day ?? 1
        let count = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        let firstDate = cal.date(from: DateComponents(year: y, month: m, day: 1)) ?? now
        let firstWeekday = max(0, cal.component(.weekday, from: firstDate) - 1)
        let iso = String(format: "%04d-%02d-%02d", y, m, d)
        let laterDay = min(count, d + 5)
        return WidgetPayload(
            ok: true,
            today: iso,
            year: y,
            month: m,
            day: d,
            daysInMonth: count,
            firstWeekday: firstWeekday,
            eventDays: [d, laterDay],
            schedules: [
                WidgetTask(id: "sample-1", title: "치과 예약", time: "10:00", category: "업무", completed: false, isRepeat: false, date: iso),
                WidgetTask(id: "sample-2", title: "친구 저녁", time: "19:30", category: "개인 할 일", completed: false, isRepeat: false, date: iso)
            ],
            todos: [
                WidgetTask(id: "sample-3", title: "연말 숙소 체크", time: nil, category: "개인 할 일", completed: false, isRepeat: false, date: iso),
                WidgetTask(id: "sample-4", title: "사방넷 배포", time: nil, category: "업무", completed: true, isRepeat: false, date: iso)
            ],
            todaySpent: 14500,
            monthSpent: 428000,
            monthBudget: 710000,
            monthSpentPercent: 60,
            dailyBudget: 28000,
            dailyBudgetRemaining: 25000,
            daysLeft: 10,
            payday: nil,
            updatedAt: nil
        )
    }
}

struct WidgetTask: Codable, Identifiable {
    var id: String
    var title: String
    var time: String?
    var category: String?
    var completed: Bool
    var isRepeat: Bool?
    var date: String
}

// MARK: - API 클라이언트

enum WidgetService {
    static let baseURL = "https://01-yire-life-calendar.leeyire96.workers.dev"
    static let widgetPath = "/api/widget"
    static let togglePath = "/api/widget/toggle"
    static let cacheKey = "yire.widget.payload.v1"

    static func fetch() async throws -> WidgetPayload {
        guard let url = URL(string: baseURL + widgetPath) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let payload = try JSONDecoder().decode(WidgetPayload.self, from: data)
        if payload.ok == false { throw URLError(.cannotParseResponse) }
        return payload
    }

    static func toggle(id: String, date: String, completed: Bool) async -> Bool {
        guard let url = URL(string: baseURL + togglePath) else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["id": id, "date": date, "completed": completed]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return false }
        request.httpBody = data
        do {
            let (respData, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return false }
            if let obj = try? JSONSerialization.jsonObject(with: respData) as? [String: Any],
               let ok = obj["ok"] as? Bool {
                return ok
            }
            return true
        } catch {
            return false
        }
    }

    // MARK: - 캐시 (위젯 확장 컨테이너의 UserDefaults)

    static func loadCache() -> WidgetPayload? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey) else { return nil }
        return try? JSONDecoder().decode(WidgetPayload.self, from: data)
    }

    static func saveCache(_ payload: WidgetPayload) {
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: cacheKey)
        }
    }

    @discardableResult
    static func applyOptimisticToggle(id: String, date: String, completed: Bool) -> WidgetPayload? {
        guard var payload = loadCache() else { return nil }
        payload.schedules = payload.schedules?.map { task -> WidgetTask in
            guard task.id == id else { return task }
            var updated = task
            updated.completed = completed
            return updated
        }
        payload.todos = payload.todos?.map { task -> WidgetTask in
            guard task.id == id else { return task }
            var updated = task
            updated.completed = completed
            return updated
        }
        saveCache(payload)
        return payload
    }
}

// MARK: - 금액 표기

private let yireWonFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.groupingSeparator = ","
    formatter.groupingSize = 3
    formatter.usesGroupingSeparator = true
    formatter.maximumFractionDigits = 0
    return formatter
}()

func wonString(_ value: Int) -> String {
    let safe = max(0, value)
    let formatted = yireWonFormatter.string(from: NSNumber(value: safe)) ?? "\(safe)"
    return formatted + "원"
}
