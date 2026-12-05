import Combine
import RelativityPhysics
import SwiftUI

enum Workspace: Hashable {
  case explanation, atlas, foundations
  case studio(Perspective)
  case lab(Lab)
}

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
    WindowGroup("Relativity Lab") { LabWindow() }
      .windowToolbarStyle(.unified)
      .defaultSize(width: 1140, height: 830)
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
  @AppStorage("redshiftBody") private var redshiftBody = GravitationalClocks.Body.earth
  @AppStorage("redshiftHeight") private var redshiftHeight = 100.0
  @AppStorage("redshiftFromUpper") private var redshiftFromUpper = false
  @AppStorage("redshiftTiming") private var redshiftTiming = false
  @AppStorage("readerRedshiftBody") private var readerRedshiftBody = GravitationalClocks.Body.earth
  @AppStorage("readerRedshiftHeight") private var readerRedshiftHeight = -1.0
  @State private var immersiveRedshift =
    UserDefaults.standard.string(forKey: "recentExperiment") == "Gravitational redshift"
  @State private var redshiftFromReader = false
  @AppStorage("immersiveOrbitPreset") private var orbitPreset = OrbitPreset.mercury
  @AppStorage("immersiveOrbitCycle") private var orbitCycle = 0.0
  @AppStorage("immersiveOrbitCloseUp") private var orbitCloseUp = false
  @AppStorage("immersiveOrbitNewtonian") private var orbitNewtonian = true
  @AppStorage("readerOrbitPreset") private var readerOrbitPreset = OrbitPreset.mercury
  @AppStorage("readerOrbitCycles") private var readerOrbitCycles = -1
  @State private var immersiveMercury =
    UserDefaults.standard.string(forKey: "recentExperiment") == "Immersive Mercury"
  @State private var mercuryFromReader = false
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
  @State private var workspace: Workspace? = .lab(
    Lab(rawValue: UserDefaults.standard.string(forKey: "recentExperiment") ?? "") ?? .train)
  @State private var atlasTopic = AtlasTopic.equivalence
  @State private var topic = Origin.measurements
  @State private var playing = false
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  let tick = Timer.publish(every: 1 / 30, on: .main, in: .common).autoconnect()
  var body: some View {
    let state = Binding(get: { states[lab]! }, set: { states[lab] = $0 })
    NavigationSplitView {
      List(selection: $workspace) {
        Section("Reading") {
          sidebarRow("Explanation", icon: "text.book.closed", workspace: .explanation)
          sidebarRow("Origins and Derivations", icon: "book.pages", workspace: .foundations)
          sidebarRow("Explore concepts", icon: "map", workspace: .atlas)
        }
        Section("Field Equation Studio") {
          ForEach(Perspective.allCases, id: \.self) { item in
            sidebarRow(item.rawValue, icon: item.icon, workspace: .studio(item))
          }
        }
        Section("Immersive Experiments") {
          Button(action: openEclipse) { Label("Light bending", systemImage: "sun.horizon") }
          ForEach(Lab.allCases) { item in
            Button {
              openImmersive(item)
            } label: {
              Label(immersiveSidebarTitle(for: item), systemImage: item.icon)
            }
          }
        }.buttonStyle(.plain)
        Section("Guided Labs") {
          ForEach(Lab.allCases) { item in
            sidebarRow(item.rawValue, icon: item.icon, workspace: .lab(item))
          }
        }
      }
      .listStyle(.sidebar)
      .scrollContentBackground(immersiveVisible ? .hidden : .automatic)
      .navigationSplitViewColumnWidth(min: 225, ideal: 260, max: 320)
    } detail: {
      GeometryReader { viewport in
      ZStack {
        Group {
          if workspace == .explanation {
            VStack(spacing: 0) {
              ExplanationReader(measurement: readerImpact, jump: readerJump) {
                readingExperiment = true
                impact = readerImpact > 0 ? readerImpact : 1
                eclipse = true
              }
            }
          } else if workspace == .atlas {
            AtlasView(topic: $atlasTopic)
          } else if case .studio(let perspective) = workspace {
            VStack(spacing: 0) {
              ScrollView(.horizontal) {
                GlassSelection("Studio perspective", selection: Binding(
                  get: { perspective }, set: { workspace = .studio($0) }
                ), options: Perspective.allCases) { $0.rawValue }
                .padding(8)
              }.scrollIndicators(.hidden).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 660)
                .defaultScrollAnchor(.center)
              Studio(page: perspective)
            }
          } else if workspace == .foundations {
            OriginsReader(
              topic: $topic, measuredTrainSpeed: readerTrainSpeed,
              measuredCabinTime: readerCabinElapsed, measuredCabinFreeFall: readerCabinFreeFall,
              measuredRedshift: readerRedshiftHeight >= 0
                ? GravitationalClocks(body: readerRedshiftBody, height: readerRedshiftHeight)
                : nil,
              measuredOrbitPreset: readerOrbitPreset, measuredOrbitCycles: readerOrbitCycles
            ) { destination in
              openImmersive(destination, fromReader: true)
            }
          } else {
            ScrollView {
              VStack(alignment: .leading, spacing: 16) {
                GlassSelection("Workspace", selection: $mode, options: Mode.allCases) {
                  $0.rawValue
                }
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
                          state.wrappedValue.prediction == option ? labInk : nil
                        ).buttonStyle(.borderedProminent)
                      }
                      Button(state.wrappedValue.reveal ? "Hide explanation" : "Explain") {
                        state.wrappedValue.reveal.toggle()
                      }
                    }
                    if state.wrappedValue.reveal { Text(lab.explanation).foregroundStyle(labInk) }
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
                    Slider(
                      value: state.progress, in: 0...1, onEditingChanged: { _ in playing = false }
                    )
                    .accessibilityLabel("Experiment progress")
                  }
                }
              }.padding(28).frame(maxWidth: 1050, alignment: .leading).frame(maxWidth: .infinity)
            }.background(Color(nsColor: .windowBackgroundColor))
          }
        }
        .opacity(overlayVisible ? 0 : 1)
        .allowsHitTesting(!overlayVisible)
        .accessibilityHidden(overlayVisible)
        Group {
          if eclipse {
            EclipseView(impact: $impact, geometry: $geometry, fromReader: readingExperiment) {
              if !readingExperiment { gallery = true }
              closeImmersive()
            }
          } else if immersiveTrain {
            ImmersiveTrain(
              speed: $trainSpeed, platformTime: $trainTime, trainFrame: $movingFrame,
              spacetime: $trainSpacetime, fromReader: trainFromReader
            ) {
              if !trainFromReader { gallery = true }
              closeImmersive()
            }
          } else if immersiveCabin {
            ImmersiveCabin(
              freeFall: $cabinFreeFall, elapsed: $cabinElapsed, geometry: $cabinGeometry,
              fromReader: cabinFromReader
            ) {
              if !cabinFromReader { gallery = true }
              closeImmersive()
            }
          } else if immersiveRedshift {
            ImmersiveRedshift(
              bodyModel: $redshiftBody, height: $redshiftHeight, fromUpper: $redshiftFromUpper,
              timing: $redshiftTiming, fromReader: redshiftFromReader
            ) {
              if !redshiftFromReader { gallery = true }
              closeImmersive()
            }
          } else if immersiveMercury {
            ImmersiveMercury(
              preset: $orbitPreset, cycle: $orbitCycle, closeUp: $orbitCloseUp,
              newtonian: $orbitNewtonian, fromReader: mercuryFromReader
            ) {
              if !mercuryFromReader { gallery = true }
              closeImmersive()
            }
          }
        }

        if gallery {
          ExperimentGallery(
            close: { gallery = false }, openEclipse: openEclipse,
            openExperiment: { openImmersive($0) },
            openWorkspace: {
              workspace = $0
              gallery = false
            })
        }
      }
      .frame(width: viewport.size.width, height: viewport.size.height)
      }
    }
    .toolbarBackground(immersiveVisible ? .hidden : .automatic, for: .windowToolbar)
    .toolbar {
      ToolbarItem(placement: .principal) {
        if !gallery {
          if eclipse {
            GlassSelection("Perspective", selection: $geometry, options: [false, true]) { $0 ? "Geometry" : "Observe" }
          } else if immersiveTrain {
            GlassSelection("Display", selection: $trainSpacetime, options: [false, true]) { $0 ? "Spacetime" : "Scene" }
          } else if immersiveCabin {
            GlassSelection("Display", selection: $cabinGeometry, options: [false, true]) { $0 ? "Geometry" : "Cabin" }
          } else if immersiveRedshift {
            GlassSelection("Display", selection: $redshiftTiming, options: [false, true]) { $0 ? "Pulse timing" : "Scene" }
          } else if immersiveMercury {
            GlassSelection("Display", selection: $orbitCloseUp, options: [false, true]) { $0 ? "Perihelion" : "Orbit" }
          }
        }
      }
      ToolbarItemGroup(placement: .primaryAction) {
        if workspace == .explanation && !overlayVisible {
          Button {
            readerJump += 1
          } label: {
            Label("Light-bending figure", systemImage: "sun.horizon")
          }
        }
        Button {
          if gallery { gallery = false } else { openGallery() }
        } label: {
          Label(
            gallery ? "Close gallery" : "Experiment Gallery",
            systemImage: gallery ? "xmark" : "square.grid.2x2")
        }
      }
    }
    .frame(minWidth: 890, minHeight: 620)
    .onChange(of: workspace) { _, value in
      guard value != nil else { return }
      closeImmersive()
      gallery = false
      playing = false
      if case .lab(let selected) = value {
        lab = selected
        recent = selected.rawValue
      }
    }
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
  private var immersiveVisible: Bool { !gallery && (eclipse || immersiveTrain || immersiveCabin || immersiveRedshift || immersiveMercury) }

  private var overlayVisible: Bool {
    eclipse || immersiveTrain || immersiveCabin || immersiveRedshift || immersiveMercury || gallery
  }

  private func sidebarRow(_ title: String, icon: String, workspace destination: Workspace)
    -> some View
  {
    Button {
      closeImmersive()
      gallery = false
      workspace = destination
    } label: {
      Label(title, systemImage: icon)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }.buttonStyle(.plain).tag(destination)
  }

  private func immersiveSidebarTitle(for item: Lab) -> String {
    switch item {
    case .train: "Immersive train"
    case .orbit: "Immersive Mercury"
    default: galleryTitle(for: item)
    }
  }

  private func closeImmersive() {
    if readingExperiment { readerImpact = impact }
    if trainFromReader { readerTrainSpeed = trainSpeed }
    if cabinFromReader {
      readerCabinElapsed = cabinElapsed
      readerCabinFreeFall = cabinFreeFall
    }
    if redshiftFromReader {
      readerRedshiftBody = redshiftBody
      readerRedshiftHeight = redshiftHeight
    }
    if mercuryFromReader {
      readerOrbitPreset = orbitPreset
      readerOrbitCycles = Int(orbitCycle)
    }
    readingExperiment = false
    trainFromReader = false
    cabinFromReader = false
    redshiftFromReader = false
    mercuryFromReader = false
    eclipse = false
    immersiveTrain = false
    immersiveCabin = false
    immersiveRedshift = false
    immersiveMercury = false
  }

  private func openGallery() {
    closeImmersive()
    playing = false
    gallery = true
  }

  private func openTrain(fromReader: Bool = false) {
    closeImmersive()
    playing = false
    gallery = false
    trainFromReader = fromReader
    if !fromReader { recent = "Immersive train" }
    immersiveTrain = true
  }

  private func openCabin(fromReader: Bool = false) {
    closeImmersive()
    playing = false
    gallery = false
    cabinFromReader = fromReader
    if !fromReader { recent = "Falling cabin" }
    immersiveCabin = true
  }

  private func openRedshift(fromReader: Bool = false) {
    closeImmersive()
    playing = false
    gallery = false
    redshiftFromReader = fromReader
    if !fromReader { recent = "Gravitational redshift" }
    immersiveRedshift = true
  }

  private func openImmersive(_ experiment: Lab, fromReader: Bool = false) {
    switch experiment {
    case .train: openTrain(fromReader: fromReader)
    case .cloud: openCabin(fromReader: fromReader)
    case .clocks: openRedshift(fromReader: fromReader)
    case .orbit: openMercury(fromReader: fromReader)
    }
  }

  private func openMercury(fromReader: Bool = false) {
    closeImmersive()
    playing = false
    gallery = false
    mercuryFromReader = fromReader
    if !fromReader { recent = "Immersive Mercury" }
    immersiveMercury = true
  }

  private func openEclipse() {
    closeImmersive()
    playing = false
    gallery = false
    readingExperiment = false
    recent = "Light bending"
    eclipse = true
  }
}
