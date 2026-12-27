import RelativityPhysics
import SwiftUI

struct ImmersiveWire: View {
  @AppStorage("wireSpeed") private var speed = 0.6
  @AppStorage("wireTime") private var time = 0.0
  @AppStorage("wireChargeFrame") private var chargeFrame = false
  let density: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    ExperimentPages(
      selection: $chargeFrame, pages: [false, true],
      label: { $0 ? "Riding with the charge" : "Beside the wire" }
    ) { page, active in
      WirePage(speed: $speed, time: $time, chargeFrame: page, display: density, active: active)
        .disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: nil) }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
  }
}

private struct WirePage: View {
  @Binding var speed: Double
  /// Time on the outside electron's own clock, which both views share.
  @Binding var time: Double
  let chargeFrame: Bool
  let display: ExperimentDisplay
  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let duration = 2.0
  private var model: CurrentWire { CurrentWire(speed: speed) }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: chargeFrame
            ? "To the electron, the positive charges bunch up. The wire is positive and pulls."
            : "The wire is neutral, yet it pulls on a moving electron. That pull is magnetism.",
          note: "Speeds hugely exaggerated · electrons in a real wire drift about a millimeter a second",
          legend: [
            .init(label: "Positive ion", icon: "plus.circle.fill", color: amber),
            .init(label: "Electron", icon: "minus.circle.fill", color: aqua),
          ])
        ExperimentComparison(display: display, sceneTitle: "Scene", diagramTitle: "Charge count") {
          diagram in
          Canvas { context, size in
            if diagram { drawCount(context, size: size) } else { drawScene(context, size: size) }
          }.accessibilityHidden(true)
        }.id(display).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: display)
        .sceneScroll(active: active) { move(by: $0 * duration) }
      controls
    }
    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      time = min(duration, time + 0.4 * dt)
      if time == duration { playing = false }
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Electron speed · " + number(speed) + "c").monospacedDigit()
        SteppedExperimentSlider(title: "Electron speed", value: $speed, range: 0...0.8, step: 0.01)
      }.frame(maxWidth: 260)
      HStack(spacing: 14) {
        ExperimentPlayback(
          playing: playing,
          togglePlayback: {
            if time >= duration { time = 0 }
            playing.toggle()
          },
          step: { move(by: 0.05) },
          reset: {
            playing = false
            time = 0
          })
        Slider(value: $time, in: 0...duration, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Timeline")
          .accessibilityValue(number(time * 100 / duration, 0) + " percent")
      }
      HStack(alignment: .top, spacing: 24) {
        ExperimentReading("Net charge", signed(model.netDensity(chargeFrame: chargeFrame)))
        ExperimentReading(
          "Magnetic pull", number(model.magneticPull(chargeFrame: chargeFrame)), color: labInk)
        ExperimentReading(
          "Electric pull", number(model.electricPull(chargeFrame: chargeFrame)), color: labWarm)
      }
      Text(
        chargeFrame
          ? "The electron is at rest here, so a magnetic field cannot push it. The pull differs by exactly the clock-rate factor, so both views predict the same path."
          : "Values are relative to the wire’s positive charge alone. Swipe to ride along with the electron."
      ).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }.experimentShelf(active: active)
  }

  private func signed(_ value: Double) -> String { (value > 0 ? "+" : "") + number(value) }
  private func move(by amount: Double) {
    playing = false
    time = min(duration, max(0, time + amount))
  }

  /// Horizontal positions of evenly spaced charges carried along at a velocity.
  private func positions(density: Double, velocity: Double, width: Double, spacing: Double)
    -> [Double]
  {
    let gap = spacing / density
    let elapsed = chargeFrame ? time : time * Motion.gamma(speed)
    let shift = (velocity * elapsed * spacing * 3).truncatingRemainder(dividingBy: gap)
    let count = Int(width / 2 / gap) + 2
    return (-count...count).map { width / 2 + Double($0) * gap + shift }
  }

  private func drawCharge(
    _ context: GraphicsContext, at center: CGPoint, positive: Bool, radius: Double
  ) {
    let color = positive ? amber : aqua
    context.drawDot(at: center, radius: radius, color: color.opacity(0.3), outline: color)
    context.drawLine(
      from: CGPoint(x: center.x - radius * 0.5, y: center.y),
      to: CGPoint(x: center.x + radius * 0.5, y: center.y), color: color, width: 1.8)
    if positive {
      context.drawLine(
        from: CGPoint(x: center.x, y: center.y - radius * 0.5),
        to: CGPoint(x: center.x, y: center.y + radius * 0.5), color: color, width: 1.8)
    }
  }

  private func arrow(
    _ context: GraphicsContext, from start: CGPoint, to end: CGPoint, color: Color
  ) {
    guard hypot(end.x - start.x, end.y - start.y) > 3 else { return }
    context.drawLine(from: start, to: end, color: color, width: 2.5)
    let angle = atan2(end.y - start.y, end.x - start.x)
    for turn in [2.6, -2.6] {
      context.drawLine(
        from: end, to: CGPoint(x: end.x + 9 * cos(angle + turn), y: end.y + 9 * sin(angle + turn)),
        color: color, width: 2.5)
    }
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize) {
    let spacing = min(62, size.width / 9)
    let radius = spacing * 0.17
    let wireY = size.height * 0.40
    let band = CGRect(x: -10, y: wireY - spacing * 0.62, width: size.width + 20, height: spacing * 1.24)
    context.fill(Path(band), with: .color(.white.opacity(0.07)))
    context.stroke(Path(band), with: .color(.white.opacity(0.35)), lineWidth: 1)
    let ionVelocity = chargeFrame ? -speed : 0
    let electronVelocity = chargeFrame ? 0 : speed
    for x in positions(
      density: model.positiveDensity(chargeFrame: chargeFrame), velocity: ionVelocity,
      width: size.width, spacing: spacing)
    {
      drawCharge(
        context, at: CGPoint(x: x, y: wireY - spacing * 0.27), positive: true, radius: radius)
    }
    for x in positions(
      density: model.negativeDensity(chargeFrame: chargeFrame), velocity: electronVelocity,
      width: size.width, spacing: spacing)
    {
      drawCharge(
        context, at: CGPoint(x: x, y: wireY + spacing * 0.27), positive: false, radius: radius)
    }

    let start = size.height * 0.86
    let travel = start - band.maxY - 24
    // At top speed and full time the charge just reaches the wire.
    let limit = CurrentWire(speed: 0.8).approach(properTime: duration, chargeFrame: true)
    let y = start - travel * model.approach(properTime: time, chargeFrame: chargeFrame) / limit
    let charge = CGPoint(x: size.width / 2, y: y)
    drawCharge(context, at: charge, positive: false, radius: radius * 1.5)
    arrow(
      context, from: CGPoint(x: charge.x, y: charge.y - radius * 1.8),
      to: CGPoint(
        x: charge.x, y: charge.y - radius * 1.8 - 55 * model.totalPull(chargeFrame: chargeFrame)),
      color: chargeFrame ? amber : aqua)
    context.drawLabel(
      chargeFrame ? "Electric pull" : "Magnetic pull",
      at: CGPoint(x: charge.x - radius * 1.5 - 10, y: charge.y),
      color: chargeFrame ? amber : aqua, anchor: .trailing)
    if chargeFrame {
      arrow(
        context, from: CGPoint(x: size.width * 0.5 + 40 * speed, y: band.minY - 14),
        to: CGPoint(x: size.width * 0.5 - 80 * speed, y: band.minY - 14), color: amber)
    } else {
      arrow(
        context, from: CGPoint(x: size.width * 0.5 - 40 * speed, y: band.maxY + 14),
        to: CGPoint(x: size.width * 0.5 + 80 * speed, y: band.maxY + 14), color: aqua)
      arrow(
        context, from: CGPoint(x: charge.x + radius * 1.8, y: charge.y + 4),
        to: CGPoint(x: charge.x + radius * 1.8 + 80 * speed, y: charge.y + 4), color: aqua)
    }
  }

  /// Counts charges along the same stretch of wire.
  private func drawCount(_ context: GraphicsContext, size: CGSize) {
    let width = min(size.width * 0.84, 640)
    let left = (size.width - width) / 2
    let rows: [(String, Double, Bool)] = [
      ("Positive", model.positiveDensity(chargeFrame: chargeFrame), true),
      ("Negative", model.negativeDensity(chargeFrame: chargeFrame), false),
    ]
    for (index, row) in rows.enumerated() {
      let y = size.height * (0.30 + 0.24 * Double(index))
      let color = row.2 ? amber : aqua
      let gap = width / 12 / row.1
      context.drawLabel(
        row.0 + " charge per length  " + number(row.1), at: CGPoint(x: left, y: y - 26), color: color)
      context.drawLine(
        from: CGPoint(x: left, y: y), to: CGPoint(x: left + width, y: y), color: color.opacity(0.4),
        width: 1)
      var x = left + gap / 2
      while x <= left + width {
        drawCharge(context, at: CGPoint(x: x, y: y), positive: row.2, radius: min(8, width / 60))
        x += gap
      }
    }
    let net = model.netDensity(chargeFrame: chargeFrame)
    let y = size.height * 0.80
    context.drawLabel(
      net < 0.005 ? "Net charge  0 · the wire is neutral" : "Net charge  +" + number(net),
      at: CGPoint(x: left, y: y - 16))
    context.fill(
      Path(CGRect(x: left, y: y, width: width, height: 9)), with: .color(.white.opacity(0.13)))
    context.fill(
      Path(CGRect(x: left, y: y, width: width * min(1, net / 1.1), height: 9)), with: .color(amber))
  }
}
