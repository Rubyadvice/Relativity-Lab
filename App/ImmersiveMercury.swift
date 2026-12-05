import RelativityPhysics
import SwiftUI

enum MercuryArtwork {
  static let image = bundledArtwork("MercurySun")
  static let planet = bundledArtwork("MercuryPlanet")
}

struct ImmersiveMercury: View {
  @Binding var preset: OrbitPreset
  @Binding var cycle: Double
  let closeUp: ExperimentDisplay
  @Binding var newtonian: Bool
  let close: () -> Void

  var body: some View {
    ExperimentPages(selection: $preset, pages: OrbitPreset.allCases, label: { $0 == .mercury ? "Mercury" : "Compact orbit" }) { page, active in
      MercuryPage(
        preset: page, cycle: active ? $cycle : .constant(0), closeUp: closeUp, newtonian: $newtonian,
        active: active
      ).allowsHitTesting(active).disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: SpaceArtwork.starfield) }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
    .onChange(of: preset) { cycle = 0 }
  }
}

private struct MercuryPage: View {
  let preset: OrbitPreset
  @Binding var cycle: Double
  let closeUp: ExperimentDisplay
  @Binding var newtonian: Bool

  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let limit = 8.0
  private var orbit: Orbit { preset.orbit }
  private var completed: Int { min(Int(limit), max(0, Int(cycle))) }
  private var advance: Double { orbit.accumulatedAdvance(after: completed) }
  private var closeUpScale: Double { preset == .mercury ? 500_000 : 1 }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: closeUp == .combined
            ? "Compare the orbit and perihelion direction at the same instant."
            : closeUp == .diagram
            ? "Compare the direction of closest approach after each completed orbit."
            : "Follow the orbit and mark each closest approach to the Sun.",
          scrollHint: isTouchPlatform
            ? "Drag vertically to scrub orbital cycles."
            : "Scroll to scrub orbital cycles.",
          note: legend
        )
        ExperimentComparison(display: closeUp, sceneTitle: "Orbit", diagramTitle: "Perihelion") { diagram in
          Canvas { context, size in
            if diagram { drawPerihelion(context, size: size) } else { drawOrbits(context, size: size) }
          }.accessibilityHidden(true)
        }.id(closeUp).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: closeUp)
      .sceneScroll(active: active) { fraction in
        playing = false
        cycle = min(limit, max(0, cycle + fraction * limit))
      }
      .environment(\.colorScheme, .dark)
      controls
    }

    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      cycle = min(limit, cycle + 0.3 * dt)
      if cycle == limit { playing = false }
    }
    #if os(iOS)
      .sensoryFeedback(.selection, trigger: completed)
    #endif
  }

  private var legend: String {
    if preset == .compact && closeUp != .diagram {
      return "Sun and planet illustrations enlarged · compact-orbit angles shown at true scale"
    }
    if closeUp != .scene {
      return preset == .mercury
        ? "Sun enlarged · angular shift magnified 500,000× · readouts show the actual angle"
        : "Sun illustration enlarged · compact-orbit angles shown at true scale"
    }
    return "Orbital shapes at true relative scale · body markers enlarged"
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 18) {
        Toggle("Newtonian reference", isOn: $newtonian)
        Spacer()
      }
      HStack(spacing: 14) {
        ExperimentPlayback(
          playing: playing, stepTitle: "Next perihelion",
          togglePlayback: {
            if cycle >= limit { cycle = 0 }
            playing.toggle()
          },
          step: {
            playing = false
            cycle = min(limit, floor(cycle) + 1)
          },
          reset: {
            playing = false
            cycle = 0
          }
        )
        Slider(value: $cycle, in: 0...limit, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Radial cycles")
        Text(number(cycle, 2) + " cycles").monospacedDigit().frame(width: 107, alignment: .trailing)
      }
      HStack(spacing: 24) {
        reading("Completed radial cycles", String(completed), color: .primary)
        reading("Cumulative perihelion advance", angleString(advance), color: labWarm)
        reading(
          "Mean relativistic advance",
          number(preset.displayedAdvance(orbit.advance), 2)
            + (preset == .mercury ? "″ / century" : "° / cycle"), color: labInk)
      }
      Text(
        preset == .mercury
          ? "One radial cycle goes from one closest approach to the next. The relativistic advance is the extra angle beyond one full turn."
          : "The compact preset uses the same model with stronger curvature so the advance is visible within a few cycles."
      )
      .font(.caption).foregroundStyle(.secondary)
    }.experimentShelf(active: active)
  }

  private func angleString(_ radians: Double) -> String {
    let degrees = radians * 180 / .pi
    return preset == .mercury ? number(degrees * 3600, 3) + "″" : number(degrees, 2) + "°"
  }

  private func reading(_ title: String, _ value: String, color: Color) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(title).font(.caption).foregroundStyle(.secondary)
      Text(value).font(.system(.title3, design: .monospaced)).foregroundStyle(color)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }

  private func drawOrbits(_ context: GraphicsContext, size: CGSize) {
    let center = CGPoint(x: size.width * 0.49, y: size.height * 0.56)
    let widest = max(orbit.radius(atAngle: .pi), OrbitPreset.reference.radius(atAngle: .pi))
    let scale = min(size.width * 0.32, size.height * 0.32) / widest
    func position(_ a: Double, _ radius: Double) -> CGPoint {
      CGPoint(x: center.x + cos(a) * radius * scale, y: center.y - sin(a) * radius * scale)
    }
    let currentAngle = orbit.angle(atCycle: cycle)
    let cycleIndex = min(Int(limit) - 1, completed)
    let start = orbit.angle(atCycle: Double(cycleIndex))
    let end = orbit.angle(atCycle: Double(cycleIndex + 1))
    if newtonian {
      path(context, start: 0, end: 2 * .pi, color: .white.opacity(0.55), dash: [5, 5]) {
        position($0, OrbitPreset.reference.radius(atAngle: $0))
      }
    }
    path(context, start: start, end: end, color: aqua.opacity(0.40)) {
      position($0, orbit.radius(atAngle: $0))
    }
    if currentAngle > start {
      path(context, start: start, end: currentAngle, color: aqua) {
        position($0, orbit.radius(atAngle: $0))
      }
    }
    drawPrimary(context, at: center, radius: scale * orbit.radius(atAngle: 0) * 0.28)
    for index in 0...completed {
      let angle = orbit.angle(atCycle: Double(index))
      context.drawDot(at: position(angle, orbit.radius(atAngle: angle)), radius: 3.5, color: amber)
    }
    let planet = position(currentAngle, orbit.radius(atAngle: currentAngle))
    if let artwork = MercuryArtwork.planet {
      let diameter = min(40, max(22, scale * widest * 0.16))
      let bounds = CGRect(
        x: planet.x - diameter / 2, y: planet.y - diameter / 2,
        width: diameter, height: diameter
      )
      context.draw(context.resolve(artwork), in: bounds)
    } else {
      context.drawDot(at: planet, radius: min(12, max(5, scale * widest * 0.045)), color: .white)
    }
    context.drawLabel(
      "Relativistic path", at: CGPoint(x: size.width * 0.70, y: size.height * 0.72),
      color: aqua)
    if newtonian {
      context.drawLabel(
        "Newtonian reference", at: CGPoint(x: size.width * 0.70, y: size.height * 0.78),
        color: .white)
    }
  }

  private func drawPerihelion(_ context: GraphicsContext, size: CGSize) {
    let center = CGPoint(x: size.width * 0.48, y: size.height * 0.60)
    let radius = min(size.width * 0.23, size.height * 0.29)
    func point(_ a: Double) -> CGPoint {
      CGPoint(x: center.x + cos(a) * radius, y: center.y - sin(a) * radius)
    }
    context.stroke(
      Path(
        ellipseIn: CGRect(
          x: center.x - radius, y: center.y - radius,
          width: 2 * radius, height: 2 * radius)), with: .color(.white.opacity(0.20)))
    let markX = center.x + radius + 12
    let markY = center.y + 16
    if newtonian {
      context.drawLine(from: center, to: point(0), color: .white.opacity(0.67), dash: [5, 5])
      context.drawLabel(
        "Newtonian · fixed direction", at: CGPoint(x: min(markX, size.width - 154), y: markY),
        color: .white)
    }
    for index in 0...completed {
      let theta = orbit.accumulatedAdvance(after: index) * closeUpScale
      let isCurrent = index == completed
      let color = amber.opacity(isCurrent ? 1 : 0.27)
      context.drawLine(from: center, to: point(theta), color: color)
      context.drawDot(at: point(theta), radius: isCurrent ? 5 : 2.5, color: color)
    }
    let current = point(advance * closeUpScale)
    context.drawLabel(
      completed == 0 ? "Start of orbit" : "Perihelion " + String(completed),
      at: CGPoint(x: min(current.x + 9, size.width - 90), y: current.y - 13), color: amber)
    drawPrimary(context, at: center, radius: radius * 0.32)
  }

  private func drawPrimary(_ context: GraphicsContext, at center: CGPoint, radius: CGFloat) {
    guard radius > 0 else { return }
    if let artwork = MercuryArtwork.image {
      let halfWidth = radius * 22 / 17
      let frame = CGRect(
        x: center.x - halfWidth, y: center.y - halfWidth, width: 2 * halfWidth, height: 2 * halfWidth
      )
      // Clip out the black surround so the icon overlays both charts cleanly.
      var clipped = context
      clipped.clip(to: Path(ellipseIn: frame.insetBy(dx: halfWidth - radius, dy: halfWidth - radius)))
      clipped.draw(clipped.resolve(artwork), in: frame)
    } else {
      context.drawDot(at: center, radius: 13, color: .black)
      context.stroke(
        Path(
          ellipseIn: CGRect(
            x: center.x - 13, y: center.y - 13,
            width: 26, height: 26)), with: .color(amber))
    }
  }

  private func path(
    _ context: GraphicsContext, start: Double, end: Double, color: Color,
    dash: [CGFloat] = [], point: (Double) -> CGPoint
  ) {
    var trace = Path()
    trace.move(to: point(start))
    for index in 1...280 {
      trace.addLine(to: point(start + Double(index) / 280 * (end - start)))
    }
    context.stroke(trace, with: .color(color), style: StrokeStyle(lineWidth: 1.6, dash: dash))
  }
}
