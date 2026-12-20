import AVFoundation
import MediaPlayer
import SwiftUI
import UserNotifications

final class Narrator: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
  private let synth = AVSpeechSynthesizer()
  private var active: AVSpeechUtterance?
  private var base = 0
  private var sleep: Timer?
  @Published var item: Lesson?
  @Published var paused = false
  @Published var deadline: Date?
  @Published var problem: String?
  override init() {
    super.init()
    synth.delegate = self
    let controls = MPRemoteCommandCenter.shared()
    controls.playCommand.addTarget { [weak self] _ in
      DispatchQueue.main.async { self?.resume() }
      return .success
    }
    controls.pauseCommand.addTarget { [weak self] _ in
      DispatchQueue.main.async { self?.pause() }
      return .success
    }
    controls.stopCommand.addTarget { [weak self] _ in
      DispatchQueue.main.async { self?.stop() }
      return .success
    }
  }
  func metadata() {
    guard let item else {
      MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
      return
    }
    MPNowPlayingInfoCenter.default().nowPlayingInfo = [
      MPMediaItemPropertyTitle: item.title, MPMediaItemPropertyArtist: "Science Academy",
      MPNowPlayingInfoPropertyPlaybackRate: paused ? 0.0 : 1.0,
    ]
  }
  func play(_ lesson: Lesson, rate: Double, reset: Bool = false) {
    stop()
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      problem = error.localizedDescription
      return
    }
    let text = lesson.body as NSString
    let offset = UserDefaults.standard.integer(forKey: "spoken." + lesson.id)
    base = !reset && offset >= 0 && offset < text.length ? offset : 0
    let u = AVSpeechUtterance(string: text.substring(from: base))
    u.voice = AVSpeechSynthesisVoice(language: "de-DE")
    u.rate = Float(rate)
    item = lesson
    paused = false
    active = u
    metadata()
    synth.speak(u)
  }
  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString range: NSRange,
    utterance: AVSpeechUtterance
  ) {
    guard utterance === active, let item else { return }
    UserDefaults.standard.set(base + range.location, forKey: "spoken." + item.id)
  }
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance)
  {
    guard utterance === active, let item else { return }
    UserDefaults.standard.removeObject(forKey: "spoken." + item.id)
    stop()
  }
  func pause() {
    if synth.pauseSpeaking(at: .immediate) {
      paused = true
      metadata()
    }
  }
  func resume() {
    if synth.continueSpeaking() {
      paused = false
      metadata()
    }
  }
  func stop() {
    guard active != nil else { return }
    active = nil
    item = nil
    synth.stopSpeaking(at: .immediate)
    paused = false
    metadata()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }
  func timer(_ minutes: Int) {
    sleep?.invalidate()
    deadline = nil
    if minutes > 0 {
      deadline = Date().addingTimeInterval(Double(minutes * 60))
      sleep = Timer.scheduledTimer(withTimeInterval: Double(minutes * 60), repeats: false) {
        [weak self] _ in
        self?.pause()
        self?.deadline = nil
      }
    }
  }
}
struct Listening: View {
  @EnvironmentObject var s: Store
  @EnvironmentObject var voice: Narrator
  @AppStorage("narrationSpeed") var speed = 0.48
  let i: Int
  var body: some View {
    let l = s.log
    List {
      Section {
        if let message = voice.problem { Text(message) }
        if let current = voice.item {
          Text(current.title).font(.headline)
          HStack(spacing: 32) {
            Button {
              voice.play(current, rate: speed, reset: true)
            } label: {
              Image(systemName: "backward.end.fill")
            }
            Button {
              if voice.paused { voice.resume() } else { voice.pause() }
            } label: {
              Image(systemName: voice.paused ? "play.fill" : "pause.fill")
            }
            Button {
              voice.stop()
            } label: {
              Image(systemName: "stop.fill")
            }
          }.buttonStyle(.borderless)
        }
        Text(l.t("Sprechtempo", "Speech rate"))
        Slider(value: $speed, in: 0.35...0.6).onChange(of: speed) { _, _ in
          if let item = voice.item, !voice.paused { voice.play(item, rate: speed) }
        }
        Menu("Sleep Timer") {
          ForEach([0, 5, 10, 15, 30, 60], id: \.self) { m in
            Button(m == 0 ? l.t("Aus", "Off") : "\(m) min") { voice.timer(m) }
          }
        }
        if let deadline = voice.deadline { Text(deadline, style: .timer) }
      }.listRowBackground(l.color(2))
      ForEach(catalog.filter { $0.subject == i }) { lesson in
        Button {
          s.voice.stopSpeaking(at: .immediate)
          voice.play(lesson, rate: speed)
        } label: {
          Label(lesson.title, systemImage: "headphones")
        }
      }.listRowBackground(l.color(2))
    }.paper(l)
  }
}
struct Reminder: View {
  @EnvironmentObject var s: Store
  @State var date = Date()
  @State var enabled = false
  let center = UNUserNotificationCenter.current()
  let key = "study.daily"
  var body: some View {
    let l = s.log
    DatePicker(l.t("Lernzeit", "Study time"), selection: $date, displayedComponents: .hourAndMinute)
    Button(enabled ? l.t("Zeit ändern", "Update time") : l.t("Täglich erinnern", "Remind daily")) {
      Task {
        do {
          guard try await center.requestAuthorization(options: [.alert, .sound]) else {
            s.warning = l.t("Mitteilungen in iOS erlauben.", "Allow notifications in iOS.")
            return
          }
          let content = UNMutableNotificationContent()
          content.title = "Science Academy"
          content.body = l.t(
            "Zeit für fünf Minuten Wissenschaft.", "Time for five minutes of science.")
          content.sound = .default
          let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.hour, .minute], from: date),
            repeats: true)
          try await center.add(
            UNNotificationRequest(identifier: key, content: content, trigger: trigger))
          enabled = true
        } catch { s.warning = error.localizedDescription }
      }
    }.task {
      let pending = await center.pendingNotificationRequests()
      if let trigger = pending.first(where: { $0.identifier == key })?.trigger
        as? UNCalendarNotificationTrigger
      {
        date = trigger.nextTriggerDate() ?? .now
        enabled = true
      }
    }
    if enabled {
      Button(l.t("Erinnerung deaktivieren", "Disable reminder")) {
        center.removePendingNotificationRequests(withIdentifiers: [key])
        enabled = false
      }
    }
  }
}
