import RelativityPhysics
import SwiftUI

struct ImmersiveSky: View {
  @AppStorage("skySpeed") private var speed = 0.5
  @AppStorage("skyBehind") private var behind = false
  let map: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    ExperimentPages(
      selection: $behind, pages: [false, true], label: { $0 ? "Looking back" : "Looking ahead" }
    ) { page, active in
      SkyPage(speed: $speed, behind: page, display: map, active: active).disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: nil) }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
  }
}

private struct SkyPage: View {
  @Binding var speed: Double
  let behind: Bool
  let display: ExperimentDisplay
  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let speeds = 0.0...0.95
  private let wavelength = 550.0
  private var model: TravelerSky { TravelerSky(speed: speed) }

  /// Random directions with no preferred side: angle from the direction of travel, and angle
  /// around it. A fixed seed keeps the sky the same on every page.
  private static let stars: [(polar: Double, around: Double, size: Double)] = {
    let count = 900
    var state: UInt64 = 1905
    func random() -> Double {
      state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return Double(state >> 11) / Double(1 << 53)
    }
    return (0..<count).map { _ in
      (acos(1 - 2 * random()), 2 * .pi * random(), 0.9 + 2 * pow(random(), 3))
    }
  }()

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: behind
            ? "Behind you the sky empties and reddens until its light turns infrared."
            : "Speed up and the stars crowd ahead, turning bluer, then ultraviolet.",
          scrollHint: isTouchPlatform ? "Drag vertically to change speed." : "Scroll to change speed.",
          note: "Every star here shines in one green color, 550 nm · real stars emit many colors",
          legend: [
            .init(label: "Visible", icon: "circle.fill", color: .green),
            .init(label: "Shifted out of sight", icon: "circle", color: .gray),
          ])
        ExperimentComparison(display: display, sceneTitle: "Window", diagramTitle: "Sky map") {
          diagram in
          Canvas { context, size in
            if diagram { drawMap(context, size: size) } else { drawWindow(context, size: size) }
          }.accessibilityHidden(true)
        }.id(display).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: display)
        .sceneScroll(active: active) { move(by: $0) }
      controls
    }
    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      speed = min(speeds.upperBound, speed + 0.12 * dt)
      if speed == speeds.upperBound { playing = false }
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 14) {
        ExperimentPlayback(
          playing: playing, playTitle: "Speed up",
          togglePlayback: {
            if speed >= speeds.upperBound { speed = 0 }
            playing.toggle()
          },
          step: { move(by: 0.05) },
          reset: {
            playing = false
            speed = 0
          })
        SteppedExperimentSlider(title: "Your speed", value: $speed, range: speeds, step: 0.01)
        Text(number(speed) + "c").monospacedDigit().frame(width: 58, alignment: .trailing)
      }
      HStack(alignment: .top, spacing: 24) {
        ExperimentReading("Straight ahead", colorName(model.shift(0)), color: labInk)
        ExperimentReading("Straight behind", colorName(model.shift(.pi)), color: labWarm)
        ExperimentReading("Stars in front half", number(model.forwardShare * 100, 0) + "%")
      }
      Text("Shows where starlight arrives and its color. Brightness changes are left out.")
        .font(.caption).foregroundStyle(.secondary)
    }.experimentShelf(active: active)
  }

  private func colorName(_ shift: Double) -> String {
    let length = wavelength / shift
    if length < 380 { return "Ultraviolet" }
    if length > 750 { return "Infrared" }
    return number(length, 0) + " nm"
  }

  private func move(by amount: Double) {
    playing = false
    speed = min(speeds.upperBound, max(speeds.lowerBound, speed + amount))
  }

  private func drawStar(
    _ context: GraphicsContext, at point: CGPoint, shift: Double, radius: Double
  ) {
    if let color = spectralColor(wavelength / shift) {
      context.drawDot(at: point, radius: radius, color: color)
    } else {
      context.stroke(
        Path(
          ellipseIn: CGRect(
            x: point.x - radius, y: point.y - radius, width: 2 * radius, height: 2 * radius)),
        with: .color(.gray.opacity(0.6)), lineWidth: 0.8)
    }
  }

  private func drawWindow(_ context: GraphicsContext, size: CGSize) {
    let center = CGPoint(x: size.width / 2, y: size.height * 0.55)
    // Stereographic view: 75° from the line of sight reaches the nearer window edge.
    let focal = min(size.width, size.height) / 2 / tan(37.5 * .pi / 180)
    for star in Self.stars {
      let seen = model.apparentAngle(star.polar)
      let offAxis = behind ? .pi - seen : seen
      guard offAxis < 2.1 else { continue }
      let distance = focal * tan(offAxis / 2)
      let point = CGPoint(
        x: center.x + distance * cos(star.around), y: center.y + distance * sin(star.around))
      guard point.x > -4, point.x < size.width + 4, point.y > -4, point.y < size.height + 4
      else { continue }
      drawStar(context, at: point, shift: model.shift(star.polar), radius: star.size)
    }
    context.stroke(
      Path(ellipseIn: CGRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14)),
      with: .color(.white.opacity(0.7)), lineWidth: 1)
    context.drawLabel(
      behind ? "Straight behind" : "Direction of travel", at: CGPoint(x: center.x, y: center.y + 20),
      anchor: .center)
  }

  /// Side view of the whole sky. Travel is to the right.
  private func drawMap(_ context: GraphicsContext, size: CGSize) {
    // The caption below the outer dots needs the last 32 points.
    let radius = min(size.width * 0.30, size.height * 0.34, (size.height * 0.46 - 32) / 1.12)
    let center = CGPoint(x: size.width / 2, y: size.height * 0.54)
    context.stroke(
      Path(
        ellipseIn: CGRect(
          x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)),
      with: .color(.white.opacity(0.35)), lineWidth: 1)
    for index in 0..<24 {
      let angle = (Double(index) + 0.5) * .pi / 12
      let polar = angle <= .pi ? angle : 2 * .pi - angle
      let side = angle <= .pi ? 1.0 : -1.0
      let seen = side * model.apparentAngle(polar)
      let shift = model.shift(polar)
      let point = CGPoint(x: center.x + radius * cos(seen), y: center.y - radius * sin(seen))
      context.drawLine(
        from: point, to: center,
        color: (spectralColor(wavelength / shift) ?? .gray).opacity(0.45), width: 1)
      drawStar(context, at: point, shift: shift, radius: 5)
      let rest = CGPoint(
        x: center.x + radius * 1.12 * cos(angle), y: center.y - radius * 1.12 * sin(angle))
      context.drawDot(at: rest, radius: 1.8, color: .white.opacity(0.45))
    }
    context.drawDot(at: center, radius: 5, color: .white)
    context.drawLine(
      from: center, to: CGPoint(x: center.x + radius * 0.62 * speed, y: center.y), color: .white,
      width: 3)
    context.drawLabel(
      "Travel →", at: CGPoint(x: center.x + radius * 1.2, y: center.y))
    context.drawLabel(
      "Outer dots: where the stars are for someone standing still",
      at: CGPoint(x: center.x, y: center.y + radius * 1.12 + 20), color: .secondary, anchor: .center)
  }
}
