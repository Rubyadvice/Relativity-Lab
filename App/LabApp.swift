import RelativityPhysics
import SwiftUI

#if os(macOS)
  import AppKit
#endif

enum Workspace: Hashable {
  case home, explanation, atlas, foundations, eclipse
  case atlasTopic(AtlasTopic)
  case origin(Origin)
  case immersive(Lab)
  case motion(MotionLab)
  case studio(Perspective)
}

struct Settings: Codable, Equatable {
  var progress = 0.0, beta = 0.5, radius = 7000.0, height = 100.0
  var trainFrame = false, compact = false, reverse = false, overlay = true
  var prediction = "", reveal = false
}
let amber = Color(red: 1.0, green: 0.52, blue: 0.52)
let aqua = Color(red: 0.56, green: 0.78, blue: 1.0)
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
    case motion(MotionLab)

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
  @AppStorage("readingDarkMode") private var readingDarkMode = false
  @AppStorage("immersiveTrainSpeed") private var trainSpeed = 0.6
  @AppStorage("immersiveTrainTime") private var trainTime = -1.5
  @AppStorage("immersiveTrainFrame") private var movingFrame = false
  @AppStorage("immersiveTrainSpacetime") private var trainSpacetime = false
  @AppStorage("motionDiagram") private var motionDiagram = false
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
  @State private var explanationLevel: ExplanationLevel = .overview
  @State private var explanationLevelTick = 0
  @State private var workspace: Workspace? = .home
  @State private var combined = false
  @State private var atlasTopic = AtlasTopic.equivalence
  @State private var topic = Origin.measurements
  @State private var studioPerspective: Perspective = .intuition
  #if os(iOS)
    @State private var selectedTab: AppTab = .experiments
    @State private var readingPane: ReadingPane = .explanation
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
          NavigationStack {
            ExperimentGallery(
              openEclipse: openEclipse,
              openExperiment: { openImmersive($0) },
              openWorkspace: navigateIOS,
              showModuleShortcuts: false
            )
            .navigationBarTitleDisplayMode(.inline)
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
                ScrollView(.horizontal) {
                  explanationLevelSelector
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }.scrollIndicators(.hidden).fixedSize(horizontal: false, vertical: true)
                ExplanationReader(
                  measurement: readerImpact, jump: readerJump, level: $explanationLevel,
                  levelTick: $explanationLevelTick, darkMode: readingDarkMode
                ) {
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
              ToolbarItemGroup(placement: .primaryAction) {
                if readingPane == .explanation {
                  Button {
                    readerJump += 1
                  } label: {
                    Label("Light-bending figure", systemImage: "sun.horizon")
                  }
                }
                darkModeToggleButton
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
            .toolbar {
              ToolbarItem(placement: .primaryAction) { darkModeToggleButton }
            }
          }
        }

        Tab("Atlas", systemImage: "map", value: AppTab.atlas) {
          NavigationStack {
            AtlasView(topic: $atlasTopic, openWorkspace: navigateIOS)
              .navigationTitle("Explore concepts")
              .navigationBarTitleDisplayMode(.inline)
              .toolbar {
                ToolbarItem(placement: .primaryAction) { darkModeToggleButton }
              }
          }
        }
      }
      .tabViewStyle(.sidebarAdaptable)
      .preferredColorScheme(
        selectedTab == .experiments
          ? .dark : (readingDarkMode ? .dark : .light)
      )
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
      case .origin(let selected):
        topic = selected
        readingPane = .origins
        selectedTab = .read
      case .atlas:
        selectedTab = .atlas
      case .atlasTopic(let selected):
        atlasTopic = selected
        selectedTab = .atlas
      case .studio(let perspective):
        studioPerspective = perspective
        selectedTab = .studio
      case .eclipse:
        openEclipse()
      case .immersive(let experiment):
        openImmersive(experiment)
      case .motion(let experiment):
        openImmersive(.motion(experiment))
      }
    }
  #endif

  private var explanationLevelSelector: some View {
    GlassSelection(
      "Explanation level",
      selection: Binding(
        get: { explanationLevel },
        set: {
          explanationLevel = $0
          explanationLevelTick += 1
        }
      ),
      options: ExplanationLevel.allCases
    ) { $0.rawValue }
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
    case .motion(let experiment):
      ImmersiveMotion(
        lab: experiment, display: displayMode($motionDiagram).wrappedValue, close: leaveImmersive)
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
    case .motion(let experiment):
      modeSelector(
        displayMode($motionDiagram), experiment.displayNames.scene, experiment.displayNames.diagram)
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
          sidebarRow("Field Equation Studio", icon: "function", workspace: .studio(studioPerspective))
        }
        Section("Motion Experiments") {
          sidebarRow(
            immersiveSidebarTitle(for: .train), icon: Lab.train.icon, workspace: .immersive(.train))
          ForEach(MotionLab.allCases) { item in
            sidebarRow(item.rawValue, icon: item.icon, workspace: .motion(item))
          }
        }
        Section("Gravity Experiments") {
          sidebarRow("Light bending", icon: "sun.horizon", workspace: .eclipse)
          ForEach(Lab.allCases.filter { $0 != .train }) { item in
            sidebarRow(immersiveSidebarTitle(for: item), icon: item.icon, workspace: .immersive(item))
          }
        }
      }
      .listStyle(.sidebar)
      .scrollContentBackground(fullBleedDarkChrome ? .hidden : .automatic)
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
              ExplanationReader(
                measurement: readerImpact, jump: readerJump, level: $explanationLevel,
                levelTick: $explanationLevelTick, darkMode: readingDarkMode
              ) {
                impact = readerImpact > 0 ? readerImpact : 1
                openImmersive(.eclipse, fromReader: true)
              }
            }
          } else if workspace == .atlas {
            AtlasView(topic: $atlasTopic, openWorkspace: navigate)
          } else if case .studio = workspace {
            VStack(spacing: 0) {
              ScrollView(.horizontal) {
                GlassSelection("Studio perspective", selection: Binding(
                  get: { studioPerspective },
                  set: {
                    studioPerspective = $0
                    workspace = .studio($0)
                  }
                ), options: Perspective.allCases) { $0.rawValue }
                .padding(8)
              }.scrollIndicators(.hidden).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 660)
                .defaultScrollAnchor(.center)
              Studio(page: studioPerspective)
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
            ExperimentGallery(
              openEclipse: openEclipse, openExperiment: { openImmersive($0) },
              openWorkspace: navigate)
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
    .toolbarBackground(fullBleedDarkChrome ? .hidden : .automatic, for: .windowToolbar)
    .toolbar {
      ToolbarItem(placement: .principal) {
        if !gallery {
          if let activeImmersive {
            immersiveModeSelector(for: activeImmersive)
          } else if workspace == .explanation {
            explanationLevelSelector
          }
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
        if !fullBleedDarkChrome {
          darkModeToggleButton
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
    .preferredColorScheme(fullBleedDarkChrome ? .dark : (readingDarkMode ? .dark : .light))
    .frame(minWidth: 890, minHeight: 620)
  }
  #endif
  private var immersiveVisible: Bool { !gallery && activeImmersive != nil }
  private var fullBleedDarkChrome: Bool { immersiveVisible || gallery || workspace == .home }

  private var darkModeToggleButton: some View {
    Button {
      readingDarkMode.toggle()
    } label: {
      Label(
        readingDarkMode ? "Light mode" : "Dark mode",
        systemImage: readingDarkMode ? "sun.max" : "moon"
      )
    }
    .platformHelp(readingDarkMode ? "Switch to light mode" : "Switch to dark mode")
  }

  private var immersiveTitle: String? {
    guard !gallery, let activeImmersive else { return nil }
    switch activeImmersive {
    case .eclipse: return "Light bending"
    case .lab(.train): return "Lightning and the train"
    case .lab(.cloud): return "The Falling Cabin"
    case .lab(.clocks): return "Gravitational redshift"
    case .lab(.orbit):
      return orbitPreset == .mercury ? "Mercury’s perihelion precession" : "Perihelion in a compact orbit"
    case .motion(let experiment): return experiment.rawValue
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
      case .motion(let experiment): return .motion(experiment)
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
    case .motion(let experiment):
      openImmersive(.motion(experiment))
    case .atlasTopic(let selected):
      closeImmersive()
      gallery = false
      atlasTopic = selected
      workspace = .atlas
    case .origin(let selected):
      closeImmersive()
      gallery = false
      topic = selected
      workspace = .foundations
    case .studio(let perspective):
      closeImmersive()
      gallery = false
      studioPerspective = perspective
      workspace = .studio(perspective)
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
      case .motion:
        break
      }
    }
    combined = false
    immersiveFromReader = false
    activeImmersive = nil
  }

  private func openGallery() {
    closeImmersive()
    gallery = true
  }

  private func openImmersive(_ target: ActiveImmersive, fromReader: Bool = false) {
    closeImmersive()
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
