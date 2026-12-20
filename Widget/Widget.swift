import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
  let date: Date
  let log: ProgressLog?
}
struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: .now, log: ProgressLog()) }
  func current() -> Entry {
    let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: sharedGroup)
    let log = url.flatMap {
      try? ProgressLog.restore(Data(contentsOf: $0.appending(path: "summary")))
    }
    return Entry(date: .now, log: log)
  }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(current())
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: [current()], policy: .after(Date().addingTimeInterval(1800))))
  }
}
struct Face: View {
  @Environment(\.widgetFamily) var size
  let entry: Entry
  var body: some View {
    Group {
      if let l = entry.log {
        if size == .accessoryCircular {
          Gauge(value: min(1, Double(l.today()) / 300)) {
            Image(systemName: "flame")
          } currentValueLabel: {
            Text("\(l.streak().current)")
          }.gaugeStyle(.accessoryCircular)
        } else if size == .accessoryRectangular {
          Label("\(l.streak().current) · \(l.today()/60) min", systemImage: "flame")
        } else {
          Summary(log: l, date: entry.date, expanded: size == .systemLarge)
        }
      } else {
        Text("App Group?")
      }
    }.containerBackground(for: .widget) {
      entry.log?.color(0, palette: entry.log?.widgetTheme) ?? Color.black
    }
  }
}
@main struct AcademyWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "Academy", provider: Provider()) { Face(entry: $0) }
      .configurationDisplayName("Science Academy")
      .supportedFamilies([
        .systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular,
      ])
  }
}
