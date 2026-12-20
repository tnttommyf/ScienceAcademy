import Foundation

struct Lesson: Identifiable {
  let id: String, subject: Int, stage: Int
  let title: String, body: String, question: String, answer: String, wrong: String, reason: String,
    source: String
  init(_ line: String) {
    let v = line.components(separatedBy: "|")
    precondition(v.count == 10, line)
    id = v[0]
    subject = Int(v[1])!
    stage = Int(v[2])!
    title = v[3]
    body = v[4]
    question = v[5]
    answer = v[6]
    wrong = v[7]
    reason = v[8]
    source = v[9]
  }
}
struct Attempt {
  private(set) var hearts = 3
  private(set) var passed = false
  mutating func submit(_ correct: Bool) {
    guard hearts > 0, !passed else { return }
    if correct { passed = true } else { hearts -= 1 }
  }
}
struct ProgressLog: Codable, Equatable {
  var order = Array(0...8), theme = 0, goal = 10, english = false
  var brightness = 0.0, motion = true, scale = 17.0, widgetTheme = 0
  var done = Set<String>(), marked = Set<String>(), missed = Set<String>()
  var correct = 0, errors = 0, last = ""
  var seconds = [String: Int]()
  var choices: [Int: Int]?
  var shades: [Int: Double]?
  var daily: Bool?
  var favorites: [Story]?
  var history: [Exchange]?
  var cached: [Story]?
  func motif(_ i: Int, date: Date = Date()) -> Int {
    let n = min(3, max(0, choices?[i] ?? 0))
    return daily == true
      ? (n + (Self.calendar.ordinality(of: .day, in: .era, for: date) ?? 0)) % 4 : n
  }
  var photos = [Int: Data]()
  var xp: Int { done.count * 25 }
  func unlocked(_ lesson: Lesson, in all: [Lesson]) -> Bool {
    done.contains(lesson.id)
      || all.filter { $0.subject == lesson.subject }.prefix { $0.id != lesson.id }.allSatisfy {
        done.contains($0.id)
      }
  }
  mutating func record(_ item: Lesson, success: Bool, path: Bool, all: [Lesson]) {
    if success {
      correct += 1
      missed.remove(item.id)
      if path && unlocked(item, in: all) { done.insert(item.id) }
    } else {
      errors += 1
      missed.insert(item.id)
    }
  }
  static var calendar: Calendar { Calendar(identifier: .gregorian) }
  static func key(_ date: Date) -> String {
    let c = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
  }
  func today(_ date: Date = Date()) -> Int { seconds[Self.key(date), default: 0] }
  func streak(_ date: Date = Date()) -> (current: Int, best: Int) {
    let days = seconds.filter { $0.value >= 300 }.keys.sorted()
    var lastDay = ""
    var run = 0
    var best = 0
    for day in days {
      let p = day.split(separator: "-").compactMap { Int($0) }
      guard p.count == 3,
        let d = Self.calendar.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))
      else { continue }
      run = Self.key(Self.calendar.date(byAdding: .day, value: -1, to: d)!) == lastDay ? run + 1 : 1
      best = max(run, best)
      lastDay = day
    }
    let yesterday = Self.calendar.date(byAdding: .day, value: -1, to: date)!
    return (lastDay == Self.key(date) || lastDay == Self.key(yesterday) ? run : 0, best)
  }
  static func restore(_ data: Data) throws -> Self {
    let s = try JSONDecoder().decode(Self.self, from: data)
    guard (s.shades ?? [:]).values.allSatisfy({ (-0.4...0.4).contains($0) }),
      ((s.cached ?? []) + (s.favorites ?? [])).allSatisfy({ $0.id.scheme == "https" })
    else { throw CocoaError(.fileReadCorruptFile) }
    guard s.order.sorted() == Array(0...8), (0..<12).contains(s.theme),
      (0..<12).contains(s.widgetTheme),
      (5...180).contains(s.goal), (14...26).contains(s.scale), (-0.4...0.4).contains(s.brightness),
      s.seconds.allSatisfy({ $0.key.count == 10 && (0...100000).contains($0.value) }),
      (0...1_000_000_000).contains(s.correct), (0...1_000_000_000).contains(s.errors)
    else { throw CocoaError(.fileReadCorruptFile) }
    return s
  }
}
struct Activity {
  var touch = -Double.infinity, previous = -Double.infinity
  mutating func tick(_ now: Double, active: Bool) -> Bool {
    defer { previous = now }
    if !active { touch = -.infinity }
    return active && now - touch <= 15 && now >= touch && (0.75...1.5).contains(now - previous)
  }
}
let palettes = [
  "Cosmic Blue 101C30 65A9FF 203B60", "Deep Space 08090F A1A7C9 232638",
  "Nebula Purple 1B112C BC8AFF 392350",
  "Emerald Science 0B211C 4FE2A4 174435", "Solar Gold 211B10 EBC36B 47381C",
  "Crimson Red 240F16 F26778 4B202C",
  "Arctic Cyan 0D2029 65E3EF 1C414D", "Titanium Silver 1A1D22 C5CDD8 343B46",
  "Mars Copper 261810 E99B65 503222",
  "Midnight Pink 251324 F68BCB 482444", "Quantum Indigo 15152F 8C94FF 2D305C",
  "Obsidian 080808 EEEEEE 252525",
].map { $0.components(separatedBy: " ") }
func ordered(_ items: [String], english: Bool) -> [Int] {
  items.indices.sorted {
    items[$0].compare(
      items[$1], options: [.caseInsensitive, .diacriticInsensitive],
      locale: Locale(identifier: english ? "en" : "de")) == .orderedAscending
  }
}

struct Exchange: Identifiable, Codable, Equatable {
  var id = UUID()
  let query: String
  let response: String
}
