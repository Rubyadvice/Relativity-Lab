import RelativityPhysics
import SwiftUI

#if os(macOS)
  import AppKit
#endif

enum Workspace: Hashable {
  case home, explanation, atlas, foundations, eclipse
  case immersive(Lab)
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
  #if os(macOS)
    @NSApplicationDelegateAdaptor(LabAppDelegate.self) private var appDelegate
  #endif

  var body: some Scene {
    WindowGroup("Relativity Lab") { LabWindow() }
    #if os(macOS)
      .windowToolbarStyle(.unified)
      .defaultSize(width: 1140, height: 830)
    #endif
  }
}

#if os(macOS)
  private final class LabAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
      guard let application = notification.object as? NSApplication,
        let iconFile = Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String,
        let iconURL = Bundle.main.url(forResource: iconFile, withExtension: nil),
        let icon = NSImage(contentsOf: iconURL)
      else { return }

      application.applicationIconImage = icon
    }
  }
#endif

struct LabWindow: View {
  private enum ActiveImmersive: Hashable, Identifiable {
    case eclipse
    case lab(Lab)

    var id: Self { self }
  }

  #if os(iOS)
    private enum AppTab: Hashable {
      case experiments, read, studio, atlas
    }

    private enum ReadingPane: String, CaseIterable {
      case explanation = "Explanation"
      case origins = "Origins"
    }
  #endif

  @AppStorage("eclipseImpact") private var impact = 1.0
  @AppStorage("eclipseGeometry") private var geometry = false
  @AppStorage("readerImpact") private var readerImpact = 0.0
  @AppStorage("recentExperiment") private var recent = Lab.train.rawValue
  @AppStorage("immersiveTrainSpeed") private var trainSpeed = 0.6
  @AppStorage("immersiveTrainTime") private var trainTime = -1.5
  @AppStorage("immersiveTrainFrame") private var movingFrame = false
  @AppStorage("immersiveTrainSpacetime") private var trainSpacetime = false
  @AppStorage("readerTrainSpeed") private var readerTrainSpeed = -1.0
  @AppStorage("cabinFreeFall") private var cabinFreeFall = false
  @AppStorage("cabinElapsed") private var cabinElapsed = 0.0
  @AppStorage("cabinGeometry") private var cabinGeometry = false
  @AppStorage("readerCabinElapsed") private var readerCabinElapsed = -1.0
  @AppStorage("readerCabinFreeFall") private var readerCabinFreeFall = false
  @AppStorage("redshiftBody") private var redshiftBody = GravitationalClocks.Body.earth
  @AppStorage("redshiftHeight") private var redshiftHeight = 100.0
  @AppStorage("redshiftFromUpper") private var redshiftFromUpper = false
  @AppStorage("redshiftTiming") private var redshiftTiming = false
  @AppStorage("readerRedshiftBody") private var readerRedshiftBody = GravitationalClocks.Body.earth
  @AppStorage("readerRedshiftHeight") private var readerRedshiftHeight = -1.0
  @AppStorage("immersiveOrbitPreset") private var orbitPreset = OrbitPreset.mercury
  @AppStorage("immersiveOrbitCycle") private var orbitCycle = 0.0
  @AppStorage("immersiveOrbitCloseUp") private var orbitCloseUp = false
  @AppStorage("immersiveOrbitNewtonian") private var orbitNewtonian = true
  @AppStorage("readerOrbitPreset") private var readerOrbitPreset = OrbitPreset.mercury
  @AppStorage("readerOrbitCycles") private var readerOrbitCycles = -1
  @State private var activeImmersive: ActiveImmersive?
  @State private var immersiveFromReader = false
  @State private var gallery = false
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
  @State private var workspace: Workspace? = .home
  @State private var combined = false
  @State private var atlasTopic = AtlasTopic.equivalence
  @State private var topic = Origin.measurements
  @State private var playing = false
  #if os(iOS)
    @State private var selectedTab: AppTab = .experiments
    @State private var readingPane: ReadingPane = .explanation
    @State private var studioPerspective: Perspective = .intuition
    @State private var guidedLabPath: [Lab] = []
  #endif
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  @Environment(\.scenePhase) private var scenePhase
  var body: some View {
    #if os(macOS)
      macBody
    #else
      iosBody
    #endif
  }

  #if os(iOS)
    private var iosBody: some View {
      TabView(selection: $selectedTab) {
        Tab("Experiments", systemImage: "sparkles", value: AppTab.experiments) {
          NavigationStack(path: $guidedLabPath) {
            ExperimentGallery(
              openEclipse: openEclipse,
              openExperiment: { openImmersive($0) },
              openWorkspace: navigateIOS,
              showModuleShortcuts: false
            )
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Lab.self) { selected in
              guidedLabView(for: selected)
                .navigationTitle(selected.rawValue)
                .navigationBarTitleDisplayMode(.inline)
                .onAppear {
                  lab = selected
                  recent = selected.rawValue
                }
                .onDisappear { playing = false }
            }
          }
        }

        Tab("Read", systemImage: "book", value: AppTab.read) {
          NavigationStack {
            VStack(spacing: 0) {
              GlassSelection("Reading section", selection: $readingPane, options: ReadingPane.allCases) {
                $0.rawValue
              }
              .padding(.horizontal, 16)
              .padding(.vertical, 8)
              if readingPane == .explanation {
                ExplanationReader(measurement: readerImpact, jump: readerJump) {
                  impact = readerImpact > 0 ? readerImpact : 1
                  openImmersive(.eclipse, fromReader: true)
                }
              } else {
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
              }
            }
            .navigationTitle("Read")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
              if readingPane == .explanation {
                ToolbarItem(placement: .primaryAction) {
                  Button {
                    readerJump += 1
                  } label: {
                    Label("Light-bending figure", systemImage: "sun.horizon")
                  }
                }
              }
            }
          }
        }

        Tab("Studio", systemImage: "function", value: AppTab.studio) {
          NavigationStack {
            VStack(spacing: 0) {
              ScrollView(.horizontal) {
                GlassSelection(
                  "Studio perspective", selection: $studioPerspective, options: Perspective.allCases
                ) { $0.rawValue }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
              }.scrollIndicators(.hidden).fixedSize(horizontal: false, vertical: true)
              Studio(page: studioPerspective)
            }
            .navigationTitle("Field Equation Studio")
            .navigationBarTitleDisplayMode(.inline)
          }
        }

        Tab("Atlas", systemImage: "map", value: AppTab.atlas) {
          NavigationStack {
            AtlasView(topic: $atlasTopic)
              .navigationTitle("Explore concepts")
              .navigationBarTitleDisplayMode(.inline)
          }
        }
      }
      .tabViewStyle(.sidebarAdaptable)
      .fullScreenCover(
        item: $activeImmersive,
        onDismiss: { closeImmersive() }
      ) { current in
        VStack(spacing: 0) {
          HStack(spacing: 12) {
            Button {
              closeImmersive()
            } label: {
              Label(immersiveFromReader ? "Back" : "Close", systemImage: "xmark")
                .labelStyle(.iconOnly)
            }
            .glassNavigationButton()
            Spacer(minLength: 4)
            immersiveModeSelector(for: current)
            Spacer(minLength: 4)
          }
          .padding(.horizontal, 14)
          .padding(.vertical, 8)
          .background(.ultraThinMaterial)
          immersiveView(for: current)
        }
        .background(Color(red: 0.022, green: 0.032, blue: 0.047).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
      }
      .onChange(of: scenePhase) { _, phase in if phase != .active { saveSettings() } }
      .onChange(of: playing) { if !playing { saveSettings() } }
      .task(id: states) {
        guard !playing else { return }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        saveSettings()
      }
      .onChange(of: mode) { playing = false }
      .onChange(of: reduceMotion) { playing = false }
      .playbackLoop(active: playing) { dt in
        var current = states[lab, default: Settings()]
        current.progress = min(1, current.progress + dt / 12)
        states[lab] = current
        if current.progress >= 1 { playing = false }
      }
    }

    private func navigateIOS(to destination: Workspace) {
      switch destination {
      case .home:
        selectedTab = .experiments
      case .explanation:
        readingPane = .explanation
        selectedTab = .read
      case .foundations:
        readingPane = .origins
        selectedTab = .read
      case .atlas:
        selectedTab = .atlas
      case .studio(let perspective):
        studioPerspective = perspective
        selectedTab = .studio
      case .eclipse:
        openEclipse()
      case .immersive(let experiment):
        openImmersive(experiment)
      case .lab(let selected):
        lab = selected
        guidedLabPath = [selected]
      }
    }
  #endif

  @ViewBuilder private func guidedLabView(for selected: Lab) -> some View {
    let state = Binding(
      get: { states[selected, default: Settings()] },
      set: { states[selected] = $0 }
    )
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        GlassSelection("Workspace", selection: $mode, options: Mode.allCases) {
          $0.rawValue
        }
        Text(mode == .reader ? selected.chapter : selected.rawValue).font(
          .system(size: isTouchPlatform ? 26 : 32, weight: .medium))
        if mode == .reader {
          Text(selected.reading).font(.title3).lineSpacing(6)
          Text(selected.equation).labEquation()
          Text(selected.source).foregroundStyle(.secondary)
          Button("Explore this experiment") { mode = .sandbox }
        } else {
          if mode == .guide {
            Text(selected.question)
            ViewThatFits(in: .horizontal) {
              HStack {
                ForEach(selected.choices, id: \.self) { option in
                  Button(option) { state.wrappedValue.prediction = option }.tint(
                    state.wrappedValue.prediction == option ? labInk : nil
                  ).buttonStyle(.borderedProminent)
                }
                Button(state.wrappedValue.reveal ? "Hide explanation" : "Explain") {
                  state.wrappedValue.reveal.toggle()
                }
              }
              VStack(alignment: .leading, spacing: 8) {
                ForEach(selected.choices, id: \.self) { option in
                  Button(option) { state.wrappedValue.prediction = option }.tint(
                    state.wrappedValue.prediction == option ? labInk : nil
                  ).buttonStyle(.borderedProminent)
                }
                Button(state.wrappedValue.reveal ? "Hide explanation" : "Explain") {
                  state.wrappedValue.reveal.toggle()
                }
              }
            }
            if state.wrappedValue.reveal { Text(selected.explanation).labHighlight() }
          }
          Instrument(lab: selected, s: state)
          HStack {
            Button(playing ? "Pause" : "Play") {
              if state.wrappedValue.progress >= 1 { state.wrappedValue.progress = 0 }
              playing.toggle()
            }.keyboardShortcut(.space, modifiers: []).disabled(reduceMotion)
            Button("Step") {
              playing = false
              state.wrappedValue.progress = min(
                1, state.wrappedValue.progress + (selected == .orbit ? 0.125 : 0.025))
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
      }.padding(isTouchPlatform ? 16 : 28).frame(maxWidth: 1050, alignment: .leading).frame(maxWidth: .infinity)
    }.background(labWindowBackground)
  }

  @ViewBuilder private func immersiveView(for current: ActiveImmersive) -> some View {
    switch current {
    case .eclipse:
      EclipseView(
        impact: $impact, geometry: displayMode($geometry).wrappedValue, close: leaveImmersive
      )
    case .lab(.train):
      ImmersiveTrain(
        speed: $trainSpeed, platformTime: $trainTime, trainFrame: $movingFrame,
        spacetime: displayMode($trainSpacetime).wrappedValue, close: leaveImmersive
      )
    case .lab(.cloud):
      ImmersiveCabin(
        freeFall: $cabinFreeFall, elapsed: $cabinElapsed,
        geometry: displayMode($cabinGeometry).wrappedValue, close: leaveImmersive
      )
    case .lab(.clocks):
      ImmersiveRedshift(
        bodyModel: $redshiftBody, height: $redshiftHeight, fromUpper: $redshiftFromUpper,
        timing: displayMode($redshiftTiming).wrappedValue, close: leaveImmersive
      )
    case .lab(.orbit):
      ImmersiveMercury(
        preset: $orbitPreset, cycle: $orbitCycle, closeUp: displayMode($orbitCloseUp).wrappedValue,
        newtonian: $orbitNewtonian, close: leaveImmersive
      )
    }
  }

  @ViewBuilder private func immersiveModeSelector(for current: ActiveImmersive) -> some View {
    switch current {
    case .eclipse:
      modeSelector(displayMode($geometry), "Observe", "Geometry")
    case .lab(.train):
      modeSelector(displayMode($trainSpacetime), "Scene", "Spacetime")
    case .lab(.cloud):
      modeSelector(displayMode($cabinGeometry), "Cabin", "Geometry")
    case .lab(.clocks):
      modeSelector(displayMode($redshiftTiming), "Scene", "Pulse timing")
    case .lab(.orbit):
      modeSelector(displayMode($orbitCloseUp), "Orbit", "Perihelion")
    }
  }

  #if os(macOS)
    private var macBody: some View {
    NavigationSplitView {
      List(selection: Binding(
        get: { selectedDestination },
        set: { if let destination = $0, destination != selectedDestination { navigate(to: destination) } }
      )) {
        sidebarRow("Home", icon: "house", workspace: .home)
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
          sidebarRow("Light bending", icon: "sun.horizon", workspace: .eclipse)
          ForEach(Lab.allCases) { item in
            sidebarRow(immersiveSidebarTitle(for: item), icon: item.icon, workspace: .immersive(item))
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
          if workspace == .home {
            ExperimentGallery(openEclipse: openEclipse, openExperiment: { openImmersive($0) },
                              openWorkspace: navigate)
          } else if workspace == .explanation {
            VStack(spacing: 0) {
              ExplanationReader(measurement: readerImpact, jump: readerJump) {
                impact = readerImpact > 0 ? readerImpact : 1
                openImmersive(.eclipse, fromReader: true)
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
            guidedLabView(for: lab)
          }
        }
        .opacity(overlayVisible ? 0 : 1)
        .allowsHitTesting(!overlayVisible)
        .accessibilityHidden(overlayVisible)
        Group {
          if let activeImmersive {
            immersiveView(for: activeImmersive)
          }
        }

        if gallery {
          ExperimentGallery(
            close: { gallery = false }, openEclipse: openEclipse,
            openExperiment: { openImmersive($0) },
            openWorkspace: navigate)
        }
      }
      .frame(width: viewport.size.width, height: viewport.size.height)
      }
      .navigationTitle(immersiveTitle ?? "Relativity Lab")
    }
    .toolbarBackground(immersiveVisible ? .hidden : .automatic, for: .windowToolbar)
    .toolbar {
      ToolbarItem(placement: .principal) {
        if !gallery, let activeImmersive {
          immersiveModeSelector(for: activeImmersive)
        }
      }
      ToolbarItemGroup(placement: .primaryAction) {
        if workspace != .home || overlayVisible {
          Button { navigate(to: .home) } label: { Label("Home", systemImage: "house") }
        }
        if workspace == .explanation && !overlayVisible {
          Button {
            readerJump += 1
          } label: {
            Label("Light-bending figure", systemImage: "sun.horizon")
          }
        }
        if immersiveVisible {
          Button(immersiveFromReader ? "Back to reading" : "All experiments", action: leaveImmersive)
        } else {
          Button {
            if gallery { gallery = false } else { openGallery() }
          } label: {
            Label(
              gallery ? "Close gallery" : "Experiment Gallery",
              systemImage: gallery ? "xmark" : "square.grid.2x2")
          }
        }
      }
    }
    .frame(minWidth: 890, minHeight: 620)
    .onChange(of: workspace) { _, value in
      guard value != nil else { return }
      playing = false
      if case .lab(let selected) = value {
        lab = selected
        recent = selected.rawValue
      }
    }
    .onDisappear { saveSettings() }
    .onChange(of: scenePhase) { _, phase in if phase != .active { saveSettings() } }
    .onChange(of: playing) { if !playing { saveSettings() } }
    .task(id: states) {
      guard !playing else { return }
      try? await Task.sleep(for: .milliseconds(300))
      guard !Task.isCancelled else { return }
      saveSettings()
    }
    .onChange(of: mode) { playing = false }.onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: playing) { dt in
      var current = states[lab, default: Settings()]
      current.progress = min(1, current.progress + dt / 12)
      states[lab] = current
      if current.progress >= 1 { playing = false }
    }
  }
  #endif
  private func saveSettings() {
    let values = Dictionary(uniqueKeysWithValues: states.map { ($0.key.rawValue, $0.value) })
    if let data = try? JSONEncoder().encode(values) {
      UserDefaults.standard.set(data, forKey: "labSettings")
    }
  }
  private var immersiveVisible: Bool { !gallery && activeImmersive != nil }

  private var immersiveTitle: String? {
    guard !gallery, let activeImmersive else { return nil }
    switch activeImmersive {
    case .eclipse: return "Light bending"
    case .lab(.train): return "Lightning and the train"
    case .lab(.cloud): return "The Falling Cabin"
    case .lab(.clocks): return "Gravitational redshift"
    case .lab(.orbit):
      return orbitPreset == .mercury ? "Mercury’s perihelion precession" : "Perihelion in a compact orbit"
    }
  }

  private func leaveImmersive() {
    gallery = !immersiveFromReader
    closeImmersive()
  }

  private var overlayVisible: Bool {
    activeImmersive != nil || gallery
  }

  private var selectedDestination: Workspace? {
    if let activeImmersive {
      switch activeImmersive {
      case .eclipse: return .eclipse
      case .lab(let experiment): return .immersive(experiment)
      }
    }
    return gallery ? nil : workspace
  }

  private func navigate(to destination: Workspace) {
    switch destination {
    case .eclipse:
      openEclipse()
    case .immersive(let experiment):
      openImmersive(experiment)
    default:
      closeImmersive()
      gallery = false
      workspace = destination
    }
  }

  private func displayMode(_ diagram: Binding<Bool>) -> Binding<ExperimentDisplay> {
    Binding(
      get: { combined ? .combined : diagram.wrappedValue ? .diagram : .scene },
      set: { mode in
        combined = mode == .combined
        if !combined { diagram.wrappedValue = mode == .diagram }
      }
    )
  }

  private func modeSelector(_ mode: Binding<ExperimentDisplay>, _ scene: String, _ diagram: String)
    -> some View
  {
    GlassSelection("Display", selection: mode, options: ExperimentDisplay.allCases) {
      switch $0 {
      case .scene: scene
      case .diagram: diagram
      case .combined: "Combined"
      }
    }
  }

  private func sidebarRow(_ title: String, icon: String, workspace destination: Workspace)
    -> some View
  {
    Button {
      navigate(to: destination)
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
    if immersiveFromReader, let activeImmersive {
      switch activeImmersive {
      case .eclipse:
        readerImpact = impact
      case .lab(.train):
        readerTrainSpeed = trainSpeed
      case .lab(.cloud):
        readerCabinElapsed = cabinElapsed
        readerCabinFreeFall = cabinFreeFall
      case .lab(.clocks):
        readerRedshiftBody = redshiftBody
        readerRedshiftHeight = redshiftHeight
      case .lab(.orbit):
        readerOrbitPreset = orbitPreset
        readerOrbitCycles = Int(orbitCycle)
      }
    }
    combined = false
    immersiveFromReader = false
    activeImmersive = nil
  }

  private func openGallery() {
    closeImmersive()
    playing = false
    gallery = true
  }

  private func openImmersive(_ target: ActiveImmersive, fromReader: Bool = false) {
    closeImmersive()
    playing = false
    gallery = false
    immersiveFromReader = fromReader
    activeImmersive = target
  }

  private func openImmersive(_ experiment: Lab, fromReader: Bool = false) {
    openImmersive(.lab(experiment), fromReader: fromReader)
  }

  private func openEclipse() {
    openImmersive(.eclipse)
  }
}
