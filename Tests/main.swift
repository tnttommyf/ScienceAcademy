import Foundation

var a = Attempt()
for n in [2, 1, 0] {
  a.submit(false)
  precondition(a.hearts == n)
}
a.submit(true)
precondition(!a.passed)
a = Attempt()
precondition(a.hearts == 3)
var l = ProgressLog()
let first = catalog[0]
let second = catalog[1]
precondition(!l.unlocked(second, in: catalog))
l.record(first, success: true, path: false, all: catalog)
precondition(l.done.isEmpty)
l.record(first, success: true, path: true, all: catalog)
l.record(first, success: true, path: true, all: catalog)
precondition(l.xp == 25 && l.unlocked(second, in: catalog))
precondition(catalog.filter { $0.subject == 1 }.first.map { l.unlocked($0, in: catalog) } == true)
let now = Date()
func day(_ offset: Int) -> Date {
  ProgressLog.calendar.date(byAdding: .day, value: offset, to: now)!
}
l.seconds[ProgressLog.key(now)] = 299
precondition(l.streak(now).current == 0)
l.seconds[ProgressLog.key(now)] = 300
l.seconds[ProgressLog.key(day(-1))] = 900
precondition(
  l.streak(now).current == 2 && l.streak(day(1)).current == 2 && l.streak(day(2)) == (0, 2))
var activity = Activity()
activity.touch = 0
activity.previous = 0
precondition(activity.tick(1, active: true))
precondition(!activity.tick(2, active: false) && !activity.tick(3, active: true))
activity.touch = 3
activity.previous = 19
precondition(!activity.tick(20, active: true))
precondition(ordered(["Z", "Äpfel", "B"], english: false) == [1, 2, 0])
precondition(
  palettes.count == 12
    && palettes.allSatisfy {
      $0.suffix(3).allSatisfy { $0.count == 6 && UInt32($0, radix: 16) != nil }
    })
precondition(
  Set(catalog.map(\.id)).count == catalog.count
    && catalog.allSatisfy { $0.answer != $0.wrong && URL(string: $0.source)?.scheme == "https" })
l.order.reverse()
let saved = try JSONEncoder().encode(l)
let restored = try ProgressLog.restore(saved)
precondition(l == restored)
l.order = []
precondition((try? ProgressLog.restore(JSONEncoder().encode(l))) == nil)
print("Core checks passed · \(catalog.count) lessons")
let sample =
  "<item><title><![CDATA[A & B]]></title><link>https://www.nasa.gov/a</link><pubDate>Sat</pubDate></item>"
let feed = try readFeed(Data("<rss><channel>\(sample)\(sample)</channel></rss>".utf8))
precondition(feed.count == 1 && feed[0].title == "A & B")
precondition((try? readFeed(Data("unavailable".utf8))) == nil)
if let file = ProcessInfo.processInfo.environment["NASA_XML"] {
  let live = try readFeed(Data(contentsOf: URL(fileURLWithPath: file)))
  print("NASA: \(live.count) items")
}
let elements = try Element.load(URL(fileURLWithPath: "Media/elements.json"))
precondition(
  Element.grid.allSatisfy { $0.count == 18 }
    && Element.grid.flatMap { $0 }.filter { $0 != 0 }.sorted() == Array(1...118))
precondition(elements[78].symbol == "Au" && elements[78].name(false) == "Gold")
print("Periodic table: all 118 entries verified for placement and schema")
for law in Law.allCases {
  let v=law.inputs
  precondition(law.value(v.3,v.4) != nil && law.value(-1,1) == nil)
}
precondition(Law.time.value(1,1) == nil && Law.time.value(1,0.6) == 1.25)
precondition(Law.decay.value(100,11460) == 25 && Law.orbit.value(1,0) == nil)
for p in Planet.all { precondition(abs(p.angle(p.days)-2 * .pi)<0.00001) }
for subject in 0..<5 {
  let levels = catalog.filter { $0.subject == subject }
  precondition(Set(levels.map(\.stage)) == Set(1...5))
  var student = ProgressLog()
  for lesson in levels {
    precondition(student.unlocked(lesson, in:catalog))
    student.record(lesson, success:true, path:true, all:catalog)
  }
  precondition(student.done.count == levels.count)
}
var design = ProgressLog()
design.daily=true
for b in 0..<9 {
  precondition(Set((0..<4).map { design.motif(b,date:day($0)) }).count == 4)
}
