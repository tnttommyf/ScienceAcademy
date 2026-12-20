import AVFoundation
import SwiftUI
import WidgetKit

final class Store: ObservableObject {
  static let file = URL.applicationSupportDirectory.appending(path: "academy-v1.json")
  @Published var warning: String?
  @Published var log = ProgressLog() {
    didSet {
      var check = oldValue
      check.seconds = log.seconds
      if oldValue.seconds != log.seconds && check == log {
        saveTime()
      } else {
        save()
      }
    }
  }
  static let clockFile = URL.applicationSupportDirectory.appending(path: "active-time.json")
  let voice = AVSpeechSynthesizer()
  init() {
    do {
      try FileManager.default.createDirectory(
        at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
      if FileManager.default.fileExists(atPath: Self.file.path) {
        log = try ProgressLog.restore(Data(contentsOf: Self.file))
        if let data = try? Data(contentsOf: Self.clockFile),
          let times = try? JSONDecoder().decode([String: Int].self, from: data)
        {
          for (key, value) in times { log.seconds[key] = max(log.seconds[key] ?? 0, value) }
        }
      } else {
        save()
      }
    } catch {
      let copy = Self.file.deletingLastPathComponent().appending(path: UUID().uuidString + ".json")
      try? FileManager.default.copyItem(at: Self.file, to: copy)
      warning = error.localizedDescription
    }
  }
  func saveTime() {
    do {
      try JSONEncoder().encode(log.seconds).write(to: Self.clockFile, options: .atomic)
      if log.today() % 60 == 0 { try publish() }
    } catch { warning = error.localizedDescription }
  }
  func save() {
    do {
      try JSONEncoder().encode(log).write(
        to: Self.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      try? FileManager.default.removeItem(at: Self.clockFile)
      try publish()
    } catch { warning = error.localizedDescription }
  }
  func publish() throws {
    if let folder = FileManager.default.containerURL(
      forSecurityApplicationGroupIdentifier: sharedGroup)
    {
      var snapshot = log
      snapshot.photos = [:]
      snapshot.history=nil; snapshot.favorites=nil; snapshot.cached=nil
      try JSONEncoder().encode(snapshot).write(
        to: folder.appending(path: "summary"), options: .atomic)
      WidgetCenter.shared.reloadAllTimelines()
    }
  }
  func read(_ text: String, language: String = "de-DE") {
    voice.stopSpeaking(at: .immediate)
    let line = AVSpeechUtterance(string: text)
    line.voice = AVSpeechSynthesisVoice(language: language)
    voice.speak(line)
  }
}

@main struct AcademyApp: App {
  @StateObject var store = Store()
  @StateObject var narration = Narrator()
  var body: some Scene {
    WindowGroup {
      let l = store.log
      TabView {
        NavigationStack { Home() }.tabItem { Label(l.t("Start", "Home"), systemImage: "house") }
        NavigationStack { Paths() }.tabItem {
          Label(
            l.t("Lernpfad", "Path"),
            systemImage: "point.topleft.down.to.point.bottomright.curvepath")
        }
        NavigationStack { Professor() }.tabItem { Label("Science AI", systemImage: "sparkles") }
        NavigationStack { Statistics() }.tabItem {
          Label(l.t("Statistik", "Stats"), systemImage: "chart.bar")
        }
        NavigationStack { Settings() }.tabItem {
          Label(l.t("Optionen", "Options"), systemImage: "gearshape")
        }
      }
      .environmentObject(store).environmentObject(narration).preferredColorScheme(.dark).tint(
        l.color(1)
      )
      .environment(\.locale, Locale(identifier: l.english ? "en" : "de"))
      .font(.system(size: l.scale))
      .transaction { if !l.motion { $0.disablesAnimations = true } }
      .alert(
        "Science Academy",
        isPresented: Binding(get: { store.warning != nil }, set: { _ in store.warning = nil })
      ) {
        Button("OK") { store.warning = nil }
      } message: {
        Text(store.warning ?? "")
      }
    }
  }
}
extension View {
  func paper(_ l: ProgressLog) -> some View {
    scrollContentBackground(.hidden).background(l.color(0).ignoresSafeArea())
      .toolbarBackground(l.color(0), for: .navigationBar, .tabBar).toolbarBackground(
        .visible, for: .navigationBar, .tabBar)
  }
}
struct Banner: View {
  let i: Int
  let l: ProgressLog
  static let art: [UIImage] = {
    guard let a = UIImage(named: "atlas")?.cgImage else { return [] }
    let w = a.width / 3
    return (0...8).compactMap { j in
      a.cropping(to: CGRect(x: j % 3 * w + 2, y: j / 3 * w + 2, width: w - 4, height: w - 4)).map {
        UIImage(cgImage: $0)
      }
    }
  }()
  static let extra: [UIImage] = {
    guard let a = UIImage(named: "motifs")?.cgImage else { return [] }
    return (0..<27).compactMap { j in
      let x = j % 3 * a.width / 3
      let y = j / 3 * a.height / 9
      let rect = CGRect(x: x + 3, y: y + 5, width: a.width / 3 - 6, height: a.height / 9 - 10)
      return a.cropping(to: rect).map { UIImage(cgImage: $0) }
    }
  }()
  var image: UIImage? {
    if let photo = l.photos[i], let custom = UIImage(data: photo) { return custom }
    let n = l.motif(i)
    if n > 0 && Self.extra.count == 27 { return Self.extra[i * 3 + n - 1] }
    return Self.art.count == 9 ? Self.art[i] : nil
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Spacer(minLength: 65)
      Text(l.titles[i]).font(.title2.bold())
      Text(l.descriptions[i]).font(.subheadline)
      if i < 5 {
        HStack {
          ProgressView(value: l.progress(i)).tint(.white)
          Text(l.progress(i), format: .percent.precision(.fractionLength(0))).font(.caption.bold())
        }
      }
    }.foregroundStyle(.white).padding(18).frame(maxWidth: .infinity, alignment: .leading)
      .background(
        LinearGradient(colors: [.clear, .black.opacity(0.9)], startPoint: .top, endPoint: .bottom)
      )
      .background {
        GeometryReader { g in
          if let p = image {
            Image(uiImage: p).resizable().scaledToFill().frame(
              width: g.size.width, height: g.size.height
            ).brightness(l.shades?[i] ?? l.brightness)
          }
        }
      }.clipShape(RoundedRectangle(cornerRadius: 21))
  }
}
struct Home: View {
  @EnvironmentObject var s: Store
  var body: some View {
    let l = s.log
    List {
      TimelineView(.periodic(from: .now, by: 60)) { ctx in
        VStack(spacing: 12) {
          HStack {
            Label("\(l.streak(ctx.date).current)", systemImage: "flame.fill")
            Spacer()
            Text("\(l.xp) XP")
            Spacer()
            Text("\(l.today(ctx.date)/60) / \(l.goal) min")
          }.font(.headline.monospacedDigit()).foregroundStyle(l.color(1))
          ProgressView(value: min(1, Double(l.today(ctx.date)) / Double(l.goal * 60)))
        }
      }.listRowBackground(l.color(2))
      if let item = catalog.first(where: { $0.id == l.last }) {
        NavigationLink(l.t("Fortsetzen · ", "Continue · ") + item.title) {
          Reader(item: item, path: true)
        }.listRowBackground(l.color(2))
      }
      ForEach(l.order, id: \.self) { i in
        NavigationLink {
          Destination(i: i)
        } label: {
          Banner(i: i, l: l)
        }
        .listRowBackground(Color.clear).listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 7, leading: 0, bottom: 7, trailing: 0))
      }.onMove { from, to in
        s.log.order.move(fromOffsets: from, toOffset: to)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
      }
    }.paper(l).navigationTitle("Science Academy")
      .toolbar {
        NavigationLink {
          Library()
        } label: {
          Image(systemName: "magnifyingglass")
        }
      }
  }
}
struct Destination: View {
  let i: Int
  var body: some View {
    switch i {
    case 5: News()
    case 6: Live()
    case 7: Tracker()
    case 8: Professor()
    default: Subject(i: i)
    }
  }
}
struct MenuPage<Content: View>: View {
  @EnvironmentObject var s: Store
  let name: String, labels: [String]
  @ViewBuilder let content: (Int) -> Content
  var body: some View {
    List {
      ForEach(ordered(labels, english: s.log.english), id: \.self) { i in
        NavigationLink(labels[i]) {
          content(i).navigationTitle(labels[i]).navigationBarTitleDisplayMode(.inline)
        }
      }.listRowBackground(s.log.color(2))
    }.paper(s.log).navigationTitle(name)
  }
}
