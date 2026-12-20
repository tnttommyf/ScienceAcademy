import Combine
import SwiftUI

struct Subject: View {
  @EnvironmentObject var s: Store
  let i: Int
  var body: some View {
    let l = s.log
    MenuPage(
      name: l.titles[i],
      labels: [
        l.t("Lernpfad", "Path"), l.t("Wissensbibliothek", "Library"),
        l.t("Lernkarten", "Flashcards"), l.t("Fehlertraining", "Review"),
        l.t("KI-Professor", "AI professor"),
        l.t("Wissenschaft zum Anhören", "Audio lessons"),
      ]
        + (i == 0
          ? [
            l.t("Virtuelles Labor", "Virtual lab"), l.t("Periodensystem", "Periodic table"),
            l.t("Virtuelles Planetarium", "Planetarium"),
          ] : []) + ([0, 1, 3].contains(i) ? [l.t("Formelsammlung", "Formula book")] : [])
    ) { j in
      switch j {
      case 0: Paths(i: i)
      case 1: Library(i: i)
      case 2: Cards(i: i)
      case 3: Library(i: i, review: true)
      case 4: Professor()
      case 5: Listening(i: i)
      case 6 where i == 0: Lab()
      case 7: Periodic()
      case 8: Planetarium()
      default: Calculator(laws: i == 0 ? [.light, .orbit, .time] : i == 1 ? [.decay] : [.odds])
      }
    }
  }
}
struct Paths: View {
  @EnvironmentObject var s: Store
  @State var i = 0
  var body: some View {
    let l = s.log
    let lessons = catalog.filter { $0.subject == i }
    let stages =
      l.english
      ? ["Basics", "Advanced", "Expert", "University", "Research"]
      : ["Grundlagen", "Fortgeschritten", "Expertenwissen", "Universität", "Forschung"]
    ScrollView {
      Picker(l.t("Fach", "Subject"), selection: $i) {
        ForEach(ordered(Array(l.titles.prefix(5)), english: l.english), id: \.self) { j in
          Text(l.titles[j]).tag(j)
        }
      }
      ProgressView(value: l.progress(i)).padding()
      ForEach(lessons) { lesson in
        let open = l.unlocked(lesson, in: catalog)
        let number =
          lessons.filter { $0.stage == lesson.stage }.firstIndex(where: { $0.id == lesson.id })! + 1
        if number == 1 {
          Text("\(lesson.stage).0   " + stages[lesson.stage - 1]).font(.headline).frame(
            maxWidth: .infinity, alignment: .leading
          ).padding(.top)
        }
        NavigationLink {
          Reader(item: lesson, path: true)
        } label: {
          HStack {
            Image(
              systemName: l.done.contains(lesson.id)
                ? "checkmark.circle.fill" : open ? "play.circle.fill" : "lock.circle"
            ).font(.largeTitle)
            VStack(alignment: .leading) {
              Text("LEVEL \(lesson.stage).\(number)").font(.caption.bold())
              Text(lesson.title).foregroundStyle(.white)
            }
            Spacer()
          }.padding().background(l.color(2), in: RoundedRectangle(cornerRadius: 20))
        }.disabled(!open).opacity(open ? 1 : 0.65).padding(
          number % 2 == 0 ? .leading : .trailing, 24)
      }
    }.padding(.horizontal).paper(l).navigationTitle(l.t("Lernpfad", "Path"))
  }
}
struct Library: View {
  @EnvironmentObject var s: Store
  var i: Int? = nil
  var review = false
  @State var search = ""
  @State var saved = false
  var body: some View {
    let l = s.log
    let items = catalog.filter {
      (i == nil || i == $0.subject) && (!review || l.missed.contains($0.id))
        && (!saved || l.marked.contains($0.id))
        && (search.isEmpty
          || ($0.title + $0.body + $0.reason).localizedCaseInsensitiveContains(search))
    }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    List {
      if !review {
        Toggle(l.t("Nur Lesezeichen", "Bookmarks only"), isOn: $saved).listRowBackground(l.color(2))
      }
      if items.isEmpty { Text(l.t("Keine Einträge", "No entries")) }
      ForEach(items) { lesson in
        NavigationLink {
          Reader(item: lesson, path: false)
        } label: {
          VStack(alignment: .leading) {
            Text(lesson.title)
            Text(l.titles[lesson.subject] + " · " + String(lesson.stage)).font(.caption)
              .foregroundStyle(l.color(1))
          }
        }
      }.listRowBackground(l.color(2))
    }.searchable(text: $search).paper(l).navigationTitle(l.t("Bibliothek", "Library"))
  }
}
struct Reader: View {
  @EnvironmentObject var s: Store
  @Environment(\.scenePhase) var phase
  let item: Lesson, path: Bool
  @State var attempt = Attempt()
  @State var feedback: Bool?
  @State var answers = [String]()
  @State var activity = Activity()
  let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
  func touch() { activity.touch = ProcessInfo.processInfo.systemUptime }
  var body: some View {
    let l = s.log
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        if path {
          HStack {
            ForEach(0..<3, id: \.self) { n in
              Image(systemName: n < attempt.hearts ? "heart.fill" : "heart").foregroundStyle(.pink)
            }
            Spacer()
            Text("\(l.today()) s").monospacedDigit()
          }
        }
        Text(item.title).font(.largeTitle.bold())
        Text(item.body).lineSpacing(6).textSelection(.enabled)
        if item.subject == 4 {
          Text(l.t("Bildungsinhalt, keine Diagnose.", "Educational material only.")).font(.caption)
        }
        HStack {
          Button {
            s.read(item.body)
          } label: {
            Image(systemName: "speaker.wave.2.fill")
          }
          Button {
            s.voice.stopSpeaking(at: .immediate)
          } label: {
            Image(systemName: "stop.fill")
          }
          Spacer()
          Button {
            if l.marked.contains(item.id) {
              s.log.marked.remove(item.id)
            } else {
              s.log.marked.insert(item.id)
            }
          } label: {
            Image(systemName: l.marked.contains(item.id) ? "bookmark.fill" : "bookmark")
          }
        }.buttonStyle(.bordered)
        if ["flux", "orbit"].contains(item.id) {
          NavigationLink(l.t("Zum Experiment", "Experiment")) { Lab() }
        }
        Divider()
        Text(item.question).font(.headline)
        if let right = feedback {
          Text(right ? l.t("Richtig", "Correct") : l.t("Lösung · ", "Solution · ") + item.answer)
            .bold().foregroundStyle(l.color(1))
          Text(item.reason)
          NavigationLink(l.t("KI-Professor fragen","Ask professor")) {Professor(context:item)}
          if !right {
            Button(
              path && attempt.hearts == 0
                ? l.t("Level neu starten", "Restart level") : l.t("Erneut versuchen", "Try again")
            ) {
              if attempt.hearts == 0 { attempt = Attempt() }
              feedback = nil
              answers.shuffle()
            }.buttonStyle(.borderedProminent)
          } else if path,
            let next = catalog.first(where: {
              $0.subject == item.subject && !l.done.contains($0.id)
            })
          {
            NavigationLink(l.t("Weiter · ", "Next · ") + next.title) {
              Reader(item: next, path: true)
            }
          }
        } else {
          ForEach(answers, id: \.self) { answer in
            Button {
              guard feedback == nil else { return }
              let yes = answer == item.answer
              if path { attempt.submit(yes) }
              s.log.record(item, success: yes, path: path, all: catalog)
              feedback = yes
            } label: {
              Text(answer).frame(maxWidth: .infinity, alignment: .leading).padding().background(
                l.color(2), in: RoundedRectangle(cornerRadius: 14))
            }
          }
        }
        Link(
          l.t("Quelle ↗  ", "Source ↗  ") + (URL(string: item.source)?.host ?? ""),
          destination: URL(string: item.source)!)
      }.padding()
    }.paper(l).navigationBarTitleDisplayMode(.inline)
      .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in touch() })
      .onAppear {
        if path { s.log.last = item.id }
        if answers.isEmpty { answers = [item.answer, item.wrong].shuffled() }
        touch()
      }
      .onDisappear {
        activity = Activity()
        s.voice.stopSpeaking(at: .immediate)
      }
      .onChange(of: phase) { _, _ in activity = Activity() }
      .onReceive(timer) { _ in
        if activity.tick(ProcessInfo.processInfo.systemUptime, active: phase == .active) {
          s.log.seconds[ProgressLog.key(Date()), default: 0] += 1
        }
      }
  }
}
struct Cards: View {
  let i: Int
  @EnvironmentObject var s: Store
  var body: some View {
    List {
      ForEach(catalog.filter { $0.subject == i }) { x in
        DisclosureGroup(x.question) {
          Text(x.answer).bold()
          Text(x.reason)
        }
      }.listRowBackground(s.log.color(2))
    }.paper(s.log)
  }
}
struct Statistics: View {
  @EnvironmentObject var s: Store
  var body: some View {
    let l = s.log
    List {
      Section {
        Summary(log: l, expanded: true).padding().background(
          l.color(0, palette: l.widgetTheme), in: RoundedRectangle(cornerRadius: 16))
        Text("\(l.done.count) Level · \(l.seconds.values.reduce(0,+)/60) min")
        Text("✓ \(l.correct)    × \(l.errors)    \(100*l.correct/max(1,l.correct+l.errors)) %")
        NavigationLink(l.t("Fehlertraining", "Review") + " (\(l.missed.count))") {
          Library(review: true)
        }
      }.listRowBackground(l.color(2))
      ForEach(ordered(Array(l.titles.prefix(5)), english: l.english), id: \.self) { i in
        ProgressView(value: l.progress(i)) { Text(l.titles[i]) }
      }.listRowBackground(l.color(2))
    }.paper(l).navigationTitle(l.t("Statistik", "Statistics"))
  }
}
