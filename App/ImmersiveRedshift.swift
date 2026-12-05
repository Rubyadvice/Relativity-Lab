import Combine
import RelativityPhysics
import SwiftUI

enum RedshiftArtwork {
  static let image = bundledArtwork("RedshiftEarth")
}

struct ImmersiveRedshift: View {
  @Binding var bodyModel: GravitationalClocks.Body
  @Binding var height: Double
  @Binding var fromUpper: Bool
  @Binding var timing: Bool
  let fromReader: Bool
  let close: () -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var phase = 0.0
  @State private var playing = false
  private let timer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
  private var model: GravitationalClocks { GravitationalClocks(body: bodyModel, height: height) }
  private var shift: Double { model.receivedFrequencyShift(fromUpper: fromUpper) }
  private var intervalChange: Double { model.receivedIntervalChange(fromUpper: fromUpper) }
  private var signalColor: Color { height == 0 ? Color(white: 0.9) : fromUpper ? aqua : amber }

  var body: some View {
    VStack(spacing: 0) {
      ZStack(alignment: .topLeading) {
        Color(red: 0.035, green: 0.055, blue: 0.085)
        Canvas { context, size in
          if timing { drawTiming(context, size: size) } else { drawScene(context, size: size) }
        }.id(timing).transition(.opacity).accessibilityHidden(true)
        if !timing {
          LinearGradient(
            colors: [.black.opacity(0.66), .clear, .clear],
            startPoint: .top, endPoint: .bottom
          ).allowsHitTesting(false)
        }
        ExperimentHeader(
          title: "Gravitational redshift",
          subtitle: timing
            ? "Compare successive pulses using each clock’s own seconds."
            : "Send a pulse train between two clocks held at fixed heights.",
          fromReader: fromReader, close: close
        ).padding(28)
        VStack {
          Spacer()
          Text(
            timing
              ? (bodyModel == .earth
                ? "Difference inset magnifies the offset" : "Pulse spacing uses local seconds")
              : "Schematic positions and pulse motion · colour indicates shift direction"
          )
          .font(.caption).foregroundStyle(.secondary)
          .padding(8).background(.black.opacity(0.68), in: Capsule())
        }.padding(20).allowsHitTesting(false)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: timing)
      .environment(\.colorScheme, .dark)
      Divider()
      controls
    }
    .background {
      ImmersiveBackdrop(artwork: RedshiftArtwork.image)
    }.environment(\.colorScheme, .dark)
    .onExitCommand(perform: close)
    .onChange(of: reduceMotion) { playing = false }
    .onChange(of: timing) { playing = false }
    .onReceive(timer) { _ in
      if playing { phase = (phase + 1.0 / 60).truncatingRemainder(dividingBy: 1) }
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
    }.experimentShelf()
  }

  private var heightControl: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Height difference · " + number(height, 0) + " m").monospacedDigit()
      Slider(value: $height, in: 0...10_000, step: 10).accessibilityLabel("Height difference")
      HStack {
        Button("Same height") { height = 0 }
        Button("100 m") { height = 100 }
      }.controlSize(.small)
    }
  }

  private var pulseControls: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Picker("Gravitating body", selection: $bodyModel) {
          Text("Earth").tag(GravitationalClocks.Body.earth)
          Text("Compact star").tag(GravitationalClocks.Body.compactStar)
        }
        Picker("Pulse direction", selection: $fromUpper) {
          Text("Send up").tag(false)
          Text("Send down").tag(true)
        }
      }.labelsHidden().pickerStyle(.menu)
      if !timing {
        HStack {
          Button(playing ? "Pause pulses" : "Play pulses") { playing.toggle() }
            .disabled(reduceMotion).keyboardShortcut(.space, modifiers: [])
          Button("Step") {
            playing = false
            phase = (phase + 0.1).truncatingRemainder(dividingBy: 1)
          }.keyboardShortcut(.rightArrow, modifiers: [])
        }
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
    (value > 0 ? "+" : "") + number(value, digits)
  }

  private func duration(_ seconds: Double) -> String {
    let magnitude = abs(seconds)
    if magnitude >= 0.01 { return signed(seconds, digits: 3) + " s" }
    if magnitude >= 1e-6 { return signed(seconds * 1e6, digits: 3) + " µs" }
    if magnitude >= 1e-9 || seconds == 0 { return signed(seconds * 1e9, digits: 3) + " ns" }
    return signed(seconds * 1e12, digits: 3) + " ps"
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize) {
    if bodyModel == .earth, let artwork = RedshiftArtwork.image {
      let width = max(size.width, size.height * 1.5)
      let height = width / 1.5
      context.draw(
        context.resolve(artwork),
        in: CGRect(
          x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height))
    } else {
      let radius = size.width * 0.47
      let center = CGPoint(x: size.width * 0.42, y: size.height * 1.03 + radius * 0.42)
      let disk = Path(
        ellipseIn: CGRect(
          x: center.x - radius, y: center.y - radius,
          width: 2 * radius, height: 2 * radius))
      context.fill(
        disk,
        with: .radialGradient(
          Gradient(colors: [
            Color(red: 0.62, green: 0.30, blue: 0.17), Color(red: 0.14, green: 0.08, blue: 0.16),
          ]),
          center: center, startRadius: 0, endRadius: radius))
      if bodyModel == .compactStar { context.stroke(disk, with: .color(amber.opacity(0.65))) }
    }
    let bottom = size.height * 0.74
    let top = height == 0 ? bottom : bottom - size.height * (0.22 + 0.20 * sqrt(height / 10_000))
    let lower = CGPoint(x: size.width * 0.45 - (height == 0 ? 36 : 0), y: bottom)
    let upper = CGPoint(x: size.width * 0.45 + (height == 0 ? 36 : 0), y: top)
    let sender = fromUpper ? upper : lower
    let receiver = fromUpper ? lower : upper
    line(context, a: sender, b: receiver, color: .white.opacity(0.5), dash: [4, 5])
    for index in 0..<4 {
      let fraction = ((Double(index) + phase) / 4).truncatingRemainder(dividingBy: 1)
      let point = CGPoint(
        x: sender.x + fraction * (receiver.x - sender.x),
        y: sender.y + fraction * (receiver.y - sender.y))
      dot(context, point: point, radius: 4, color: signalColor)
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
      label(
        context, row == 0 ? "Sender’s clock" : "Receiver’s clock", at: CGPoint(x: x0, y: y - 23))
      line(
        context, a: CGPoint(x: x0, y: y), b: CGPoint(x: x0 + unit * 4.5, y: y),
        color: .white.opacity(0.28))
      for index in 0...4 {
        let x = x0 + Double(index) * interval * unit
        line(
          context, a: CGPoint(x: x, y: y - 8), b: CGPoint(x: x, y: y + 8),
          color: row == 0 ? .white : signalColor, width: 2)
      }
    }
    let y = size.height * 0.75
    let center = size.width * 0.52
    let half = size.width * 0.23
    let span = bodyModel == .earth ? 1.25e-12 : 0.18
    let shifted = center + half * min(1, max(-1, intervalChange / span))
    label(context, "Offset of second pulse from 1 local second", at: CGPoint(x: x0, y: y - 21))
    line(
      context, a: CGPoint(x: center - half, y: y), b: CGPoint(x: center + half, y: y),
      color: .white.opacity(0.4))
    line(context, a: CGPoint(x: center, y: y - 8), b: CGPoint(x: center, y: y + 8), color: .white)
    dot(context, point: CGPoint(x: shifted, y: y), radius: 5, color: signalColor)
    label(context, "Earlier", at: CGPoint(x: center - half - 47, y: y + 16))
    label(context, "Later", at: CGPoint(x: center + half + 4, y: y + 16))
  }

  private func clock(_ context: GraphicsContext, at point: CGPoint, title: String, labelLeft: Bool)
  {
    let face = Path(ellipseIn: CGRect(x: point.x - 16, y: point.y - 16, width: 32, height: 32))
    context.fill(face, with: .color(Color(red: 0.05, green: 0.09, blue: 0.14)))
    context.stroke(face, with: .color(.white.opacity(0.85)), lineWidth: 1.5)
    line(context, a: point, b: CGPoint(x: point.x, y: point.y - 10), color: .white, width: 1.4)
    line(context, a: point, b: CGPoint(x: point.x + 7, y: point.y + 4), color: .white, width: 1.4)
    context.draw(
      Text(title).font(.callout.weight(.semibold)).foregroundStyle(.white),
      at: CGPoint(x: point.x + (labelLeft ? -24 : 24), y: point.y),
      anchor: labelLeft ? .trailing : .leading)
  }

  private func label(_ context: GraphicsContext, _ text: String, at point: CGPoint) {
    context.draw(
      Text(text).font(.caption.weight(.semibold)).foregroundStyle(.white),
      at: point, anchor: .leading)
  }

  private func dot(_ context: GraphicsContext, point: CGPoint, radius: Double, color: Color) {
    context.fill(
      Path(
        ellipseIn: CGRect(
          x: point.x - radius, y: point.y - radius,
          width: 2 * radius, height: 2 * radius)), with: .color(color))
  }

  private func line(
    _ context: GraphicsContext, a: CGPoint, b: CGPoint, color: Color,
    width: Double = 1, dash: [CGFloat] = []
  ) {
    var path = Path()
    path.move(to: a)
    path.addLine(to: b)
    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, dash: dash))
  }
}
