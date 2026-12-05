import RelativityPhysics
import SwiftUI

enum RedshiftArtwork {
  static let image = bundledArtwork("RedshiftEarth")
  static let neutronStar = bundledArtwork("RedshiftNeutronStar")
}

struct ImmersiveRedshift: View {
  @Binding var bodyModel: GravitationalClocks.Body
  @Binding var height: Double
  @Binding var fromUpper: Bool
  let timing: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    ExperimentPages(selection: $bodyModel, pages: GravitationalClocks.Body.allCases, label: { $0 == .earth ? "Earth" : "Compact star" }) { page, active in
      RedshiftPage(
        bodyModel: page, height: active ? $height : .constant(height), fromUpper: $fromUpper,
        timing: timing, active: active
      ).allowsHitTesting(active).disabled(!active)
    }
    .background {
      ImmersiveBackdrop(artwork: bodyModel == .earth ? RedshiftArtwork.image : SpaceArtwork.starfield)
    }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
  }
}

private struct RedshiftPage: View {
  let bodyModel: GravitationalClocks.Body
  @Binding var height: Double
  @Binding var fromUpper: Bool
  let timing: ExperimentDisplay

  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var phase = 0.0
  @State private var playing = false
  private var model: GravitationalClocks { GravitationalClocks(body: bodyModel, height: height) }
  private var shift: Double { model.receivedFrequencyShift(fromUpper: fromUpper) }
  private var intervalChange: Double { model.receivedIntervalChange(fromUpper: fromUpper) }
  private var signalColor: Color { height == 0 ? Color(white: 0.9) : fromUpper ? aqua : amber }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: timing == .combined
            ? "Compare the clocks in the scene with the measured pulse spacing."
            : timing == .diagram
            ? "Compare successive pulses using each clock’s own seconds."
            : "Send a pulse train between two clocks held at fixed heights.",
          scrollHint: isTouchPlatform
            ? "Drag vertically to change the clock height difference."
            : "Scroll to change the clock height difference.",
          note: sceneNote
        )
        ExperimentComparison(display: timing, sceneTitle: "Scene", diagramTitle: "Pulse timing") { diagram in
          Canvas { context, size in
            if diagram { drawTiming(context, size: size) } else { drawScene(context, size: size) }
          }.clipped().accessibilityHidden(true)
        }.id(timing).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: timing)
      .sceneScroll(active: active) { fraction in
        height = min(10_000, max(0, height + fraction * 10_000))
      }
      .environment(\.colorScheme, .dark)
      controls
    }

    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .onChange(of: timing) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      phase = (phase + 0.5 * dt).truncatingRemainder(dividingBy: 1)
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .top, spacing: 24) {
          heightControl.frame(minWidth: 180)
          pulseControls.fixedSize()
          frequencyReading.frame(minWidth: 150)
        }
        VStack(alignment: .leading, spacing: 10) {
          HStack(spacing: 18) { heightControl; frequencyReading }
          pulseControls
        }
      }
      Divider()
      HStack(spacing: 24) {
        reading("Receive interval change", duration(intervalChange), color: readingColor)
        reading(
          "Upper clock gain per lower day", duration(model.upperGain(lowerSeconds: 86_400)),
          color: labInk)
      }
      Text(
        height == 0
          ? "Clocks at the same radius run at equal rates. The received frequency matches the emitted frequency."
          : "The sender emits once per local second. \(fromUpper ? "The lower receiver measures shorter intervals and a blueshift." : "The upper receiver measures longer intervals and a redshift.")"
      )
      .font(.caption).foregroundStyle(.secondary)
    }.experimentShelf(active: active)
  }

  private var heightControl: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Height difference · " + number(height, 0) + " m").monospacedDigit()
      SteppedExperimentSlider(title: "Height difference", value: $height, range: 0...10_000, step: 10)
      HStack {
        Button("Same height") { height = 0 }
        Button("100 m") { height = 100 }
      }.controlSize(.small)
    }
  }

  private var pulseControls: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Picker("Pulse direction", selection: $fromUpper) {
          Text("Send up").tag(false)
          Text("Send down").tag(true)
        }
      }.labelsHidden().pickerStyle(.menu)
      if timing != .diagram {
        ExperimentPlayback(
          playing: playing, playTitle: "Play pulses", pauseTitle: "Pause pulses",
          togglePlayback: { playing.toggle() },
          step: {
            playing = false
            phase = (phase + 0.1).truncatingRemainder(dividingBy: 1)
          }
        )
      }
    }
  }

  private var readingColor: Color { height == 0 ? .primary : fromUpper ? labInk : labWarm }

  private var frequencyReading: some View {
    reading("Received frequency shift",
      bodyModel == .earth ? signed(shift * 1e12, digits: 3) + " ppt" : signed(shift * 100, digits: 3) + "%",
      color: readingColor)
  }

  private func reading(_ label: String, _ value: String, color: Color) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(label).font(.caption).foregroundStyle(.secondary)
      Text(value).font(.system(.title3, design: .monospaced)).foregroundStyle(color)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }

  private func signed(_ value: Double, digits: Int) -> String {
    let threshold = 0.5 * pow(10.0, Double(-digits))
    let clean = abs(value) < threshold ? 0 : value
    return (clean > 0 ? "+" : "") + number(clean, digits)
  }

  private func duration(_ seconds: Double) -> String {
    let magnitude = abs(seconds)
    if magnitude >= 0.01 { return signed(seconds, digits: 3) + " s" }
    if magnitude >= 1e-6 { return signed(seconds * 1e6, digits: 3) + " µs" }
    if magnitude >= 1e-9 || seconds == 0 { return signed(seconds * 1e9, digits: 3) + " ns" }
    return signed(seconds * 1e12, digits: 3) + " ps"
  }

  private var sceneNote: String {
    let timingNote = bodyModel == .earth
      ? "Difference inset magnifies the offset"
      : "Pulse spacing uses local seconds"
    if timing == .diagram { return timingNote }
    let artworkNote = bodyModel == .compactStar
      ? "Neutron star illustration · heights and pulse motion schematic"
      : "Schematic pulse motion · colour indicates shift direction"
    return timing == .combined ? artworkNote + "\n" + timingNote : artworkNote
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize) {
    let bottom = size.height * 0.74
    if bodyModel == .compactStar, let artwork = RedshiftArtwork.neutronStar {
      let diameter = size.width * 0.95
      let horizon = bottom + 26
      let frame = CGRect(
        x: size.width * 0.45 - diameter / 2, y: horizon,
        width: diameter, height: diameter
      )
      context.draw(context.resolve(artwork), in: frame)
    }
    let top = height == 0 ? bottom : bottom - size.height * (0.22 + 0.20 * sqrt(height / 10_000))
    let lower = CGPoint(x: size.width * 0.45 - (height == 0 ? 36 : 0), y: bottom)
    let upper = CGPoint(x: size.width * 0.45 + (height == 0 ? 36 : 0), y: top)
    let sender = fromUpper ? upper : lower
    let receiver = fromUpper ? lower : upper
    context.drawLine(from: sender, to: receiver, color: .white.opacity(0.5), width: 1, dash: [4, 5])
    for index in 0..<4 {
      let fraction = ((Double(index) + phase) / 4).truncatingRemainder(dividingBy: 1)
      let point = CGPoint(
        x: sender.x + fraction * (receiver.x - sender.x),
        y: sender.y + fraction * (receiver.y - sender.y))
      context.drawDot(at: point, radius: 4, color: signalColor)
    }
    clock(
      context, at: lower, title: fromUpper ? "Lower · receives" : "Lower · sends", labelLeft: true)
    clock(
      context, at: upper, title: fromUpper ? "Upper · sends" : "Upper · receives", labelLeft: false)
  }

  private func drawTiming(_ context: GraphicsContext, size: CGSize) {
    let x0 = size.width * 0.15
    let unit = size.width * 0.17
    for (row, interval) in [1.0, 1 + intervalChange].enumerated() {
      let y = size.height * (row == 0 ? 0.43 : 0.58)
      context.drawLabel(
        row == 0 ? "Sender’s clock" : "Receiver’s clock", at: CGPoint(x: x0, y: y - 23))
      context.drawLine(
        from: CGPoint(x: x0, y: y), to: CGPoint(x: x0 + unit * 4.5, y: y),
        color: .white.opacity(0.28), width: 1)
      for index in 0...4 {
        let x = x0 + Double(index) * interval * unit
        context.drawLine(
          from: CGPoint(x: x, y: y - 8), to: CGPoint(x: x, y: y + 8),
          color: row == 0 ? .white : signalColor, width: 2)
      }
    }
    let y = size.height * 0.75
    let center = size.width * 0.52
    let half = size.width * 0.23
    let span = bodyModel == .earth ? 1.25e-12 : 0.18
    let shifted = center + half * min(1, max(-1, intervalChange / span))
    context.drawLabel("Offset of second pulse from 1 local second", at: CGPoint(x: x0, y: y - 21))
    context.drawLine(
      from: CGPoint(x: center - half, y: y), to: CGPoint(x: center + half, y: y),
      color: .white.opacity(0.4), width: 1)
    context.drawLine(
      from: CGPoint(x: center, y: y - 8), to: CGPoint(x: center, y: y + 8),
      color: .white, width: 1)
    context.drawDot(at: CGPoint(x: shifted, y: y), radius: 5, color: signalColor)
    context.drawLabel("Earlier", at: CGPoint(x: center - half - 47, y: y + 16))
    context.drawLabel("Later", at: CGPoint(x: center + half + 4, y: y + 16))
  }

  private func clock(_ context: GraphicsContext, at point: CGPoint, title: String, labelLeft: Bool)
  {
    let face = Path(ellipseIn: CGRect(x: point.x - 16, y: point.y - 16, width: 32, height: 32))
    context.fill(face, with: .color(Color(red: 0.05, green: 0.09, blue: 0.14)))
    context.stroke(face, with: .color(.white.opacity(0.85)), lineWidth: 1.5)
    context.drawLine(from: point, to: CGPoint(x: point.x, y: point.y - 10), color: .white, width: 1.4)
    context.drawLine(from: point, to: CGPoint(x: point.x + 7, y: point.y + 4), color: .white, width: 1.4)
    context.drawLabel(
      title, at: CGPoint(x: point.x + (labelLeft ? -24 : 24), y: point.y),
      font: .callout.weight(.semibold), anchor: labelLeft ? .trailing : .leading)
  }
}
