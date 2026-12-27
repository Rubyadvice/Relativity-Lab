import RelativityPhysics
import SwiftUI

/// The color of single-wavelength light, or nil outside the visible range.
func spectralColor(_ nanometers: Double) -> Color? {
  guard (380...750).contains(nanometers) else { return nil }
  let w = nanometers
  let rgb: (Double, Double, Double) =
    switch w {
    case ..<440: ((440 - w) / 60, 0, 1)
    case ..<490: (0, (w - 440) / 50, 1)
    case ..<510: (0, 1, (510 - w) / 20)
    case ..<580: ((w - 510) / 70, 1, 0)
    case ..<645: (1, (645 - w) / 65, 0)
    default: (1, 0, 0)
    }
  // Lift each channel so deep blue and red stay legible on a dark scene.
  func lift(_ value: Double) -> Double { 0.22 + 0.78 * value }
  return Color(red: lift(rgb.0), green: lift(rgb.1), blue: lift(rgb.2))
}

struct ImmersiveLamp: View {
  @AppStorage("lampEnergy") private var energy = 0.2
  @AppStorage("lampSpeed") private var speed = 0.3
  @AppStorage("lampTime") private var time = -0.5
  @AppStorage("lampMoving") private var moving = false
  let momentum: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    ExperimentPages(
      selection: $moving, pages: [false, true],
      label: { $0 ? "Lamp flying past" : "Beside the lamp" }
    ) { page, active in
      LampPage(
        energy: $energy, speed: $speed, time: $time, moving: page, display: momentum, active: active
      ).disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: SpaceArtwork.starfield) }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
  }
}

private struct LampPage: View {
  @Binding var energy: Double
  @Binding var speed: Double
  @Binding var time: Double
  let moving: Bool
  let display: ExperimentDisplay
  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let times = -0.5...1.5
  /// Green in the lamp's own frame.
  private let wavelength = 532.0
  private var model: FlashingLamp { FlashingLamp(energy: energy, speed: moving ? speed : 0) }
  private var flashed: Bool { time >= 0 }
  private var massLabel: String { number((flashed ? model.massAfter : 1) * 100, 0) + "%" }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: moving
            ? "The bluer flash carries more momentum. The lamp keeps its speed but loses mass."
            : "Two equal flashes leave in opposite directions. The lamp does not recoil.",
          note: "Mass loss hugely exaggerated · each flash starts as green light, 532 nm",
          legend: [
            .init(label: "Forward", icon: "arrow.right", color: aqua),
            .init(label: "Backward", icon: "arrow.left", color: amber),
          ])
        ExperimentComparison(display: display, sceneTitle: "Scene", diagramTitle: "Momentum") {
          diagram in
          Canvas { context, size in
            if diagram { drawMomentum(context, size: size) } else { drawScene(context, size: size) }
          }.accessibilityHidden(true)
        }.id(display).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: display)
        .sceneScroll(active: active) { move(by: $0 * 2) }
      controls
    }
    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      time = min(times.upperBound, time + 0.4 * dt)
      if time == times.upperBound { playing = false }
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 22) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Flash · " + number(energy * 100, 0) + "% of mc²").monospacedDigit()
          SteppedExperimentSlider(
            title: "Flash energy", value: $energy, range: 0.02...0.5, step: 0.01)
        }.frame(maxWidth: 230)
        if moving {
          VStack(alignment: .leading, spacing: 4) {
            Text("Lamp speed · " + number(speed) + "c").monospacedDigit()
            SteppedExperimentSlider(title: "Lamp speed", value: $speed, range: 0...0.8, step: 0.01)
          }.frame(maxWidth: 230)
        }
        Spacer(minLength: 0)
      }
      HStack(spacing: 14) {
        ExperimentPlayback(
          playing: playing,
          togglePlayback: {
            if time >= times.upperBound { time = times.lowerBound }
            playing.toggle()
          },
          step: { move(by: 0.05) },
          reset: {
            playing = false
            time = times.lowerBound
          })
        Slider(value: $time, in: times, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Timeline")
          .accessibilityValue(flashed ? "After the flash" : "Before the flash")
      }
      HStack(alignment: .top, spacing: 24) {
        ExperimentReading("Lamp mass", massLabel, color: labInk)
        ExperimentReading("Net flash momentum", number(flashed ? model.netFlashMomentum : 0) + " mc")
        ExperimentReading(
          "Lamp momentum",
          number(flashed ? model.momentumAfter : model.momentumBefore) + " mc")
      }
      Text(
        "Balancing the momentum gives a mass loss of E/c². Einstein’s 1905 paper reached the same result by comparing the lamp’s kinetic energy."
      ).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }.experimentShelf(active: active)
  }

  private func move(by amount: Double) {
    playing = false
    time = min(times.upperBound, max(times.lowerBound, time + amount))
  }

  private func flashColor(forward: Bool) -> Color {
    spectralColor(wavelength / model.frequency(forward: forward)) ?? .white.opacity(0.65)
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize) {
    let scale = size.width / 3
    let axis = size.height * 0.52
    let origin = size.width * (moving ? 0.42 : 0.5)
    let lamp = CGPoint(x: origin + (moving ? speed * time : 0) * scale, y: axis)
    let radius = min(34, size.height * 0.09)
    if flashed {
      for forward in [true, false] {
        let direction = forward ? 1.0 : -1.0
        let front = origin + direction * time * scale
        let packet = min(
          time * (1 - direction * model.speed), 0.42 / model.frequency(forward: forward)) * scale
        // Six waves in every packet, so a shorter packet means a higher frequency.
        var wave = Path()
        let samples = 90
        for index in 0...samples {
          let f = Double(index) / Double(samples)
          let envelope = sin(.pi * f)
          let point = CGPoint(
            x: front - direction * f * packet, y: axis - 24 * envelope * sin(12 * .pi * f))
          if index == 0 { wave.move(to: point) } else { wave.addLine(to: point) }
        }
        context.stroke(wave, with: .color(flashColor(forward: forward)), lineWidth: 2.2)
        let length = wavelength / model.frequency(forward: forward)
        let name =
          length < 380 ? "ultraviolet" : length > 750 ? "infrared" : number(length, 0) + " nm"
        context.drawLabel(
          name,
          at: CGPoint(
            x: min(size.width - 44, max(44, front - direction * packet / 2)), y: axis + 46),
          color: flashColor(forward: forward), anchor: .center)
      }
    }
    // The lamp is contracted along its motion. Its fill fades by the share of mass lost.
    let squeeze = moving ? 1 / Motion.gamma(speed) : 1
    let body = CGRect(
      x: lamp.x - radius * squeeze, y: axis - radius, width: 2 * radius * squeeze, height: 2 * radius)
    if (0..<0.12).contains(time) {
      context.fill(
        Path(ellipseIn: body.insetBy(dx: -18, dy: -18)), with: .color(.white.opacity(0.25)))
    }
    context.fill(Path(ellipseIn: body), with: .color(Color(red: 0.10, green: 0.15, blue: 0.22)))
    context.fill(
      Path(ellipseIn: body),
      with: .color(Color(red: 1, green: 0.88, blue: 0.55).opacity(flashed ? model.massAfter * 0.9 : 0.9)))
    context.stroke(Path(ellipseIn: body), with: .color(.white.opacity(0.8)), lineWidth: 1.5)
    context.drawLabel(
      "Mass " + massLabel,
      at: CGPoint(x: lamp.x, y: body.minY - 26), anchor: .center)
  }

  private func drawMomentum(_ context: GraphicsContext, size: CGSize) {
    let width = min(size.width * 0.84, 640)
    let left = (size.width - width) / 2
    let zero = left + width * 0.22
    let unit = width * 0.74 / max(0.5, model.momentumBefore + model.flashMomentum(forward: false))
    // Short panels get thinner, evenly spread bars so that each label keeps its own line.
    let short = size.height < 240
    let rows = short ? [0.17, 0.38, 0.59, 0.80] : [0.24, 0.42, 0.58, 0.74]
    let thickness = short ? 6.0 : 18
    func bar(_ from: Double, _ to: Double, row: Double, color: Color, label: String) {
      let y = size.height * row
      let rect = CGRect(
        x: zero + min(from, to) * unit, y: y - thickness / 2, width: max(1.5, abs(to - from) * unit),
        height: thickness)
      context.fill(Path(rect), with: .color(color.opacity(0.75)))
      context.drawLabel(label, at: CGPoint(x: left, y: y - thickness / 2 - 11), color: color)
    }
    let lamp = model.momentumAfter
    let back = model.flashMomentum(forward: false)
    let forward = model.flashMomentum(forward: true)
    bar(0, model.momentumBefore, row: rows[0], color: .white, label: "Before · lamp " + number(model.momentumBefore) + " mc")
    bar(0, lamp, row: rows[1], color: Color(red: 1, green: 0.88, blue: 0.55), label: "After · lighter lamp " + number(lamp) + " mc")
    bar(lamp, lamp + forward, row: rows[2], color: aqua, label: "Forward flash +" + number(forward) + " mc")
    bar(lamp + forward, lamp + forward - back, row: rows[3], color: amber, label: "Backward flash −" + number(back) + " mc")
    let total = zero + model.momentumBefore * unit
    for x in [zero, total] {
      context.drawLine(
        from: CGPoint(x: x, y: size.height * (rows[0] - 0.06)),
        to: CGPoint(x: x, y: size.height * (rows[3] + 0.08)),
        color: .white.opacity(0.5), width: 1, dash: [4, 4])
    }
    context.drawLabel(
      moving ? "Same total before and after" : "The total stays zero",
      at: CGPoint(x: max(total, left + 90), y: size.height * (rows[3] + 0.13)), anchor: .center)
  }
}
