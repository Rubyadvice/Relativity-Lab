import Combine
import RelativityPhysics
import SwiftUI

enum MercuryArtwork {
  static let image = bundledArtwork("MercurySun")
  static let starfield = bundledArtwork("MercuryStarfield")
}

struct ImmersiveMercury: View {
  @Binding var preset: OrbitPreset
  @Binding var cycle: Double
  @Binding var closeUp: Bool
  @Binding var newtonian: Bool
  let fromReader: Bool
  let close: () -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let timer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
  private let limit = 8.0
  private var orbit: Orbit { preset.orbit }
  private var completed: Int { min(Int(limit), max(0, Int(cycle))) }
  private var advance: Double { orbit.accumulatedAdvance(after: completed) }
  private var closeUpScale: Double { preset == .mercury ? 500_000 : 1 }

  var body: some View {
    VStack(spacing: 0) {
      ZStack(alignment: .topLeading) {
        spaceBackdrop
        Canvas { context, size in
          if closeUp {
            drawPerihelion(context, size: size)
          } else {
            drawOrbits(context, size: size)
          }
        }.id(closeUp).transition(.opacity).accessibilityHidden(true)
        ExperimentHeader(
          title: preset == .mercury
            ? "Mercury’s perihelion precession" : "Perihelion in a compact orbit",
          subtitle: closeUp
            ? "Compare the direction of closest approach after each completed orbit."
            : "Follow the orbit and mark each closest approach to the Sun.",
          fromReader: fromReader, close: close
        ).padding(28)
        VStack {
          Spacer()
          Text(legend).font(.caption).foregroundStyle(.secondary)
            .padding(8).background(.black.opacity(0.62), in: Capsule())
        }.padding(20).allowsHitTesting(false)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: closeUp)
      Divider()
      controls
    }
    .background(Color(red: 0.035, green: 0.055, blue: 0.075))
    .onExitCommand(perform: close)
    .onChange(of: reduceMotion) { playing = false }
    .onChange(of: preset) {
      playing = false
      cycle = 0
    }
    .onReceive(timer) { _ in
      guard playing else { return }
      cycle = min(limit, cycle + 1.0 / 100)
      if cycle == limit { playing = false }
    }
  }

  private var spaceBackdrop: some View {
    ZStack {
      Color(red: 0.025, green: 0.040, blue: 0.064)
      if let artwork = MercuryArtwork.starfield {
        GeometryReader { stage in
          artwork.resizable().scaledToFill()
            .frame(width: stage.size.width, height: stage.size.height)
            .clipped()
        }.opacity(0.82)
      }
      RadialGradient(
        colors: [.black.opacity(0.28), .clear], center: UnitPoint(x: 0.49, y: 0.56),
        startRadius: 40, endRadius: 360)
      LinearGradient(
        stops: [
          .init(color: .black.opacity(0.64), location: 0),
          .init(color: .clear, location: 0.37),
          .init(color: .clear, location: 0.76),
          .init(color: .black.opacity(0.32), location: 1),
        ],
        startPoint: .top, endPoint: .bottom)
    }.allowsHitTesting(false).accessibilityHidden(true)
  }

  private var legend: String {
    if closeUp {
      return preset == .mercury
        ? "Angular shift magnified 500,000× · readouts show the actual angle"
        : "Compact-orbit teaching model · angles shown at true scale"
    }
    return "Orbital shapes at true relative scale · body markers enlarged"
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 18) {
        GlassSelection(
          "Orbit model", selection: $preset, options: [OrbitPreset.mercury, OrbitPreset.compact]
        ) {
          $0 == OrbitPreset.mercury ? "Mercury" : "Compact orbit"
        }
        Toggle("Newtonian reference", isOn: $newtonian)
        Spacer()
        GlassSelection("Display", selection: $closeUp, options: [false, true]) {
          $0 ? "Perihelion" : "Orbit"
        }
      }
      HStack(spacing: 14) {
        Button {
          if cycle >= limit { cycle = 0 }
          playing.toggle()
        } label: {
          Label(playing ? "Pause" : "Play", systemImage: playing ? "pause.fill" : "play.fill")
        }.disabled(reduceMotion).keyboardShortcut(.space, modifiers: [])
        Button("Next perihelion") {
          playing = false
          cycle = min(limit, floor(cycle) + 1)
        }.keyboardShortcut(.rightArrow, modifiers: [])
        Button("Reset") {
          playing = false
          cycle = 0
        }
        Slider(value: $cycle, in: 0...limit, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Radial cycles")
        Text(number(cycle, 2) + " cycles").monospacedDigit().frame(width: 107, alignment: .trailing)
      }
      HStack(spacing: 24) {
        reading("Completed radial cycles", String(completed), color: .white)
        reading("Cumulative perihelion advance", angleString(advance), color: amber)
        reading(
          "Mean relativistic advance",
          number(preset.displayedAdvance(orbit.advance), 2)
            + (preset == .mercury ? "″ / century" : "° / cycle"), color: aqua)
      }
      Text(
        preset == .mercury
          ? "One radial cycle goes from one closest approach to the next. The relativistic advance is the extra angle beyond one full turn."
          : "The compact preset uses the same model with stronger curvature so the advance is visible within a few cycles."
      )
      .font(.caption).foregroundStyle(.secondary)
    }.padding(.horizontal, 28).padding(.vertical, 16)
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
    drawPrimary(context, at: center)
    for index in 0...completed {
      let angle = orbit.angle(atCycle: Double(index))
      dot(context, at: position(angle, orbit.radius(atAngle: angle)), radius: 3.5, color: amber)
    }
    let planet = position(currentAngle, orbit.radius(atAngle: currentAngle))
    dot(context, at: planet, radius: 5, color: .white)
    label(
      context, "Relativistic path", at: CGPoint(x: size.width * 0.70, y: size.height * 0.72),
      color: aqua)
    if newtonian {
      label(
        context, "Newtonian reference", at: CGPoint(x: size.width * 0.70, y: size.height * 0.78),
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
      line(context, from: center, to: point(0), color: .white.opacity(0.67), dash: [5, 5])
      label(context, "Newtonian · fixed direction", at: CGPoint(x: markX, y: markY), color: .white)
    }
    for index in 0...completed {
      let theta = orbit.accumulatedAdvance(after: index) * closeUpScale
      let isCurrent = index == completed
      let color = amber.opacity(isCurrent ? 1 : 0.27)
      line(context, from: center, to: point(theta), color: color)
      dot(context, at: point(theta), radius: isCurrent ? 5 : 2.5, color: color)
    }
    let current = point(advance * closeUpScale)
    label(
      context, completed == 0 ? "Start of orbit" : "Perihelion " + String(completed),
      at: CGPoint(x: current.x + 9, y: current.y - 13), color: amber)
    drawPrimary(context, at: center)
  }

  private func drawPrimary(_ context: GraphicsContext, at center: CGPoint) {
    if preset == .mercury, let artwork = MercuryArtwork.image {
      let frame = CGRect(x: center.x - 22, y: center.y - 22, width: 44, height: 44)
      // Clip out the black surround so the icon overlays both charts cleanly.
      var clipped = context
      clipped.clip(to: Path(ellipseIn: frame.insetBy(dx: 5, dy: 5)))
      clipped.draw(clipped.resolve(artwork), in: frame)
    } else {
      dot(context, at: center, radius: 13, color: .black)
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

  private func line(
    _ context: GraphicsContext, from a: CGPoint, to b: CGPoint, color: Color,
    dash: [CGFloat] = []
  ) {
    var path = Path()
    path.move(to: a)
    path.addLine(to: b)
    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.5, dash: dash))
  }

  private func dot(_ context: GraphicsContext, at point: CGPoint, radius: Double, color: Color) {
    context.fill(
      Path(
        ellipseIn: CGRect(
          x: point.x - radius, y: point.y - radius,
          width: 2 * radius, height: 2 * radius)), with: .color(color))
  }

  private func label(_ context: GraphicsContext, _ text: String, at point: CGPoint, color: Color) {
    context.draw(
      Text(text).font(.caption.weight(.semibold)).foregroundStyle(color),
      at: point, anchor: .leading)
  }
}
