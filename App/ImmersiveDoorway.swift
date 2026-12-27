import RelativityPhysics
import SwiftUI

enum DoorwayView: String, CaseIterable {
  case couch, tunnel, ship

  var title: String {
    switch self {
    case .couch: "Turn a couch"
    case .tunnel: "Tunnel’s view"
    case .ship: "Ship’s view"
    }
  }
}

struct ImmersiveDoorway: View {
  @AppStorage("doorwayView") private var view = DoorwayView.couch
  @AppStorage("doorwaySpeed") private var speed = 0.6
  @AppStorage("doorwayTurn") private var turn = 0.0
  @AppStorage("doorwayTime") private var time = 0.0
  let spacetime: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    ExperimentPages(selection: $view, pages: DoorwayView.allCases, label: \.title) { page, active in
      Group {
        if page == .couch {
          CouchPage(progress: $turn, display: spacetime, active: active)
        } else {
          TunnelPage(
            speed: $speed, time: $time, shipFrame: page == .ship, display: spacetime,
            active: active)
        }
      }.disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: SpaceArtwork.starfield) }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
  }
}

private struct CouchPage: View {
  /// The first part of the motion turns the couch. The rest carries it through the doorway.
  @Binding var progress: Double
  let display: ExperimentDisplay
  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let turning = 0.65
  private var model: TurningCouch { TurningCouch(angle: min(1, progress / turning) * .pi / 2) }
  private var carried: Double { max(0, (progress - turning) / (1 - turning)) }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: "Turning the couch narrows it across the doorway. Nothing is crushed.",
          scrollHint: isTouchPlatform ? "Drag vertically to turn it." : "Scroll to turn it.",
          note: "Seen from above · couch 2.0 m × 0.8 m · doorway 1.0 m",
          legend: [
            .init(label: "Room needed", icon: "arrow.left.and.right", color: amber),
            .init(label: "Couch", icon: "sofa.fill", color: aqua),
          ])
        ExperimentComparison(display: display, sceneTitle: "Scene", diagramTitle: "Geometry") {
          diagram in
          Canvas { context, size in
            if diagram { drawShadow(context, size: size) } else { drawRoom(context, size: size) }
          }.accessibilityHidden(true)
        }.id(display).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: display)
        .sceneScroll(active: active) { move(by: $0) }
      controls
    }
    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      progress = min(1, progress + dt / 6)
      if progress == 1 { playing = false }
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 14) {
        ExperimentPlayback(
          playing: playing,
          togglePlayback: {
            if progress >= 1 { progress = 0 }
            playing.toggle()
          },
          step: { move(by: 0.05) },
          reset: {
            playing = false
            progress = 0
          })
        Slider(value: $progress, in: 0...1, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Turn and carry the couch")
          .accessibilityValue(number(model.angle * 180 / .pi, 0) + " degrees")
        Text(number(model.angle * 180 / .pi, 0) + "°").monospacedDigit()
          .frame(width: 48, alignment: .trailing)
      }
      HStack(alignment: .top, spacing: 24) {
        ExperimentReading("Couch length", "2.00 m", color: labInk)
        ExperimentReading("Room needed", number(model.width) + " m", color: labWarm)
        ExperimentReading("Doorway", model.fits ? "Fits" : "Too wide")
      }
      Text(
        "A change of speed is a turn too, between space and time. Swipe to a ship that fits a tunnel shorter than itself."
      ).font(.caption).foregroundStyle(.secondary)
    }.experimentShelf(active: active)
  }

  private func move(by amount: Double) {
    playing = false
    progress = min(1, max(0, progress + amount))
  }

  private func couchPath(center: CGPoint, scale: Double) -> Path {
    let shape = CGRect(
      x: -TurningCouch.length / 2, y: -TurningCouch.depth / 2,
      width: TurningCouch.length, height: TurningCouch.depth)
    var path = Path(roundedRect: shape, cornerRadius: 0.12)
    path.addRoundedRect(
      in: CGRect(x: shape.minX + 0.16, y: shape.minY + 0.22, width: shape.width - 0.32, height: 0.5),
      cornerSize: CGSize(width: 0.08, height: 0.08))
    path.move(to: CGPoint(x: 0, y: shape.minY + 0.22))
    path.addLine(to: CGPoint(x: 0, y: shape.minY + 0.72))
    return path.applying(
      CGAffineTransform(translationX: center.x, y: center.y).scaledBy(x: scale, y: scale)
        .rotated(by: model.angle))
  }

  private func drawRoom(_ context: GraphicsContext, size: CGSize) {
    // Leave room for the couch on both sides of the wall, plus the ruler and its label.
    let wall = size.height * 0.46
    let scale = min(size.width / 4.6, wall / 2.3, (size.height - wall - 36) / 2.55)
    let middle = size.width / 2
    let half = TurningCouch.doorway / 2 * scale
    let start = wall + 1.35 * scale
    let center = CGPoint(x: middle, y: start - carried * 2.5 * scale)
    for side in [-1.0, 1.0] {
      let edge = middle + side * half
      let end = middle + side * size.width / 2
      context.fill(
        Path(CGRect(x: min(edge, end), y: wall - 6, width: abs(end - edge), height: 12)),
        with: .color(.white.opacity(0.42)))
    }
    let couch = couchPath(center: center, scale: scale)
    context.fill(couch, with: .color(aqua.opacity(0.28)))
    context.stroke(couch, with: .color(aqua), lineWidth: 2)

    let reach = model.width / 2 * scale
    let color = model.fits ? aqua : amber
    let ruler = start + 1.2 * scale
    for side in [-1.0, 1.0] {
      let x = middle + side * reach
      context.drawLine(
        from: CGPoint(x: x, y: wall + 8), to: CGPoint(x: x, y: ruler + 6),
        color: color.opacity(0.55), width: 1, dash: [4, 4])
    }
    context.drawLine(
      from: CGPoint(x: middle - reach, y: ruler), to: CGPoint(x: middle + reach, y: ruler),
      color: color, width: 2.5)
    context.drawLabel(
      "Room needed " + number(model.width) + " m",
      at: CGPoint(x: middle, y: ruler + 15), color: color, anchor: .center)
    context.drawLabel(
      "Doorway 1.00 m", at: CGPoint(x: middle + half + 12, y: wall - 18), color: .white)
  }

  /// The couch's long side as an arrow of fixed length whose shadow shrinks.
  private func drawShadow(_ context: GraphicsContext, size: CGSize) {
    let radius = min(size.width * 0.34, size.height * 0.52)
    let origin = CGPoint(x: (size.width - radius) / 2, y: size.height * 0.80)
    let tip = CGPoint(
      x: origin.x + radius * cos(model.angle), y: origin.y - radius * sin(model.angle))
    var arc = Path()
    arc.addArc(
      center: origin, radius: radius, startAngle: .zero, endAngle: .degrees(-90), clockwise: true)
    context.stroke(
      arc, with: .color(.white.opacity(0.4)), style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
    context.drawLine(
      from: origin, to: CGPoint(x: origin.x + radius * 1.15, y: origin.y),
      color: .white.opacity(0.35), width: 1)
    context.drawLine(
      from: origin, to: CGPoint(x: origin.x, y: origin.y - radius * 1.15),
      color: .white.opacity(0.35), width: 1)
    context.drawLine(
      from: tip, to: CGPoint(x: tip.x, y: origin.y), color: amber.opacity(0.6), width: 1,
      dash: [4, 4])
    context.drawLine(from: origin, to: CGPoint(x: tip.x, y: origin.y), color: amber, width: 5)
    context.drawLine(from: origin, to: tip, color: aqua, width: 3)
    context.drawDot(at: tip, radius: 5, color: aqua)
    context.drawLabel(
      "Always 2 m", at: CGPoint(x: tip.x + 10, y: tip.y - 10), color: aqua)
    context.drawLabel(
      "Shadow " + number(TurningCouch.length * cos(model.angle)) + " m",
      at: CGPoint(x: origin.x, y: origin.y + 18), color: amber)
    context.drawLabel(
      "Across", at: CGPoint(x: origin.x + radius * 1.15 + 6, y: origin.y), color: .secondary)
    context.drawLabel(
      "Through", at: CGPoint(x: origin.x, y: origin.y - radius * 1.15 - 10), color: .secondary,
      anchor: .center)
  }
}

private struct TunnelPage: View {
  @Binding var speed: Double
  @Binding var time: Double
  let shipFrame: Bool
  let display: ExperimentDisplay
  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let times = -1.5...1.5
  /// A 100 m ship: one model time unit is the light travel time over its rest length.
  private let meters = 100.0
  private var nanoseconds: Double { meters / Field.c * 1e9 }
  private var model: TunnelShip { TunnelShip(speed: speed) }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: subtitle,
          note: display == .scene
            ? "Both doors blink shut once, together on the tunnel’s clocks"
            : "Time runs upward · the ship’s whole history is its worldtube",
          legend: [
            .init(label: "Ship", icon: "airplane", color: aqua),
            .init(label: "Tunnel doors", icon: "door.left.hand.closed", color: amber),
          ])
        ExperimentComparison(display: display, sceneTitle: "Scene", diagramTitle: "Spacetime") {
          diagram in
          Canvas { context, size in
            if diagram { drawSpacetime(context, size: size) } else { drawScene(context, size: size) }
          }.accessibilityHidden(true)
        }.id(display).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: display)
        .sceneScroll(active: active) { move(by: $0 * 3) }
      controls
    }
    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      time = min(times.upperBound, time + 0.45 * dt)
      if time == times.upperBound { playing = false }
    }
  }

  private var subtitle: String {
    if shipFrame {
      return model.clearsDoors
        ? "On board, the tunnel is short, but its far door shuts first, so nothing is hit."
        : "On board, the tunnel is the short one. Below 0.60c each door closes on the ship."
    }
    return model.clearsDoors
      ? "By the tunnel’s clocks, the ship is short enough to be shut inside."
      : "The ship is still too long. Go faster than 0.60c to fit it inside."
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Relative speed · " + number(speed) + "c").monospacedDigit()
        SteppedExperimentSlider(title: "Relative speed", value: $speed, range: 0...0.9, step: 0.01)
      }.frame(maxWidth: 260)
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
          .accessibilityValue(clock(time))
        Text(clock(time)).monospacedDigit().frame(width: 78, alignment: .trailing)
      }
      HStack(alignment: .top, spacing: 24) {
        ExperimentReading(
          "Ship", length(model.shipLength(shipFrame: shipFrame)), color: labInk)
        ExperimentReading(
          "Tunnel", length(model.tunnelLength(shipFrame: shipFrame)), color: labWarm)
        ExperimentReading(
          "Exit / entry door",
          clock(model.closing(.exit, shipFrame: shipFrame).t) + " / "
            + clock(model.closing(.entry, shipFrame: shipFrame).t))
      }
      if display != .scene {
        let cut = model.slantedCut
        Text(
          shipFrame
            ? "The slanted cut is the tunnel’s “now”. On paper it looks \(length(cut.drawn)) long, but paper adds squares. Spacetime subtracts the time part, so it measures \(length(cut.measured))."
            : "The level cut is the tunnel’s “now”. The slanted line is the ship’s “now”, which places the two door closings at different times."
        ).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
    }.experimentShelf(active: active)
  }

  private func length(_ value: Double) -> String { number(value * meters, 0) + " m" }
  private func clock(_ value: Double) -> String {
    let rounded = (value * nanoseconds).rounded()
    return number(rounded == 0 ? 0 : rounded, 0) + " ns"
  }

  private func move(by amount: Double) {
    playing = false
    time = min(times.upperBound, max(times.lowerBound, time + amount))
  }

  private func doorClosed(_ door: TunnelShip.Door) -> Bool {
    abs(time - model.closing(door, shipFrame: shipFrame).t) < 0.03
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize) {
    let scale = min(size.width / 3, 380)
    func x(_ position: Double) -> Double { size.width / 2 + position * scale }
    let axis = size.height * 0.56
    let tall = min(56, size.height * 0.16)
    let tunnel = model.tunnelLength(shipFrame: shipFrame)
    let tunnelX = model.tunnelCenter(at: time, shipFrame: shipFrame)
    let bore = CGRect(
      x: x(tunnelX - tunnel / 2), y: axis - tall, width: tunnel * scale, height: 2 * tall)
    context.fill(Path(bore), with: .color(amber.opacity(0.10)))
    for y in [bore.minY, bore.maxY] {
      context.drawLine(
        from: CGPoint(x: bore.minX, y: y), to: CGPoint(x: bore.maxX, y: y), color: amber, width: 3)
    }

    let ship = model.shipLength(shipFrame: shipFrame) * scale
    let shipX = x(model.shipCenter(at: time, shipFrame: shipFrame))
    let height = tall * 0.8
    var hull = Path()
    hull.move(to: CGPoint(x: 0.5, y: 0))
    hull.addQuadCurve(to: CGPoint(x: 0.1, y: -0.5), control: CGPoint(x: 0.36, y: -0.5))
    hull.addLine(to: CGPoint(x: -0.5, y: -0.42))
    hull.addLine(to: CGPoint(x: -0.44, y: 0))
    hull.addLine(to: CGPoint(x: -0.5, y: 0.42))
    hull.addLine(to: CGPoint(x: 0.1, y: 0.5))
    hull.addQuadCurve(to: CGPoint(x: 0.5, y: 0), control: CGPoint(x: 0.36, y: 0.5))
    let placed = hull.applying(
      CGAffineTransform(translationX: shipX, y: axis).scaledBy(x: ship, y: height))
    context.fill(placed, with: .color(Color(red: 0.12, green: 0.24, blue: 0.36)))
    context.stroke(placed, with: .color(aqua), lineWidth: 2)
    for window in -2...2 {
      context.fill(
        Path(
          ellipseIn: CGRect(
            x: shipX + Double(window) * 0.13 * ship - 0.025 * ship, y: axis - 5,
            width: 0.05 * ship, height: 10)),
        with: .color(aqua.opacity(0.85)))
    }

    for door in TunnelShip.Door.allCases {
      let edge = door == .entry ? bore.minX : bore.maxX
      let closed = doorClosed(door)
      let color: Color = closed && !model.clearsDoors ? .red : amber
      if closed {
        context.drawLine(
          from: CGPoint(x: edge, y: bore.minY), to: CGPoint(x: edge, y: bore.maxY),
          color: color, width: 6)
      } else {
        for (from, to) in [(bore.minY, bore.minY - tall * 0.5), (bore.maxY, bore.maxY + tall * 0.5)] {
          context.drawLine(
            from: CGPoint(x: edge, y: from), to: CGPoint(x: edge, y: to), color: color, width: 4)
        }
      }
    }
    context.drawLabel(
      "Tunnel " + length(tunnel), at: CGPoint(x: bore.midX, y: bore.minY - tall * 0.5 - 14),
      color: amber, anchor: .center)
    context.drawLabel(
      "Ship " + length(model.shipLength(shipFrame: shipFrame)),
      at: CGPoint(x: shipX, y: bore.maxY + tall * 0.5 + 14), color: aqua, anchor: .center)
  }

  private func drawSpacetime(_ context: GraphicsContext, size: CGSize) {
    // One scale for both axes keeps light at 45° and slanted lengths honest.
    let top = 20.0
    let bottom = size.height - 26
    let scale = min(size.width / 3.2, (bottom - top) / 2.4)
    let middle = CGPoint(x: size.width / 2, y: (top + bottom) / 2)
    func point(_ x: Double, _ t: Double) -> CGPoint {
      CGPoint(x: middle.x + x * scale, y: middle.y - t * scale)
    }
    let reach = 1.2
    context.drawLine(
      from: point(-1.5, 0), to: point(1.5, 0), color: .white.opacity(0.22), width: 1)
    context.drawLine(
      from: point(0, -reach), to: point(0, reach), color: .white.opacity(0.22), width: 1)
    for sign in [-1.0, 1.0] {
      context.drawLine(
        from: point(-reach * sign, -reach), to: point(reach * sign, reach),
        color: .yellow.opacity(0.35), width: 1, dash: [5, 5])
    }
    context.drawLabel("Light", at: point(shipFrame ? 1.0 : -1.0, 1.14), color: .yellow.opacity(0.7), anchor: .center)
    context.drawLabel("time ↑", at: point(0.03, reach), color: .secondary)
    context.drawLabel("space →", at: point(1.5, -0.07), color: .secondary, anchor: .trailing)

    let half = model.shipLength(shipFrame: shipFrame) / 2
    let low = model.shipCenter(at: -reach, shipFrame: shipFrame)
    let high = model.shipCenter(at: reach, shipFrame: shipFrame)
    var tube = Path()
    tube.move(to: point(low - half, -reach))
    tube.addLine(to: point(low + half, -reach))
    tube.addLine(to: point(high + half, reach))
    tube.addLine(to: point(high - half, reach))
    tube.closeSubpath()
    context.fill(tube, with: .color(aqua.opacity(0.17)))
    context.stroke(tube, with: .color(aqua.opacity(0.7)), lineWidth: 1.5)

    let wall = model.tunnelLength(shipFrame: shipFrame) / 2
    for side in [-1.0, 1.0] {
      context.drawLine(
        from: point(model.tunnelCenter(at: -reach, shipFrame: shipFrame) + side * wall, -reach),
        to: point(model.tunnelCenter(at: reach, shipFrame: shipFrame) + side * wall, reach),
        color: amber.opacity(0.75), width: 1.5)
    }

    // The other observer's "now" through the shared center: slope +v or −v.
    let slope = shipFrame ? -speed : speed
    context.drawLine(
      from: point(-1.4, -1.4 * slope), to: point(1.4, 1.4 * slope),
      color: .white.opacity(0.4), width: 1, dash: [4, 4])
    if shipFrame {
      context.drawLine(from: point(-0.5, -0.5 * slope), to: point(0.5, 0.5 * slope), color: .white, width: 4)
    } else {
      context.drawLine(from: point(-half, 0), to: point(half, 0), color: .white, width: 4)
    }
    context.drawLabel(
      shipFrame ? "Tunnel’s now" : "Ship’s now",
      at: point(shipFrame ? -1.4 : 1.4, abs(1.4 * slope) + 0.08), color: .white,
      anchor: shipFrame ? .leading : .trailing)
    for door in TunnelShip.Door.allCases {
      let event = model.closing(door, shipFrame: shipFrame)
      context.drawDot(
        at: point(event.x, event.t), radius: doorClosed(door) ? 9 : 5.5,
        color: model.clearsDoors ? amber : .red, outline: .black.opacity(0.6))
    }
    if abs(time) <= reach {
      context.drawLine(
        from: point(-1.5, time), to: point(1.5, time), color: aqua.opacity(0.55), width: 1)
    }
  }
}

/// A labeled value in an experiment's control shelf.
struct ExperimentReading: View {
  let label: String
  let value: String
  let color: Color

  init(_ label: String, _ value: String, color: Color = .primary) {
    self.label = label
    self.value = value
    self.color = color
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Text(label).font(.caption).foregroundStyle(color)
      Text(value).font(.callout.monospacedDigit().weight(.medium))
        .minimumScaleFactor(0.7).lineLimit(1)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }
}
