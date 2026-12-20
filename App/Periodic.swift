import SwiftUI

struct Periodic: View {
  @EnvironmentObject var s: Store
  @State var query = ""
  @State var family = ""
  @State var selected = Set<Int>()
  static let elements =
    Bundle.main.url(forResource: "elements", withExtension: "json").flatMap {
      try? Element.load($0)
    } ?? []
  let colors: [Color] = [
    .blue, .green, .mint, .purple, .orange, .pink, .teal, .indigo, .yellow, .cyan, .red,
  ]
  var body: some View {
    let l = s.log
    let families = Set(Self.elements.map(\.family)).sorted()
    ScrollView {
      if Self.elements.isEmpty {
        Text("elements.json ⚠")
      } else {
        Picker(l.t("Gruppe", "Group"), selection: $family) {
          Text(l.t("Alle", "All")).tag("")
          ForEach(families, id: \.self) { Text($0).tag($0) }
        }
        Text(l.t("Zum Vergleichen mehrere Elemente antippen.", "Tap multiple elements to compare."))
          .font(.caption)
        ScrollView(.horizontal) {
          Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            ForEach(Element.grid.indices, id: \.self) { row in
              GridRow {
                ForEach(0..<18, id: \.self) { col in
                  let n = Element.grid[row][col]
                  if n == 0 {
                    Color.clear.frame(width: 44, height: 53)
                  } else {
                    tile(Self.elements[n - 1], families: families)
                  }
                }
              }
            }
          }.padding()
        }
        if !query.isEmpty || !family.isEmpty {
          ForEach(Self.elements.filter(matches)) { e in
            Button("\(e.id)  \(e.name(l.english)) · \(e.symbol)") { toggle(e.id) }
          }
        }
        ForEach(Self.elements.filter { selected.contains($0.id) }) { e in
          VStack(alignment: .leading, spacing: 9) {
            Button("\(e.name(l.english)) · \(e.symbol)  ×") { toggle(e.id) }.font(.title2.bold())
            Text(e.family + " · " + e.values[11])
            Text("\(e.id) p⁺ · \(e.id) e⁻")
            Text(e.values[5])
            LabeledContent(l.t("Masse (u)", "Mass (u)"), value: e.values[3])
            ForEach([12, 13, 16], id: \.self) { j in
              if !e.values[j].isEmpty {
                LabeledContent(
                  j == 12
                    ? l.t("Schmelzpunkt (K)", "Melting (K)")
                    : j == 13
                      ? l.t("Siedepunkt (K)", "Boiling (K)") : l.t("Entdeckung", "Discovery"),
                  value: e.values[j])
              }
            }
            Link(
              "PubChem ↗",
              destination: URL(string: "https://pubchem.ncbi.nlm.nih.gov/element/\(e.id)")!)
          }.padding().background(l.color(2), in: RoundedRectangle(cornerRadius: 16)).padding(
            .horizontal)
        }
        Text(
          l.t(
            "Neutrale Atome. Bei radioaktiven Elementen können sich Massen auf einzelne Isotope beziehen. Fehlende Werte sind ausgeblendet.",
            "Neutral atoms. Masses may refer to individual isotopes. Missing values are omitted.")
        ).font(.caption).padding()
        Link(
          "PubChem · NIH",
          destination: URL(string: "https://pubchem.ncbi.nlm.nih.gov/periodic-table/")!)
      }
    }.searchable(text: $query).paper(l)
  }
  func matches(_ e: Element) -> Bool {
    (family.isEmpty || e.family == family)
      && (query.isEmpty || e.name(s.log.english).localizedCaseInsensitiveContains(query)
        || e.symbol.lowercased() == query.lowercased() || String(e.id) == query)
  }
  func toggle(_ id: Int) {
    if !selected.insert(id).inserted { selected.remove(id) }
  }
  func tile(_ e: Element, families: [String]) -> some View {
    let color = colors[(families.firstIndex(of: e.family) ?? 0) % colors.count]
    return Button {
      toggle(e.id)
    } label: {
      VStack {
        Text(String(e.id)).font(.caption2)
        Text(e.symbol).bold()
      }
      .frame(width: 44, height: 53).foregroundStyle(.white)
      .background(color.opacity(0.35), in: RoundedRectangle(cornerRadius: 7))
      .overlay(
        RoundedRectangle(cornerRadius: 7).stroke(
          selected.contains(e.id) ? .white : color, lineWidth: selected.contains(e.id) ? 3 : 1))
    }.opacity(matches(e) ? 1 : 0.18).accessibilityLabel(e.name(s.log.english))
  }
}
