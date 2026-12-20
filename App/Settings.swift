import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

struct Backup: FileDocument {
  static var readableContentTypes: [UTType] { [.json] }
  let bytes: Data
  init(_ l: ProgressLog) { bytes = (try? JSONEncoder().encode(l)) ?? Data() }
  init(configuration: ReadConfiguration) throws {
    bytes = configuration.file.regularFileContents ?? Data()
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: bytes)
  }
}
struct Settings: View {
  @EnvironmentObject var s: Store
  @State var importing = false
  @State var exporting = false
  @State var pending: ProgressLog?
  var body: some View {
    let l = s.log
    MenuPage(
      name: l.t("Optionen", "Options"),
      labels: [
        "Design", l.t("Sprache", "Language"), l.t("Datensicherung", "Backup"),
        l.t("Lernziele & Streak", "Goals & streak"), l.t("Datenschutz", "Privacy"),
        l.t("Benachrichtigungen", "Notifications"),
        l.t("Offline-Inhalte", "Offline content"),
      ]
    ) { i in
      if i == 0 {
        Design()
      } else {
        List {
          Section {
            switch i {
            case 1:
              Picker(l.t("Sprache", "Language"), selection: $s.log.english) {
                Text("Deutsch").tag(false)
                Text("English").tag(true)
              }
              Text("Learning texts are currently in German.")
            case 2:
              Button(l.t("Exportieren", "Export")) { exporting = true }
              Button(l.t("Importieren", "Import")) { importing = true }
              Text(
                l.t(
                  "Die JSON-Datei enthält auch Verlauf und eigene Bilder. Bitte sicher aufbewahren.",
                  "JSON includes chat history and your images. Store it securely."))
            case 3:
              Stepper("\(l.goal) min", value: $s.log.goal, in: 5...180, step: 5)
              Text(
                l.t(
                  "5 aktive Minuten pro Tag für den Streak. Nach 15 Sekunden ohne Berührung pausiert die Lektionszeit.",
                  "5 active minutes per day. Lesson time pauses after 15 seconds without touch."))
            case 5: Reminder()
            case 4:
              Text(
                l.t(
                  "Fortschritt und Bilder bleiben lokal. Karten, Nachrichten und externe Links verbinden dich mit Drittanbietern.",
                  "Progress and photos stay local. Maps, news and links contact third parties."))
            default:
              Text(
                "\(catalog.count) "
                  + l.t(
                    "Lektionen sind in der App enthalten. Quellenlinks benötigen Internet.",
                    "lessons are bundled. Source links require internet."))
            }
          }.listRowBackground(l.color(2))
        }.paper(l)
          .fileExporter(
            isPresented: $exporting, document: exporting ? Backup(l) : nil, contentType: .json,
            defaultFilename: "ScienceAcademy"
          ) { r in
            if case .failure(let e) = r { s.warning = e.localizedDescription }
          }
          .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
              let url = try result.get()
              let access = url.startAccessingSecurityScopedResource()
              defer { if access { url.stopAccessingSecurityScopedResource() } }
              pending = try ProgressLog.restore(Data(contentsOf: url))
            } catch { s.warning = error.localizedDescription }
          }
          .confirmationDialog(
            l.t("Lokale Daten ersetzen?", "Replace local data?"),
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
            titleVisibility: .visible
          ) {
            Button(l.t("Ersetzen", "Replace"), role: .destructive) {
              if let p = pending { s.log = p }
            }
          }
      }
    }
  }
}
struct Design: View {
  @EnvironmentObject var s: Store
  @State var index = 0
  @State var photo: PhotosPickerItem?
  var body: some View {
    let l = s.log
    MenuPage(
      name: "Design",
      labels: l.english
        ? [
          "Animations", "App theme", "Banner images", "Banner brightness", "Banner order",
          "Font size", "Restore default theme", "Widget design",
        ]
        : [
          "Animationen", "App-Design", "Banner gestalten", "Bannerhelligkeit", "Bannerreihenfolge",
          "Schrift & Schriftgröße", "Standarddesign wiederherstellen", "Widget gestalten",
        ]
    ) { i in
      List {
        Section {
          switch i {
          case 0: Toggle(l.t("Animationen", "Animations"), isOn: $s.log.motion)
          case 1, 7:
            if i == 7 {
              Summary(log: l, expanded: true).padding().background(
                l.color(0, palette: l.widgetTheme), in: RoundedRectangle(cornerRadius: 16))
            }
            ForEach(
              ordered(palettes.map { $0.dropLast(3).joined(separator: " ") }, english: l.english),
              id: \.self
            ) { j in
              Button {
                if i == 1 {
                  s.log.theme = j
                } else {
                  s.log.widgetTheme = j
                  WidgetCenter.shared.reloadAllTimelines()
                }
              } label: {
                HStack {
                  Circle().fill(l.color(2, palette: j)).frame(width: 26)
                  Text(palettes[j].dropLast(3).joined(separator: " "))
                  Spacer()
                  if (i == 1 ? l.theme : l.widgetTheme) == j { Image(systemName: "checkmark") }
                }.padding().foregroundStyle(l.color(1, palette: j)).background(
                  l.color(0, palette: j), in: RoundedRectangle(cornerRadius: 12))
              }
            }
          case 2, 3:
            Picker("Banner", selection: $index) {
              ForEach(ordered(l.titles, english: l.english), id: \.self) { j in
                Text(l.titles[j]).tag(j)
              }
            }
            Banner(i: index, l: l)
            if i == 3 {
              Slider(
                value: Binding(
                  get: { l.shades?[index] ?? l.brightness },
                  set: { value in
                    var values = l.shades ?? [:]
                    values[index] = value
                    s.log.shades = values
                  }), in: -0.4...0.4)
            } else {
              Toggle(
                l.t("Täglicher Wechsel", "Daily rotation"),
                isOn: Binding(get: { l.daily ?? false }, set: { s.log.daily = $0 }))
              Picker(
                l.t("Motiv", "Image"),
                selection: Binding(
                  get: { l.choices?[index] ?? 0 },
                  set: { value in
                    var values = l.choices ?? [:]
                    values[index] = value
                    s.log.choices = values
                    s.log.photos[index] = nil
                  })
              ) { ForEach(0..<4, id: \.self) { j in Text(String(j + 1)).tag(j) } }.pickerStyle(
                .segmented)
              PhotosPicker(selection: $photo, matching: .images) {
                Text(l.t("Foto wählen", "Choose photo"))
              }
              .onChange(of: photo) { _, choice in
                let target = index
                Task {
                  guard let data = try? await choice?.loadTransferable(type: Data.self),
                    let image = UIImage(data: data),
                    let small = await image.byPreparingThumbnail(
                      ofSize: CGSize(width: 1200, height: 1200))
                  else { return }
                  s.log.photos[target] = small.jpegData(compressionQuality: 0.82)
                }
              }
              Button(l.t("Original", "Restore")) {
                s.log.photos[index] = nil
                s.log.choices?[index] = 0
                s.log.shades?[index] = nil
              }
            }
          case 4:
            ForEach(l.order, id: \.self) { j in Text(l.titles[j]) }.onMove { a, b in
              s.log.order.move(fromOffsets: a, toOffset: b)
            }
          case 5: Stepper("Aa · \(Int(l.scale)) pt", value: $s.log.scale, in: 14...26)
          default:
            Button("Cosmic Blue") {
              s.log.theme = 0
              s.log.brightness = 0
              s.log.shades = nil
              s.log.scale = 17
              s.log.motion = true
            }
          }
        }.listRowBackground(l.color(2))
      }.paper(l)
    }
  }
}
