import SwiftUI
import MapKit
import Charts
import SceneKit

struct Lab:View {
    @EnvironmentObject var s:Store
    @State var radius = 2.0
    @State var rotate = true
    var body:some View {
        let l = s.log
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                Text(l.t("Licht einer Punktquelle","Point source")).font(.title2.bold())
                Orbit(radius:radius,rotate:rotate && l.motion).frame(height:230).clipShape(RoundedRectangle(cornerRadius:18))
                Toggle(l.t("Rotation","Rotation"),isOn:$rotate)
                Text("r = \(radius, specifier:"%.1f") m     F = \(36/(radius*radius),specifier:"%.2f") W/m²").monospacedDigit()
                Slider(value:$radius,in:1...6,step:0.1)
                Chart {
                    ForEach(10...60,id:\.self) { j in
                        let x = Double(j)/10
                        LineMark(x:.value("m",x),y:.value("W/m²",36/(x*x)))
                    }
                    PointMark(x:.value("m",radius),y:.value("W/m²",36/(radius*radius))).foregroundStyle(.white)
                }.chartXAxisLabel("m").chartYAxisLabel("W/m²").frame(height:180)
                Text("F = L / (4πr²) · L = 144π W")
                Text(l.t("Ideales Vakuum, isotrope Quelle. Die blaue Sonde markiert den Abstand. Größen und Rotation sind schematisch. Mit zwei Fingern zoomen.","Vacuum, isotropic source. Blue probe marks distance. Sizes and rotation are schematic. Pinch to zoom."))
            }.padding()
        }.paper(l)
    }
}
struct Orbit:UIViewRepresentable {
    let radius:Double, rotate:Bool
    func makeUIView(context:Context)->SCNView {
        let v = SCNView()
        v.scene = SCNScene(); v.allowsCameraControl = true; v.autoenablesDefaultLighting = true
        let root = v.scene!.rootNode
        let cam = SCNNode(); cam.camera = SCNCamera(); cam.position.z = 16; root.addChildNode(cam)
        let star = SCNNode(geometry:SCNSphere(radius:0.55))
        star.geometry?.firstMaterial?.emission.contents = UIColor.orange
        root.addChildNode(star)
        let probe = SCNNode(geometry:SCNSphere(radius:0.24))
        probe.geometry?.firstMaterial?.diffuse.contents = UIColor.cyan
        probe.name = "probe"; star.addChildNode(probe)
        star.runAction(.repeatForever(.rotateBy(x:0,y:0,z:2 * .pi,duration:16)))
        return v
    }
    func updateUIView(_ v:SCNView,context:Context) {
        v.scene?.rootNode.childNode(withName:"probe",recursively:true)?.position.x = Float(radius)
        v.scene?.isPaused = !rotate
    }
}
struct Professor:View {
    @EnvironmentObject var s:Store
    var body:some View {
        let l = s.log
        VStack(spacing:24) {
            Image(systemName:"sparkles").font(.largeTitle).foregroundStyle(l.color(1))
            Text(l.t("Der KI-Professor ist nicht verbunden. Es werden keine Fragen übertragen.","AI is offline. No questions are sent."))
            NavigationLink(l.t("Offline-Bibliothek durchsuchen","Search offline library")) { Library() }
        }.padding().frame(maxWidth:.infinity,maxHeight:.infinity).paper(l).navigationTitle("Science AI")
    }
}
struct Live:View {
    @EnvironmentObject var s:Store
    var body:some View {
        List {
            Section(s.log.t("Externe Quellen · Verfügbarkeit ungeprüft","External sources · availability unknown")) {
                Link("ISS · NASA",destination:URL(string:"https://www.nasa.gov/live/")!)
                Link("Nordlicht · NOAA",destination:URL(string:"https://www.swpc.noaa.gov/products/aurora-30-minute-forecast")!)
                Link("Sonne · NASA SDO",destination:URL(string:"https://sdo.gsfc.nasa.gov/data/")!)
                Link("Wetter · DWD",destination:URL(string:"https://www.dwd.de/")!)
            }.listRowBackground(s.log.color(2))
        }.paper(s.log).navigationTitle("Science Live")
    }
}
struct Tracker:View {
    @EnvironmentObject var s:Store
    let sites = [("CERN",46.23,6.055,"https://home.cern/"),("ESO · Paranal",-24.627,-70.404,"https://www.eso.org/public/teles-instr/paranal/"),("NASA · Kennedy Space Center",28.57,-80.65,"https://www.nasa.gov/kennedy/")]
    @State var index = 0
    var body:some View {
        VStack {
            Map {
                ForEach(sites.indices,id:\.self) { j in
                    let p = sites[j]
                    Annotation(p.0,coordinate:CLLocationCoordinate2D(latitude:p.1,longitude:p.2)) {
                        Button { index = j } label:{ Image(systemName:"scope").font(.title).padding(6).background(.black,in:Circle()) }
                    }
                }
            }
            Text(s.log.t("Statische Standorte · ungefähr","Static locations · approximate"))
            Link(sites[index].0+" ↗",destination:URL(string:sites[index].3)!).padding()
        }.paper(s.log).navigationTitle("Science Tracker")
    }
}
struct Story:Identifiable {
    let title:String, id:URL, date:String
}
final class Feed:NSObject,XMLParserDelegate {
    var stories = [Story](), fields = [String:String](), buffer = ""
    func parser(_ parser:XMLParser,didStartElement elementName:String,namespaceURI:String?,qualifiedName:String?,attributes attributeDict:[String:String]) {
        buffer = ""; if elementName == "item" { fields = [:] }
    }
    func parser(_ parser:XMLParser,foundCharacters string:String) { buffer += string }
    func parser(_ parser:XMLParser,foundCDATA CDATABlock:Data) { buffer += String(decoding:CDATABlock,as:UTF8.self) }
    func parser(_ parser:XMLParser,didEndElement elementName:String,namespaceURI:String?,qualifiedName:String?) {
        fields[elementName] = buffer.trimmingCharacters(in:.whitespacesAndNewlines)
        if elementName == "item", let url = URL(string:fields["link"] ?? ""),url.scheme == "https",let title = fields["title"],!stories.contains(where:{$0.id == url}) {
            stories.append(Story(title:title,id:url,date:fields["pubDate"] ?? ""))
        }
    }
}
struct News:View {
    @EnvironmentObject var s:Store
    @State var articles = [Story]()
    @State var failure = ""
    func refresh() async {
        do {
            let (data,response) = try await URLSession.shared.data(from:URL(string:"https://www.nasa.gov/feed/")!)
            let feed = Feed(), parser = XMLParser(data:data)
            parser.delegate = feed
            guard (response as? HTTPURLResponse)?.statusCode == 200,parser.parse(),!feed.stories.isEmpty else { throw URLError(.cannotParseResponse) }
            articles = feed.stories; failure = ""
        } catch { failure = error.localizedDescription }
    }
    var body:some View {
        List {
            if !failure.isEmpty { Text(failure) }
            else if articles.isEmpty { ProgressView() }
            ForEach(articles) { story in
                VStack(alignment:.leading,spacing:12) {
                    Link(story.title,destination:story.id)
                    Text("NASA · "+story.date).font(.caption)
                    HStack {
                        Button { s.read(story.title,language:"en-US") } label:{ Image(systemName:"speaker.wave.2") }
                        Spacer()
                        ShareLink(item:story.id)
                    }.buttonStyle(.borderless)
                }
            }.listRowBackground(s.log.color(2))
        }.paper(s.log).navigationTitle("Science News").task { await refresh() }.refreshable { await refresh() }
    }
}
