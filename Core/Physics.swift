import Foundation

enum Law: String, CaseIterable {
  case light = "F = L / (4πr²)"
  case orbit = "v = √(GM / r)"
  case time = "Δt = Δτ / √(1 − β²)"
  case decay = "N = N₀ · 2^(−t / T)"
  case odds = "O₁ = O₀ · LR"
  var inputs: (String, String, String, Double, Double, String) {
    switch self {
    case .light: return ("L · W", "r · m", "W/m²", 144 * .pi, 3, "flux")
    case .orbit: return ("M · kg", "r · m", "m/s", 5.972e24, 7e6, "orbit")
    case .time: return ("Δτ · s", "β = v/c", "s", 1, 0.6, "clock")
    case .decay: return ("N₀ · %", "t · a", "%", 100, 11460, "carbon")
    case .odds: return ("O₀", "LR", "O₁", 0.01, 40, "odds")
    }
  }
  func value(_ a: Double, _ b: Double) -> Double? {
    guard a.isFinite, b.isFinite, a > 0, b >= 0 else { return nil }
    let y: Double
    switch self {
    case .light: y = a / (4 * .pi * b * b)
    case .orbit: y = sqrt(6.67430e-11 * a / b)
    case .time:
      guard b < 1 else { return nil }
      y = a / sqrt(1 - b * b)
    case .decay:
      guard a <= 100 else { return nil }
      y = a * pow(2, -b / 5730)
    case .odds: y = a * b
    }
    return y.isFinite ? y : nil
  }
}
struct Planet {
  let name: String, en: String, au: Double, days: Double, km: Int
  init(_ de: String, _ en: String, _ distance: Double, _ period: Double, _ radius: Int) {
    name = de
    self.en = en
    au = distance
    days = period
    km = radius
  }
  func angle(_ day: Double) -> Double { 2 * .pi * day / days }
  static let all = [
    Planet("Merkur", "Mercury", 0.387, 87.97, 2440), Planet("Venus", "Venus", 0.723, 224.7, 6052),
    Planet("Erde", "Earth", 1, 365.256, 6371), Planet("Mars", "Mars", 1.524, 686.98, 3390),
    Planet("Jupiter", "Jupiter", 5.203, 4332.6, 69911),
    Planet("Saturn", "Saturn", 9.54, 10759, 58232),
    Planet("Uranus", "Uranus", 19.19, 30687, 25362),
    Planet("Neptun", "Neptune", 30.07, 60190, 24622),
  ]
}
