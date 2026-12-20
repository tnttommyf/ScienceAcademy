import Foundation

struct Element: Identifiable {
  let id: Int, values: [String]
  var symbol: String { values[1] }
  var family: String { values[15] }
  func name(_ en: Bool) -> String { en ? values[2] : Self.names[id - 1] }
  static let names =
    "Wasserstoff Helium Lithium Beryllium Bor Kohlenstoff Stickstoff Sauerstoff Fluor Neon Natrium Magnesium Aluminium Silicium Phosphor Schwefel Chlor Argon Kalium Calcium Scandium Titan Vanadium Chrom Mangan Eisen Cobalt Nickel Kupfer Zink Gallium Germanium Arsen Selen Brom Krypton Rubidium Strontium Yttrium Zirconium Niob Molybdän Technetium Ruthenium Rhodium Palladium Silber Cadmium Indium Zinn Antimon Tellur Iod Xenon Caesium Barium Lanthan Cer Praseodym Neodym Promethium Samarium Europium Gadolinium Terbium Dysprosium Holmium Erbium Thulium Ytterbium Lutetium Hafnium Tantal Wolfram Rhenium Osmium Iridium Platin Gold Quecksilber Thallium Blei Bismut Polonium Astat Radon Francium Radium Actinium Thorium Protactinium Uran Neptunium Plutonium Americium Curium Berkelium Californium Einsteinium Fermium Mendelevium Nobelium Lawrencium Rutherfordium Dubnium Seaborgium Bohrium Hassium Meitnerium Darmstadtium Röntgenium Copernicium Nihonium Flerovium Moscovium Livermorium Tenness Oganesson"
    .components(separatedBy: " ")
  static let grid: [[Int]] = [
    [1] + Array(repeating: 0, count: 16) + [2],
    [3, 4] + Array(repeating: 0, count: 10) + Array(5...10),
    [11, 12] + Array(repeating: 0, count: 10) + Array(13...18),
    Array(19...36), Array(37...54),
    [55, 56, 0] + Array(72...86), [87, 88, 0] + Array(104...118),
    [0, 0, 0] + Array(57...71), [0, 0, 0] + Array(89...103),
  ]
  static func load(_ url: URL) throws -> [Element] {
    struct Response: Decodable {
      struct Body: Decodable {
        struct RowData: Decodable { let Cell: [String] }
        let Row: [RowData]
      }
      let Table: Body
    }
    let rows = try JSONDecoder().decode(Response.self, from: Data(contentsOf: url)).Table.Row
    guard rows.count == 118, names.count == 118,
      rows.enumerated().allSatisfy({
        $0.element.Cell.count == 17 && Int($0.element.Cell[0]) == $0.offset + 1
      })
    else { throw CocoaError(.fileReadCorruptFile) }
    return rows.enumerated().map { Element(id: $0.offset + 1, values: $0.element.Cell) }
  }
}
