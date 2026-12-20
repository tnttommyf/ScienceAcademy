import Foundation
var a = Attempt()
for n in [2,1,0] { a.submit(false); precondition(a.hearts == n) }
a.submit(true); precondition(!a.passed)
a = Attempt(); precondition(a.hearts == 3)
var l = ProgressLog()
let first = catalog[0], second = catalog[1]
precondition(!l.unlocked(second,in:catalog))
l.record(first,success:true,path:false,all:catalog)
precondition(l.done.isEmpty)
l.record(first,success:true,path:true,all:catalog)
l.record(first,success:true,path:true,all:catalog)
precondition(l.xp == 25 && l.unlocked(second,in:catalog))
precondition(catalog.filter{$0.subject == 1}.first.map{l.unlocked($0,in:catalog)} == true)
let now = Date()
func day(_ offset:Int)->Date { ProgressLog.calendar.date(byAdding:.day,value:offset,to:now)! }
l.seconds[ProgressLog.key(now)] = 299
precondition(l.streak(now).current == 0)
l.seconds[ProgressLog.key(now)] = 300
l.seconds[ProgressLog.key(day(-1))] = 900
precondition(l.streak(now).current == 2 && l.streak(day(1)).current == 2 && l.streak(day(2)) == (0,2))
var activity = Activity()
activity.touch = 0; activity.previous = 0
precondition(activity.tick(1,active:true))
precondition(!activity.tick(2,active:false) && !activity.tick(3,active:true))
activity.touch = 3; activity.previous = 19
precondition(!activity.tick(20,active:true))
precondition(ordered(["Z","Äpfel","B"],english:false) == [1,2,0])
precondition(palettes.count == 12 && palettes.allSatisfy{$0.suffix(3).allSatisfy{$0.count == 6 && UInt32($0,radix:16) != nil}})
precondition(Set(catalog.map(\.id)).count == catalog.count && catalog.allSatisfy{$0.answer != $0.wrong && URL(string:$0.source)?.scheme == "https"})
l.order.reverse()
let saved = try JSONEncoder().encode(l)
let restored = try ProgressLog.restore(saved)
precondition(l == restored)
l.order = []
precondition((try? ProgressLog.restore(JSONEncoder().encode(l))) == nil)
print("Core checks passed · \(catalog.count) lessons")
