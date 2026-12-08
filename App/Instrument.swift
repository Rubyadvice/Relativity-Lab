import RelativityPhysics
import SwiftUI

private let classical = OrbitPreset.reference
struct Instrument: View {
  let lab: Lab
  @Binding var s: Settings
  private var orbit: Orbit { (s.compact ? OrbitPreset.compact : .mercury).orbit }
  private var clockModel: GravitationalClocks {
    GravitationalClocks(body: s.compact ? .compactStar : .earth, height: s.height)
  }
  private var gain: Double { clockModel.upperRateExcess }
  private var time: Double { -2 + 8 * s.progress }
  private var seconds: Double { s.progress * 0.2 / sqrt(Field.tide(radius: s.radius * 1000)) }
  private var angle: Double { orbit.angle(atCycle: s.progress * 8) }
  func control(
    _ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, digits: Int = 0
  ) -> some View {
    HStack {
      Text(title)
      Slider(value: value, in: range).accessibilityLabel(title)
      TextField(
        title,
        value: Binding(
          get: { value.wrappedValue },
          set: {
            if $0.isFinite { value.wrappedValue = min(range.upperBound, max(range.lowerBound, $0)) }
          }), format: .number.precision(.fractionLength(digits))
      )
      #if os(iOS)
        .keyboardType(.decimalPad)
        .textFieldStyle(.roundedBorder)
        .frame(width: 64)
      #else
        .frame(width: 72)
      #endif
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      switch lab {
      case .train:
        GlassSelection("Frame", selection: $s.trainFrame, options: [false, true]) {
          $0 ? "Train" : "Platform"
        }
        control("Train speed · v/c", $s.beta, 0...0.8, digits: 2)
      case .cloud: control("Release radius · km", $s.radius, 6372...20000)
      case .clocks:
        GlassSelection("Body", selection: $s.compact, options: [false, true]) {
          $0 ? "Compact star" : "Earth"
        }
        control("Height difference · m", $s.height, 0...10000)
        Toggle("Send pulses from upper clock", isOn: $s.reverse).toggleStyle(.switch)
      case .orbit:
        GlassSelection("Orbit", selection: $s.compact, options: [false, true]) {
          $0 ? "Compact orbit" : "Mercury"
        }
        Toggle("Overlay Newtonian orbit", isOn: $s.overlay).toggleStyle(.switch)
      }
      Canvas { context, size in
        let plot = Plot(ctx: context, w: size.width, h: size.height)
        plot.grid()
        switch lab {
        case .train: drawTrain(plot)
        case .cloud: drawCloud(plot)
        case .clocks: drawClocks(plot)
        case .orbit: drawOrbit(plot)
        }
      }.frame(height: 260).labDiagramSurface().accessibilityHidden(true)
      Text(readout).labMeasurementReadout()
      Text(note).foregroundStyle(.secondary).font(.callout)
    }
  }
  private var readout: String {
    switch lab {
    case .train:
      let dt = TrainLightning(speed: s.beta).strikeDifference(trainFrame: s.trainFrame)
      return "Frame time  " + number(time) + " yr     Front − rear strike  " + number(dt) + " yr"
    case .cloud:
      let shape = Field.cloud(radius: s.radius * 1000, seconds: seconds)
      return "τ  " + number(seconds, 1) + " s     Radial  " + number(shape.radial, 4)
        + " m     Sideways  " + number(shape.transverse, 4) + " m     Accelerometer  0 m/s²"
    case .clocks:
      let elapsed = s.progress * 86400
      let delta = elapsed * gain
      let shift = clockModel.receivedFrequencyShift(fromUpper: s.reverse)
      let shiftText =
        s.compact
        ? (shift > 0 ? "+" : "") + number(shift * 100, 3) + "%"
        : (shift > 0 ? "+" : "") + number(shift * 1e12, 3) + " ppt"
      return "Lower clock  " + number(elapsed, 2) + " s     Upper gains  "
        + (s.compact ? number(delta, 4) + " s" : number(delta * 1e9, 4) + " ns")
        + "\nReceived frequency shift  " + shiftText
    case .orbit:
      return "Radial cycles  " + number(s.progress * 8) + "     Mean advance  "
        + (s.compact
          ? number(orbit.advance * 180 / .pi) + "° / cycle"
          : number(orbit.advance * 180 / .pi * 3600 * 36525 / 87.969) + "″ / century")
    }
  }
  private var note: String {
    switch lab {
    case .train:
      "Left: a spatial slice at the selected frame time (light-years). Right: the same events in spacetime, with time increasing upward. Gold rays meet the teal observer at reception."
    case .cloud:
      "One-metre initial radii. The view magnifies changes in separation 8×. The graph shows true fractional changes over the run. Local short-time approximation near a spherical Earth."
    case .clocks:
      "Supported clocks in a spherical vacuum exterior. The pulse strips compare a steady stream after arrival, with one outgoing pulse per sender second. Playback spans one lower-clock day."
    case .orbit:
      "Face-on orbital plane in units of p = h²/GM. Gold dots mark closest approaches. The timeline advances by radial cycle. Mercury’s precession is shown at its true scale."
    }
  }
  private func drawTrain(_ p: Plot) {
    let model = TrainLightning(speed: s.beta)
    let v = s.trainFrame ? 0 : s.beta
    let x: (Double) -> Double = { 0.23 + $0 * 0.041 }
    let X: (Double) -> Double = { 0.75 + $0 * 0.049 }
    let Y: (Double) -> Double = { 0.70 - $0 * 0.093 }
    p.label("Spatial slice", 0.04, 0.09)
    p.label("Spacetime  ·  x, ct", 0.54, 0.09)
    p.line([(0.03, 0.58), (0.48, 0.58)], .gray)
    let observer = v * time
    let halfLength = 0.7 * sqrt(1 - v * v)
    let left = x(observer - halfLength)
    let right = x(observer + halfLength)
    p.line([(left, 0.55), (left, 0.45), (right, 0.45), (right, 0.55), (left, 0.55)], aqua)
    p.dot(left + 0.005, 0.565, aqua, 2)
    p.dot(right - 0.005, 0.565, aqua, 2)
    p.dot(x(observer), 0.50, aqua)
    for bolt in TrainLightning.Bolt.allCases {
      let marker = x(model.station(bolt, at: time, trainFrame: s.trainFrame))
      if marker > 0.02 && marker < 0.48 {
        p.line([(marker, 0.59), (marker, 0.64)], amber)
      }
    }
    p.line([(X(-4.5), Y(0)), (X(4.5), Y(0))], .gray)
    p.line([(X(0), Y(-2)), (X(0), Y(6))], .gray)
    p.line([(X(-2 * v), Y(-2)), (X(6 * v), Y(6))], aqua)
    for bolt in TrainLightning.Bolt.allCases {
      let strike = model.strike(bolt, trainFrame: s.trainFrame)
      let arrival = model.reception(bolt, trainFrame: s.trainFrame)
      p.line([(X(strike.x), Y(strike.t)), (X(arrival.x), Y(arrival.t))], amber)
      p.dot(X(strike.x), Y(strike.t), amber)
      p.dot(X(arrival.x), Y(arrival.t), aqua)
      if let pulse = model.lightPosition(bolt, at: time, trainFrame: s.trainFrame) {
        p.dot(x(pulse), 0.58, amber)
      }
    }
    p.line([(0.52, Y(time)), (0.98, Y(time))], .white.opacity(0.55))
    p.label("●  train observer", 0.04, 0.91, aqua)
  }
  private func drawCloud(_ p: Plot) {
    let shape = Field.cloud(radius: s.radius * 1000, seconds: seconds)
    for i in 0..<32 {
      let a = Double(i) * 2 * .pi / 32
      p.dot(
        0.24 + cos(a) * 0.09 * (1 + 8 * (shape.transverse - 1)),
        0.53 + sin(a) * 0.24 * (1 + 8 * (shape.radial - 1)), aqua, 2.6)
    }
    p.dot(0.24, 0.53, .white)
    p.label("Radial direction  ↕", 0.04, 0.1)
    p.label("Separation change", 0.52, 0.1)
    p.line([(0.52, 0.56), (0.95, 0.56)], .gray)
    for radial in [true, false] {
      p.line(
        (0...70).map { i in
          let t = Double(i) / 70 * s.progress
          let model = Field.cloud(
            radius: s.radius * 1000, seconds: t * 0.2 / sqrt(Field.tide(radius: s.radius * 1000)))
          return (0.52 + t * 0.41, 0.56 - 6 * (radial ? model.radial - 1 : model.transverse - 1))
        }, radial ? amber : aqua)
    }
    p.label("Radial", 0.54, 0.81, amber)
    p.label("Sideways", 0.72, 0.81, aqua)
  }
  private func drawClocks(_ p: Plot) {
    let lower = s.progress * 86400
    for upper in [false, true] {
      let y = upper ? 0.31 : 0.71
      let color = upper ? amber : aqua
      let elapsed = lower * (upper ? 1 + gain : 1)
      p.label(upper ? "Upper clock" : "Lower clock", 0.045, y - 0.12, color)
      p.label(number(elapsed, 6) + " s", 0.045, y + 0.03)
      let sender = upper == s.reverse
      let rate = sender ? 1 : (1 + clockModel.receivedFrequencyShift(fromUpper: s.reverse))
      // Last ten local seconds of a steady stream, phase aligned at the start of observation.
      for i in 0...12 {
        let age = (Double(i) + (elapsed * rate).truncatingRemainder(dividingBy: 1)) / rate
        if age <= 10 {
          let x = 0.93 - age * 0.054
          p.line([(x, y + 0.08), (x, y - 0.045)], color)
        }
      }
      p.label(
        sender ? "Emitted · last 10 local seconds" : "Received · last 10 local seconds", 0.39,
        y - 0.15)
    }
  }
  private func drawOrbit(_ p: Plot) {
    let scale = min(p.w * 0.32, p.h * 0.36)
    func xy(_ a: Double, _ r: Double) -> (Double, Double) {
      (0.53 + cos(a) * r * scale / p.w, 0.51 - sin(a) * r * scale / p.h)
    }
    if s.overlay, classical.points.count > 1 {
      let oneTurn = min(classical.points.count - 1, Int((2 * .pi / classical.points[1].angle).rounded()))
      p.line(
        stride(from: 0, through: oneTurn, by: 5).map {
          let q = classical.points[$0]
          return xy(q.angle, q.radius)
        }, .white.opacity(0.6))
    }
    let stepAngle = orbit.points.count > 1 ? orbit.points[1].angle : 2 * .pi
    let count = min(orbit.points.count - 1, max(0, Int(angle / stepAngle)))
    var path = stride(from: 0, through: count, by: 5).map {
      let q = orbit.points[$0]
      return xy(q.angle, q.radius)
    }
    let planet = orbit.points[count]
    let pos = xy(planet.angle, planet.radius)
    path.append(pos)
    p.line(path, aqua)
    p.dot(pos.0, pos.1, .white, 4)
    p.dot(0.53, 0.51, amber, 5)
    for a in orbit.periapses where a <= angle {
      let q = xy(a, orbit.points[0].radius)
      p.dot(q.0, q.1, amber, 2.5)
    }
    p.label("●  perihelion", 0.04, 0.09, amber)
  }
}
private struct Plot {
  let ctx: GraphicsContext, w: CGFloat, h: CGFloat
  func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }
  func grid() {
    for i in 1..<12 {
      let x = Double(i) / 12
      line([(x, 0), (x, 1)], aqua.opacity(0.09))
    }
    for i in 1..<6 {
      let y = Double(i) / 6
      line([(0, y), (1, y)], aqua.opacity(0.09))
    }
  }
  func dot(_ x: Double, _ y: Double, _ c: Color, _ r: Double = 3.5) {
    ctx.fill(
      Path(ellipseIn: CGRect(x: x * w - r, y: y * h - r, width: 2 * r, height: 2 * r)),
      with: .color(c))
  }
  func line(_ points: [(Double, Double)], _ c: Color) {
    guard let first = points.first else { return }
    var path = Path()
    path.move(to: point(first.0, first.1))
    for (x, y) in points.dropFirst() { path.addLine(to: point(x, y)) }
    ctx.stroke(path, with: .color(c), lineWidth: 1.5)
  }
  func label(_ text: String, _ x: Double, _ y: Double, _ c: Color = .white) {
    ctx.draw(Text(text).font(.caption).foregroundStyle(c), at: point(x, y), anchor: .leading)
  }
}

extension View {
  func labDiagramSurface() -> some View {
    let shape = RoundedRectangle(cornerRadius: 16)
    return self
      .background {
        LinearGradient(
          colors: [Color(red: 0.055, green: 0.090, blue: 0.125),
                   Color(red: 0.023, green: 0.038, blue: 0.063)],
          startPoint: .topLeading, endPoint: .bottomTrailing
        )
      }
      .clipShape(shape)
      .overlay { shape.strokeBorder(aqua.opacity(0.14)).allowsHitTesting(false) }
      .environment(\.colorScheme, .dark)
  }

  func labEquation() -> some View {
    font(.system(.title3, design: .serif))
      .foregroundStyle(labInk)
      .lineSpacing(4)
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
      .frame(maxWidth: .infinity, alignment: .leading)
      .textSelection(.enabled)
      .background(labInk.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
          .strokeBorder(labInk.opacity(0.18), lineWidth: 1)
          .allowsHitTesting(false)
      }
  }

  func labHighlight() -> some View {
    foregroundStyle(labWarm)
      .fontWeight(.medium)
  }

  func labMeasurementReadout() -> some View {
    font(.callout.monospacedDigit())
      .foregroundStyle(labInk)
      .textSelection(.enabled)
      .padding(.horizontal, 12)
      .padding(.vertical, 9)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(labInk.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
  }
}
