import SwiftUI
import WidgetKit

extension ProgressLog {
  func color(_ index: Int, palette: Int? = nil) -> Color {
    let v = UInt32(
      palettes[palette ?? theme].suffix(3)[palettes[palette ?? theme].count - 3 + index], radix: 16)!
    return Color(
      red: Double(v >> 16) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
  }
  func t(_ de: String, _ en: String) -> String { english ? en : de }
  var titles: [String] {
    [
      t("Astrophysik", "Astrophysics"),
      t("Steinzeit & Menschheitsgeschichte", "Stone Age & human history"),
      t("Dinosaurier & Paläontologie", "Dinosaurs & paleontology"),
      t("Forensik & Kriminalistik", "Forensic science & investigation"),
      t("Psychologie", "Psychology"), "Science News", "Science Live", "Science Tracker",
      "Science AI",
    ]
  }
  var descriptions: [String] {
    english
      ? [
        "From photons to galaxies", "Read the traces of our past", "Reconstruct lost worlds",
        "Weigh evidence and uncertainty", "Explore memory and behaviour", "Read NASA headlines",
        "Visit public observation services", "Explore research sites", "Professor · setup status",
      ]
      : [
        "Vom Photon zur Galaxie", "Spuren unserer Vorfahren lesen",
        "Vergangene Welten rekonstruieren", "Spuren bewerten, Fehler erkennen",
        "Gedächtnis und Verhalten verstehen", "Schlagzeilen der NASA lesen",
        "Öffentliche Beobachtungsdienste", "Forschungsorte auf der Weltkarte",
        "KI-Professor · Einrichtungsstatus",
      ]
  }
  func progress(_ subject: Int) -> Double {
    let lessons = catalog.filter { $0.subject == subject }
    return Double(lessons.filter { done.contains($0.id) }.count) / Double(max(1, lessons.count))
  }
}
let sharedGroup = "group.org.scienceacademy.privateapp"
struct Summary: View {
  let log: ProgressLog
  var date = Date()
  var expanded = false
  var body: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Label("\(log.streak(date).current)", systemImage: "flame.fill")
        Spacer()
        Text("\(log.xp) XP")
      }.font(.headline)
      ProgressView(value: min(1, Double(log.today(date)) / Double(log.goal * 60)))
      Text("\(log.today(date)/60) / \(log.goal) min").font(.caption.monospacedDigit())
      if expanded {
        Text(log.t("Rekord ", "Best ") + "\(log.streak(date).best)").font(.caption)
        HStack {
          ForEach(-6...0, id: \.self) { offset in
            let d = ProgressLog.calendar.date(byAdding: .day, value: offset, to: date)!
            VStack {
              Image(systemName: log.today(d) >= 300 ? "checkmark.circle.fill" : "circle")
              Text(d, format: .dateTime.weekday(.narrow))
            }.frame(maxWidth: .infinity)
          }
        }.font(.caption2)
      }
    }.foregroundStyle(log.color(1, palette: log.widgetTheme)).tint(
      log.color(1, palette: log.widgetTheme))
  }
}
