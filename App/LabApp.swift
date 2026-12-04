import Combine
import RelativityPhysics
import SwiftUI

enum Mode: String, CaseIterable {
  case guide = "Guided"
  case sandbox = "Sandbox"
  case reader = "Reader"
}
struct Settings: Codable, Equatable {
  var progress = 0.0, beta = 0.5, radius = 7000.0, height = 100.0
  var trainFrame = false, compact = false, reverse = false, overlay = true
  var prediction = "", reveal = false
}
let amber = Color(red: 1, green: 0.74, blue: 0.42)
let aqua = Color(red: 0.40, green: 0.87, blue: 0.85)
func number(_ n: Double, _ digits: Int = 2) -> String {
  n.formatted(.number.precision(.fractionLength(digits)))
}
@main struct LabApp: App {
  var body: some Scene {
    WindowGroup("Relativity Lab") { LabWindow() }.defaultSize(width: 1140, height: 830)
  }
}
struct LabWindow: View {
  @AppStorage("eclipseImpact") private var impact = 1.0
  @AppStorage("eclipseGeometry") private var geometry = false
  @AppStorage("readerImpact") private var readerImpact = 0.0
  @AppStorage("recentExperiment") private var recent = "Light bending"
  @State private var eclipse =
    (UserDefaults.standard.string(forKey: "recentExperiment") ?? "Light bending") == "Light bending"
  @AppStorage("immersiveTrainSpeed") private var trainSpeed = 0.6
  @AppStorage("immersiveTrainTime") private var trainTime = -1.5
  @AppStorage("immersiveTrainFrame") private var movingFrame = false
  @AppStorage("immersiveTrainSpacetime") private var trainSpacetime = false
  @AppStorage("readerTrainSpeed") private var readerTrainSpeed = -1.0
  @State private var immersiveTrain =
    UserDefaults.standard.string(forKey: "recentExperiment") == "Immersive train"
  @State private var trainFromReader = false
  @AppStorage("cabinFreeFall") private var cabinFreeFall = false
  @AppStorage("cabinElapsed") private var cabinElapsed = 0.0
  @AppStorage("cabinGeometry") private var cabinGeometry = false
  @AppStorage("readerCabinElapsed") private var readerCabinElapsed = -1.0
  @AppStorage("readerCabinFreeFall") private var readerCabinFreeFall = false
  @State private var immersiveCabin =
    UserDefaults.standard.string(forKey: "recentExperiment") == "Falling cabin"
  @State private var cabinFromReader = false
  @State private var gallery = false
  @State private var readingExperiment = false
  @State private var readerJump = 0
  @State private var lab =
    Lab(rawValue: UserDefaults.standard.string(forKey: "recentExperiment") ?? "") ?? .train
  @State private var mode: Mode = .guide
  @State private var states: [Lab: Settings] = {
    let data = UserDefaults.standard.data(forKey: "labSettings") ?? Data()
    let saved = (try? JSONDecoder().decode([String: Settings].self, from: data)) ?? [:]
    return Dictionary(
      uniqueKeysWithValues: Lab.allCases.map { ($0, saved[$0.rawValue] ?? Settings()) })
  }()
  @State private var explanation = false
  @State private var atlas = false
  @State private var atlasTopic = AtlasTopic.equivalence
  @State private var perspective: Perspective?
  @State private var origins = false
  @State private var topic = Origin.measurements
  @State private var playing = false
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  let tick = Timer.publish(every: 1 / 30, on: .main, in: .common).autoconnect()
  var body: some View {
    let state = Binding(get: { states[lab]! }, set: { states[lab] = $0 })
    NavigationSplitView {
      List {
        Section("Reading") {
          Button {
            playing = false
            origins = false
            perspective = nil
            atlas = false
            explanation = true
          } label: {
            Label("Explanation", systemImage: "text.book.closed")
          }.buttonStyle(.plain).foregroundStyle(explanation ? aqua : .primary)
        }
        Section("Concept Atlas") {
          Button {
            explanation = false
            playing = false
            origins = false
            perspective = nil
            atlas = true
          } label: {
            Label("Explore concepts", systemImage: "map")
          }.buttonStyle(.plain).foregroundStyle(atlas ? aqua : .primary)
        }
        Section("Foundations") {
          Button {
            explanation = false
            atlas = false
            perspective = nil
            origins = true
            playing = false
          } label: {
            Label("Origins and Derivations", systemImage: "book.pages")
          }.buttonStyle(.plain).foregroundStyle(origins ? aqua : .primary)
        }
        Section("Field Equation Studio") {
          ForEach(Perspective.allCases, id: \.self) { item in
            Button {
              explanation = false
              playing = false
              origins = false
              atlas = false
              perspective = item
            } label: {
              Label(item.rawValue, systemImage: item.icon)
            }.buttonStyle(.plain).foregroundStyle(perspective == item ? aqua : .primary)
          }
        }
        Section("Experiments") {
          Button("Light bending") { openEclipse() }
          Button("Immersive train") { openTrain() }
          Button("The Falling Cabin") { openCabin() }

          ForEach(Lab.allCases) { item in
            Button {
              explanation = false
              atlas = false
              perspective = nil
              origins = false
              recent = item.rawValue
              lab = item
              playing = false
            } label: {
              Label(item.rawValue, systemImage: item.icon).frame(
                maxWidth: .infinity, alignment: .leading
              ).padding(.vertical, 7)
            }.buttonStyle(.plain).foregroundStyle(
              !explanation && !atlas && perspective == nil && !origins && item == lab
                ? aqua : .primary)
          }
        }
      }.navigationSplitViewColumnWidth(min: 210, ideal: 230)
    } detail: {
      if explanation {
        VStack(spacing: 0) {
          HStack {
            Button("Light-bending figure") { readerJump += 1 }
            Spacer()
          }.padding(.horizontal, 18).padding(.vertical, 8)
          Divider()
          ExplanationReader(measurement: readerImpact, jump: readerJump) {
            readingExperiment = true
            impact = readerImpact > 0 ? readerImpact : 1
            eclipse = true
          }
        }
      } else if atlas {
        AtlasView(topic: $atlasTopic)
      } else if let perspective {
        Studio(page: perspective)
      } else if origins {
        OriginsReader(
          topic: $topic, measuredTrainSpeed: readerTrainSpeed,
          measuredCabinTime: readerCabinElapsed, measuredCabinFreeFall: readerCabinFreeFall
        ) { destination in
          if destination == .train {
            openTrain(fromReader: true)
          } else if destination == .cloud {
            openCabin(fromReader: true)
          } else {
            lab = destination
            mode = .sandbox
            origins = false
          }
        }
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            Picker("Workspace", selection: $mode) {
              ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
            }.pickerStyle(.segmented).labelsHidden().frame(width: 280)
            Text(mode == .reader ? lab.chapter : lab.rawValue).font(
              .system(size: 32, weight: .medium, design: .serif))
            if mode == .reader {
              Text(lab.reading).font(.title3).lineSpacing(6)
              Text(lab.equation).font(.body.monospaced()).lineSpacing(5).padding().background(
                .quaternary, in: RoundedRectangle(cornerRadius: 10))
              Text(lab.source).foregroundStyle(.secondary)
              Button("Explore this experiment") { mode = .sandbox }
            } else {
              if mode == .guide {
                Text(lab.question)
                HStack {
                  ForEach(lab.choices, id: \.self) { option in
                    Button(option) { state.wrappedValue.prediction = option }.tint(
                      state.wrappedValue.prediction == option ? aqua : nil
                    ).buttonStyle(.borderedProminent)
                  }
                  Button(state.wrappedValue.reveal ? "Hide explanation" : "Explain") {
                    state.wrappedValue.reveal.toggle()
                  }
                }
                if state.wrappedValue.reveal { Text(lab.explanation).foregroundStyle(aqua) }
              }
              Instrument(lab: lab, s: state)
              HStack {
                Button(playing ? "Pause" : "Play") {
                  if state.wrappedValue.progress >= 1 { state.wrappedValue.progress = 0 }
                  playing.toggle()
                }.keyboardShortcut(.space, modifiers: []).disabled(reduceMotion)
                Button("Step") {
                  playing = false
                  state.wrappedValue.progress = min(
                    1, state.wrappedValue.progress + (lab == .orbit ? 0.125 : 0.025))
                }.keyboardShortcut(.rightArrow, modifiers: [])
                Button("Replay") {
                  state.wrappedValue.progress = 0
                  playing = !reduceMotion
                }
                Slider(value: state.progress, in: 0...1, onEditingChanged: { _ in playing = false })
                  .accessibilityLabel("Experiment progress")
              }
            }
          }.padding(28).frame(maxWidth: 1050, alignment: .leading)
        }.background(Color(red: 0.064, green: 0.085, blue: 0.11))
      }
    }
    .allowsHitTesting(!eclipse && !immersiveTrain && !immersiveCabin && !gallery)
    .accessibilityHidden(eclipse || immersiveTrain || immersiveCabin || gallery)
    .overlay {
      if eclipse {
        EclipseView(impact: $impact, geometry: $geometry, fromReader: readingExperiment) {
          if readingExperiment {
            readerImpact = impact
            readingExperiment = false
          } else {
            gallery = true
          }
          eclipse = false
        }
      } else if immersiveTrain {
        ImmersiveTrain(
          speed: $trainSpeed, platformTime: $trainTime, trainFrame: $movingFrame,
          spacetime: $trainSpacetime, fromReader: trainFromReader
        ) {
          if trainFromReader {
            readerTrainSpeed = trainSpeed
            trainFromReader = false
          } else {
            gallery = true
          }
          immersiveTrain = false
        }
      } else if immersiveCabin {
        ImmersiveCabin(
          freeFall: $cabinFreeFall, elapsed: $cabinElapsed, geometry: $cabinGeometry,
          fromReader: cabinFromReader
        ) {
          if cabinFromReader {
            readerCabinElapsed = cabinElapsed
            readerCabinFreeFall = cabinFreeFall
            cabinFromReader = false
          } else {
            gallery = true
          }
          immersiveCabin = false
        }
      } else if gallery {
        VStack(alignment: .leading, spacing: 18) {
          Text("All experiments").font(.system(.largeTitle, design: .serif))
          Button {
            openEclipse()
          } label: {
            HStack {
              if let artwork = EclipseArtwork.image {
                artwork.resizable().scaledToFill().frame(width: 180, height: 92).clipped()
              }
              Text("Light bending").font(.title2)
              Spacer()
              Image(systemName: "arrow.right")
            }.padding(8)
          }.buttonStyle(.bordered)
          LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(Lab.allCases) { item in
              Button {
                if item == .train {
                  openTrain()
                } else if item == .cloud {
                  openCabin()
                } else {
                  clearSections()
                  lab = item
                  recent = item.rawValue
                  gallery = false
                }
              } label: {
                HStack(spacing: 12) {
                  if item == .cloud, let artwork = CabinArtwork.image {
                    artwork.resizable().scaledToFill().frame(width: 88, height: 52).clipped()
                  } else if item == .train, let artwork = TrainArtwork.image {
                    artwork.resizable().scaledToFill().frame(width: 88, height: 52).clipped()
                  }
                  Label(
                    item == .cloud ? "The Falling Cabin" : item.rawValue, systemImage: item.icon)
                }.frame(maxWidth: .infinity, minHeight: 68)
              }.buttonStyle(.bordered)
            }
          }
          Divider()
          HStack {
            Button("Explanation") {
              clearSections()
              explanation = true
              gallery = false
            }
            Button("Explore concepts") {
              clearSections()
              atlas = true
              gallery = false
            }
            Button("Origins and Derivations") {
              clearSections()
              origins = true
              gallery = false
            }
            Button("Field Equation Studio") {
              clearSections()
              perspective = .intuition
              gallery = false
            }
          }
        }.padding(40).frame(maxWidth: .infinity, maxHeight: .infinity).background(
          Color(red: 0.055, green: 0.075, blue: 0.09))
      }
    }.preferredColorScheme(.dark).frame(minWidth: 890, minHeight: 620)
    .onDisappear { saveSettings() }
    .onReceive(
      NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)
    ) { _ in saveSettings() }
    .onChange(of: playing) { if !playing { saveSettings() } }
    .onChange(of: states) { if !playing { saveSettings() } }
    .onChange(of: mode) { playing = false }.onChange(of: reduceMotion) { playing = false }
    .onReceive(tick) { _ in
      guard playing else { return }
      states[lab]!.progress = min(1, states[lab]!.progress + 1 / 360)
      if states[lab]!.progress >= 1 { playing = false }
    }
  }
  private func saveSettings() {
    let values = Dictionary(uniqueKeysWithValues: states.map { ($0.key.rawValue, $0.value) })
    if let data = try? JSONEncoder().encode(values) {
      UserDefaults.standard.set(data, forKey: "labSettings")
    }
  }
  private func clearSections() {
    explanation = false
    atlas = false
    origins = false
    perspective = nil
    playing = false
  }
  private func openTrain(fromReader: Bool = false) {
    playing = false
    gallery = false
    trainFromReader = fromReader
    if !fromReader { recent = "Immersive train" }
    immersiveTrain = true
  }

  private func openCabin(fromReader: Bool = false) {
    playing = false
    gallery = false
    cabinFromReader = fromReader
    if !fromReader { recent = "Falling cabin" }
    immersiveCabin = true
  }

  private func openEclipse() {
    playing = false
    gallery = false
    readingExperiment = false
    recent = "Light bending"
    eclipse = true
  }
}
