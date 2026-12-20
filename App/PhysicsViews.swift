import Charts
import Combine
import SceneKit
import SwiftUI

struct Calculator: View {
  @EnvironmentObject var s: Store
  let laws: [Law]
  @State var index = 0
  @State var first = ""
  @State var second = ""
  func example() {
    let v = laws[index].inputs
    first = String(v.3)
    second = String(v.4)
  }
  var body: some View {
    let l = s.log
    let law = laws[index]
    let v = law.inputs
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Picker("Formel", selection: $index) {
          ForEach(laws.indices, id: \.self) { i in Text(laws[i].rawValue).tag(i) }
        }.onChange(of: index) { _, _ in example() }
        Text(law.rawValue).font(.title2.monospaced())
        LabeledContent(v.0) { TextField(v.0, text: $first).textFieldStyle(.roundedBorder) }
        LabeledContent(v.1) { TextField(v.1, text: $second).textFieldStyle(.roundedBorder) }
        if let a = Double(first.replacingOccurrences(of: ",", with: ".")),
          let b = Double(second.replacingOccurrences(of: ",", with: ".")),
          let y = law.value(a, b)
        {
          Text(String(format: "≈ %.7g ", y) + v.2).font(.title.bold()).foregroundStyle(l.color(1))
          Chart {
            ForEach(1...60, id: \.self) { i in
              let x = max(0.01, b) * Double(i) / 30
              if let f = law.value(a, x), abs(f) < 1e100 {
                LineMark(x: .value(v.1, x), y: .value(v.2, f))
              }
            }
            if abs(y) < 1e100 {
              PointMark(x: .value(v.1, b), y: .value(v.2, y)).foregroundStyle(.white)
            }
          }.frame(height: 150).chartXAxisLabel(v.1).chartYAxisLabel(v.2)
        } else {
          Text(l.t("Eingaben außerhalb des Modells", "Values outside the model"))
        }
        Button(l.t("Beispiel laden", "Load example")) { example() }
        if law == .orbit { Text("G ≈ 6,67430 × 10⁻¹¹ m³ kg⁻¹ s⁻²") }
        if law == .decay { Text("T = 5730 a · N₀ = Anfangsanteil · t = Alter in Jahren") }
        if law == .odds {
          Text("O₀ = Ausgangschancen · LR = Verhältnis der bedingten Wahrscheinlichkeiten")
        }
        if let item = catalog.first(where: { $0.id == v.5 }) {
          Text(item.body).lineSpacing(5)
          NavigationLink(item.title) { Reader(item: item, path: false) }
        }
      }.padding()
    }.paper(l).onAppear { if first.isEmpty { example() } }
  }
}

struct Planetarium: View {
  @EnvironmentObject var s: Store
  @State var day = 0.0
  @State var rate = 10.0
  @State var paths = true
  @State var selection = 2
  @State var reset = UUID()
  @State var search = ""
  @State var running = true
  @Environment(\.scenePhase) var phase
  let clock = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
  var body: some View {
    let l = s.log
    let p = Planet.all[selection]
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        SystemView(day: day, paths: paths, selection: selection).id(reset).frame(height: 340)
          .clipShape(RoundedRectangle(cornerRadius: 20))
        HStack {
          Button {
            running.toggle()
          } label: {
            Image(systemName: running ? "pause.fill" : "play.fill")
          }
          Spacer()
          Text(l.t("Tag ", "Day ") + String(Int(day)))
          Spacer()
          Button(l.t("Zurücksetzen", "Reset")) {
            day = 0
            reset = UUID()
          }
        }.buttonStyle(.bordered)
        Slider(value: $rate, in: -365...365)
        Text("\(rate,specifier:"%.1f") d/s")
        Toggle(l.t("Umlaufbahnen", "Orbits"), isOn: $paths)
        ScrollView(.horizontal) {
          HStack {
            ForEach(Planet.all.indices, id: \.self) { i in
              let name = l.t(Planet.all[i].name, Planet.all[i].en)
              if search.isEmpty || name.localizedCaseInsensitiveContains(search) {
                Button(name) { selection = i }.buttonStyle(.bordered).tint(
                  i == selection ? l.color(1) : .white)
              }
            }
          }
        }
        Text(l.t(p.name, p.en)).font(.title2.bold())
        Text("a ≈ \(p.au.formatted()) AU · T ≈ \(p.days.formatted()) d · R ≈ \(p.km) km")
        Text(
          l.t(
            "Vereinfachtes Modell mit Kreisbahnen und gemeinsamen Startwinkeln. Bahnen gestaucht, Radien überhöht. Keine aktuellen Positionen. Mit zwei Fingern zoomen.",
            "Simplified circular orbits with equal initial angles. Compressed distances, exaggerated radii. No live positions. Pinch to zoom."
          ))
        Link(
          "NASA · Solar System",
          destination: URL(string: "https://science.nasa.gov/solar-system/planets/")!)
      }.padding()
    }.searchable(text: $search).paper(l).onReceive(clock) { _ in
      if running && phase == .active { day += rate * 0.05 }
    }.onAppear { running = l.motion }
  }
}
struct SystemView: UIViewRepresentable {
  let day: Double, paths: Bool, selection: Int
  func makeUIView(context: Context) -> SCNView {
    let view = SCNView()
    let scene = SCNScene()
    view.scene = scene
    view.backgroundColor = .black
    view.allowsCameraControl = true
    view.autoenablesDefaultLighting = true
    let root = scene.rootNode
    let cam = SCNNode()
    cam.camera = SCNCamera()
    cam.position = SCNVector3(0, 14, 16)
    root.addChildNode(cam)
    cam.look(at: SCNVector3Zero)
    let sun = SCNNode(geometry: SCNSphere(radius: 0.72))
    sun.geometry?.firstMaterial?.emission.contents = UIColor.orange
    root.addChildNode(sun)
    let colors: [UIColor] = [.gray, .orange, .systemBlue, .red, .brown, .yellow, .cyan, .blue]
    for i in Planet.all.indices {
      let planet = SCNNode(
        geometry: SCNSphere(radius: 0.11 + CGFloat(sqrt(Double(Planet.all[i].km) / 69911)) * 0.25))
      planet.name = "p\(i)"
      planet.geometry?.firstMaterial?.diffuse.contents = colors[i]
      root.addChildNode(planet)
      let ring = SCNNode(geometry: SCNTorus(ringRadius: CGFloat(i) + 1.5, pipeRadius: 0.008))
      ring.name = "r\(i)"
      ring.geometry?.firstMaterial?.emission.contents = UIColor.darkGray
      root.addChildNode(ring)
      if i == 5 {
        let band = SCNNode(geometry: SCNTorus(ringRadius: 0.48, pipeRadius: 0.04))
        band.geometry?.firstMaterial?.diffuse.contents = UIColor.orange
        planet.addChildNode(band)
      }
    }
    return view
  }
  func updateUIView(_ view: SCNView, context: Context) {
    guard let root = view.scene?.rootNode else { return }
    for i in Planet.all.indices {
      let a = Planet.all[i].angle(day)
      let r = Double(i) + 1.5
      let p = root.childNode(withName: "p\(i)", recursively: false)
      p?.position = SCNVector3(Float(r * cos(a)), 0, Float(-r * sin(a)))
      p?.geometry?.firstMaterial?.emission.contents = i == selection ? UIColor.white : UIColor.black
      root.childNode(withName: "r\(i)", recursively: false)?.isHidden = !paths
    }
  }
}
