import SwiftUI
import WidgetKit

let yireWidgetKind = "YireWidget"

// MARK: - 팔레트 (웜 크림 + 블러시 핑크)

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: 1.0
        )
    }

    static let yireInk = Color(hex: 0x3D3034)
    static let yireSub = Color(hex: 0x9B858B)
    static let yireBlush = Color(hex: 0xE88FA2)
    static let yireRose = Color(hex: 0xD96A82)
    static let yirePeach = Color(hex: 0xF6B5A8)
    static let yireCard = Color(hex: 0xFFFAF8)
    static let yireTrack = Color(hex: 0xF1DDDB)
}

func yireCategoryColor(_ category: String?) -> Color {
    let palette: [Color] = [
        Color(hex: 0xE88FA2),
        Color(hex: 0xF2AE86),
        Color(hex: 0xB6A4DD),
        Color(hex: 0x8CC7A9),
        Color(hex: 0x8FB7DF),
        Color(hex: 0xE7A6C4)
    ]
    let text = category ?? ""
    var hash: UInt32 = 0
    for scalar in text.unicodeScalars {
        hash = (hash &* 31 &+ scalar.value) % 1_000_000_007
    }
    return palette[Int(hash) % palette.count]
}

// MARK: - 공통 카드

struct BentoCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(9)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.yireCard.opacity(0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.white.opacity(0.9), lineWidth: 1)
                    )
                    .shadow(color: Color.yireRose.opacity(0.10), radius: 5, x: 0, y: 2)
            )
    }
}

// MARK: - 미니 달력

struct MiniCalendarView: View {
    let year: Int
    let month: Int
    let todayDay: Int
    let firstWeekday: Int
    let daysInMonth: Int
    let eventDays: Set<Int>

    private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]

    private var cells: [Int?] {
        var list: [Int?] = Array(repeating: nil, count: max(0, min(6, firstWeekday)))
        let total = max(1, daysInMonth)
        for dayNumber in 1...total { list.append(dayNumber) }
        while list.count % 7 != 0 { list.append(nil) }
        return list
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(month)월")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(.yireInk)
                Text("\(String(year))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.yireSub)
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 0, alignment: .center), count: 7),
                spacing: 1
            ) {
                ForEach(0..<7, id: \.self) { index in
                    Text(weekdays[index])
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(index == 0 ? Color.yireRose : (index == 6 ? Color(hex: 0x6E8FBF) : Color.yireSub))
                        .frame(maxWidth: .infinity)
                }

                ForEach(Array(cells.enumerated()), id: \.offset) { item in
                    if let dayNumber = item.element {
                        let isToday = dayNumber == todayDay
                        let hasEvent = eventDays.contains(dayNumber)
                        ZStack {
                            if isToday {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.yireBlush, Color.yireRose],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            }
                            Text("\(dayNumber)")
                                .font(.system(size: 10.5, weight: isToday ? .heavy : .medium))
                                .foregroundColor(isToday ? Color.white : Color.yireInk)
                            if hasEvent {
                                Circle()
                                    .fill(isToday ? Color.white.opacity(0.9) : Color.yireBlush)
                                    .frame(width: 3, height: 3)
                                    .offset(y: 9)
                            }
                        }
                        .frame(height: 19)
                    } else {
                        Color.clear
                            .frame(height: 19)
                    }
                }
            }

            Spacer(minLength: 0)
        }
    }
}

// MARK: - 일정 · 할 일

struct ScheduleRow: View {
    let task: WidgetTask

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(yireCategoryColor(task.category))
                .frame(width: 3.5, height: 25)
            VStack(alignment: .leading, spacing: 0) {
                Text(task.time ?? "")
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.yireInk)
                Text(task.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(task.completed ? Color.yireSub : Color.yireInk)
                    .strikethrough(task.completed, color: Color.yireSub)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .opacity(task.completed ? 0.65 : 1.0)
    }
}

struct TodoRow: View {
    let task: WidgetTask

    var body: some View {
        Button(intent: ToggleTodoIntent(taskId: task.id, targetDate: task.date, nextCompleted: !task.completed)) {
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(task.completed ? Color.yireBlush : Color.clear)
                        .frame(width: 15, height: 15)
                        .overlay(
                            Circle()
                                .stroke(task.completed ? Color.clear : Color.yireSub.opacity(0.55), lineWidth: 1.4)
                        )
                    if task.completed {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundColor(.white)
                    }
                }
                Text(task.title)
                    .font(.system(size: 11, weight: task.completed ? .medium : .semibold))
                    .foregroundColor(task.completed ? Color.yireSub : Color.yireInk)
                    .strikethrough(task.completed, color: Color.yireSub)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct TodayCard: View {
    let schedules: [WidgetTask]
    let todos: [WidgetTask]
    let isOffline: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            cardHeader(title: "오늘 일정", systemImage: "calendar")

            if schedules.isEmpty {
                Text(isOffline ? "연결되면 표시돼요" : "오늘 일정이 없어요")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.yireSub)
                    .padding(.vertical, 2)
            } else {
                ForEach(Array(schedules.prefix(2))) { task in
                    ScheduleRow(task: task)
                }
            }

            Rectangle()
                .fill(Color.yireTrack)
                .frame(height: 1)
                .padding(.vertical, 3)

            cardHeader(title: "할 일", systemImage: "checkmark.circle")

            if todos.isEmpty {
                Text(isOffline ? "연결되면 표시돼요" : "오늘 할 일이 없어요")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.yireSub)
                    .padding(.vertical, 2)
            } else {
                ForEach(Array(todos.prefix(4))) { task in
                    TodoRow(task: task)
                }
            }

            Spacer(minLength: 0)
        }
    }

    private func cardHeader(title: String, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(.yireRose)
            Text(title)
                .font(.system(size: 11.5, weight: .heavy))
                .foregroundColor(.yireInk)
        }
    }
}

// MARK: - 지출 현황

struct SpendingCard: View {
    let percent: Int
    let todaySpent: Int
    let monthSpent: Int
    let isOffline: Bool

    private var clampedPercent: Int {
        max(0, min(100, percent))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("지출 현황")
                .font(.system(size: 11.5, weight: .heavy))
                .foregroundColor(.yireInk)

            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .stroke(Color.yireTrack, lineWidth: 5.5)
                    Circle()
                        .trim(from: 0, to: CGFloat(clampedPercent) / 100.0)
                        .stroke(
                            LinearGradient(
                                colors: [Color.yirePeach, Color.yireRose],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text("\(clampedPercent)%")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.yireInk)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 1) {
                    Text("오늘")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(.yireSub)
                    Text(isOffline ? "-" : wonString(todaySpent))
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.yireInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("이번달")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(.yireSub)
                        .padding(.top, 1)
                    Text(isOffline ? "-" : wonString(monthSpent))
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.yireInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Spacer(minLength: 0)
            }

            Spacer(minLength: 0)
        }
    }
}

// MARK: - 하루 예산

struct DailyBudgetCard: View {
    let remaining: Int
    let dailyBudget: Int
    let isOffline: Bool

    private var remainingRatio: CGFloat {
        guard dailyBudget > 0 else { return 0 }
        return CGFloat(max(0, min(dailyBudget, remaining))) / CGFloat(dailyBudget)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("하루 예산")
                .font(.system(size: 11.5, weight: .heavy))
                .foregroundColor(.yireInk)

            Spacer(minLength: 2)

            Text(isOffline ? "—" : wonString(remaining))
                .font(.system(size: 19, weight: .heavy))
                .foregroundColor(.yireInk)
                .lineLimit(1)
                .minimumScaleFactor(0.55)

            Text(isOffline ? "연결 대기" : (remaining == 0 && dailyBudget > 0 ? "오늘 예산 다 씀" : "남은 예산"))
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(.yireSub)
                .lineLimit(1)

            Spacer(minLength: 2)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.yireTrack)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.yirePeach, Color.yireBlush],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * remainingRatio)
                }
            }
            .frame(height: 6)
        }
    }
}

// MARK: - 메인 위젯 화면

struct YireWidgetEntryView: View {
    let entry: YireEntry

    private var seoulCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current
        return calendar
    }

    var body: some View {
        let payload = entry.payload
        let calendar = seoulCalendar
        let now = entry.date
        let comps = calendar.dateComponents([.year, .month, .day], from: now)
        let year = payload?.year ?? comps.year ?? 2026
        let month = payload?.month ?? comps.month ?? 12
        let today = payload?.day ?? comps.day ?? 1
        let daysInMonth = payload?.daysInMonth ?? calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        let firstDate = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? now
        let firstWeekday = payload?.firstWeekday ?? max(0, calendar.component(.weekday, from: firstDate) - 1)
        let isOffline = payload == nil

        VStack(spacing: 7) {
            HStack(alignment: .top, spacing: 7) {
                BentoCard {
                    MiniCalendarView(
                        year: year,
                        month: month,
                        todayDay: today,
                        firstWeekday: firstWeekday,
                        daysInMonth: daysInMonth,
                        eventDays: Set(payload?.eventDays ?? [])
                    )
                }
                BentoCard {
                    TodayCard(
                        schedules: payload?.schedules ?? [],
                        todos: payload?.todos ?? [],
                        isOffline: isOffline
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(alignment: .top, spacing: 7) {
                BentoCard {
                    SpendingCard(
                        percent: payload?.monthSpentPercent ?? 0,
                        todaySpent: payload?.todaySpent ?? 0,
                        monthSpent: payload?.monthSpent ?? 0,
                        isOffline: isOffline
                    )
                }
                BentoCard {
                    DailyBudgetCard(
                        remaining: payload?.dailyBudgetRemaining ?? 0,
                        dailyBudget: payload?.dailyBudget ?? 0,
                        isOffline: isOffline
                    )
                }
            }
            .frame(height: 104)
        }
        .padding(.horizontal, 11)
        .padding(.top, 9)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 타임라인

struct YireEntry: TimelineEntry {
    let date: Date
    let payload: WidgetPayload?
}

struct YireProvider: TimelineProvider {
    func placeholder(in context: Context) -> YireEntry {
        YireEntry(date: Date(), payload: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (YireEntry) -> Void) {
        if context.isPreview {
            completion(YireEntry(date: Date(), payload: .sample))
            return
        }
        let cached = WidgetService.loadCache()
        completion(YireEntry(date: Date(), payload: cached ?? .sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<YireEntry>) -> Void) {
        Task {
            var payload: WidgetPayload? = WidgetService.loadCache()
            if let fresh = try? await WidgetService.fetch() {
                WidgetService.saveCache(fresh)
                payload = fresh
            }
            let entry = YireEntry(date: Date(), payload: payload)
            let nextRefresh = Date().addingTimeInterval(15 * 60)
            completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }
}

struct YireWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: yireWidgetKind, provider: YireProvider()) { entry in
            YireWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    ZStack {
                        LinearGradient(
                            colors: [Color(hex: 0xFFF6F0), Color(hex: 0xFBE6E4), Color(hex: 0xF8D9DF)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Circle()
                            .fill(Color.white.opacity(0.35))
                            .frame(width: 220, height: 220)
                            .offset(x: 120, y: 130)
                            .blur(radius: 28)
                        Circle()
                            .fill(Color(hex: 0xF7C6CF).opacity(0.30))
                            .frame(width: 180, height: 180)
                            .offset(x: -130, y: -140)
                            .blur(radius: 30)
                    }
                }
        }
        .configurationDisplayName("이땃쥐")
        .description("달력 · 오늘 일정 · 할 일 체크 · 지출과 하루 예산")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

@main
struct YireWidgetBundle: WidgetBundle {
    var body: some Widget {
        YireWidget()
    }
}
