import SwiftUI
import WidgetKit

struct NothingMartEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct NothingMartProvider: TimelineProvider {
    func placeholder(in context: Context) -> NothingMartEntry {
        NothingMartEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (NothingMartEntry) -> Void) {
        completion(NothingMartEntry(date: Date(), snapshot: context.isPreview ? .placeholder : .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NothingMartEntry>) -> Void) {
        let now = Date()
        let entry = NothingMartEntry(date: now, snapshot: .load())
        let nextMidnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 5),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
    }
}

struct NothingMartWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NothingMartEntry

    private let paper = Color(red: 1.0, green: 253/255, blue: 245/255)
    private let ink = Color(red: 34/255, green: 30/255, blue: 24/255)
    private let secondary = Color(red: 126/255, green: 115/255, blue: 98/255)
    private let rule = Color(red: 207/255, green: 196/255, blue: 175/255)

    private var zh: Bool { entry.snapshot.isChinese }

    var body: some View {
        Group {
            if family == .systemMedium {
                mediumView
            } else {
                smallView
            }
        }
        .containerBackground(paper, for: .widget)
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.snapshot.storeName)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(ink)
                .lineLimit(1)

            Rectangle()
                .fill(rule)
                .frame(height: 1)
                .padding(.top, 6)

            Spacer()

            Text(zh ? "\(entry.snapshot.loggedCount) 件没做" : "\(entry.snapshot.loggedCount) SKIPPED")
                .font(.system(size: 18, weight: .heavy, design: .monospaced))
                .foregroundStyle(ink)
                .minimumScaleFactor(0.8)
                .lineLimit(1)

            Spacer()

            Rectangle()
                .fill(rule)
                .frame(height: 1)
                .padding(.bottom, 6)

            HStack {
                Text(zh ? "实付" : "TOTAL")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(secondary)
                Spacer()
                Text(zh ? "0 元" : "$0.00")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ink)
            }
        }
        .padding(2)
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(entry.snapshot.dateLabel) · \(entry.snapshot.storeName)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundStyle(ink)
                    .lineLimit(1)
                Spacer()
                Text(zh ? "0 元" : "$0.00")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(secondary)
            }

            Rectangle()
                .fill(rule)
                .frame(height: 1)

            if entry.snapshot.items.isEmpty {
                Spacer(minLength: 0)
                HStack {
                    Text(zh ? "（ 今日尚未入账 ）" : "( Register open — 0 logged )")
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                        .foregroundStyle(secondary)
                    Spacer()
                    printBadge
                }
                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(entry.snapshot.items.prefix(2).enumerated()), id: \.element.id) { idx, item in
                        HStack(spacing: 6) {
                            Text("\(item.name) — [\(item.stamp)]")
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundStyle(ink)
                                .lineLimit(1)
                            Spacer(minLength: 6)
                            if idx == min(entry.snapshot.items.count, 2) - 1 {
                                printBadge
                            }
                        }
                    }
                }
            }
        }
        .padding(2)
    }

    private var printBadge: some View {
        Text(zh ? "打票" : "PRINT")
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .tracking(0.6)
            .foregroundStyle(paper)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(ink, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

@main
struct NothingMartWidgetBundle: WidgetBundle {
    var body: some Widget {
        NothingMartWidget()
    }
}

struct NothingMartWidget: Widget {
    let kind: String = "NothingMartWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NothingMartProvider()) { entry in
            NothingMartWidgetView(entry: entry)
        }
        .configurationDisplayName("Nothing Mart / 无事便利店")
        .description("Today's skipped items as a tiny thermal receipt stub.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
