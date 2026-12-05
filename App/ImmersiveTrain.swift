import RelativityPhysics
import SwiftUI

enum TrainArtwork {
  static let image = bundledArtwork("Embankment")
  static let carriage = bundledArtwork("TrainCarriage")
  static let railAt = 0.52

  static func frame(in size: CGSize) -> CGRect {
    let aspect = 1.5
    let imageRail = 0.65
    let rail = size.height * railAt
    let height = max(size.width / aspect, rail / imageRail, (size.height - rail) / (1 - imageRail))
    let width = aspect * height
    return CGRect(x: (size.width - width) / 2, y: rail - height * imageRail, width: width, height: height)
  }
}

struct ImmersiveTrain: View {
  @Binding var speed: Double
  @Binding var platformTime: Double
  @Binding var trainFrame: Bool
  let spacetime: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    GeometryReader { viewport in
      // Map the rail in the full-pane image into each diagram's local coordinates.
      let rail = viewport.size.height * TrainArtwork.railAt
      ExperimentPages(selection: $trainFrame, pages: [false, true], label: { $0 ? "Train" : "Platform" }) { page, active in
        TrainPage(
          speed: $speed, platformTime: active ? $platformTime : .constant(platformTime),
          trainFrame: page, spacetime: spacetime,
          active: active, backdropRail: rail
        ).disabled(!active)
      }
      .background { ImmersiveBackdrop(artwork: TrainArtwork.image, artworkFrame: TrainArtwork.frame) }
    }.coordinateSpace(.named("TrainBackdrop"))
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
  }
}

private struct TrainPage: View {
  @Binding var speed: Double
  @Binding var platformTime: Double
  let trainFrame: Bool
  let spacetime: ExperimentDisplay

  let active: Bool
  let backdropRail: CGFloat

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let times = -1.5...5.5
  private var model: TrainLightning { TrainLightning(speed: speed) }
  private var passenger: Event { model.passenger(at: platformTime, trainFrame: trainFrame) }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: spacetime == .combined
            ? "Compare the scene and spacetime view at the same instant."
            : spacetime == .diagram
            ? "Follow each flash from its strike to the passenger’s worldline."
            : "Compare the strike and arrival times in the two reference frames.",
          note: spacetime == .scene
            ? "Schematic scene · distances in light-years"
            : "Time runs upward · distances in light-years",
          legend: [
            .init(label: "Strike or light pulse", icon: "bolt.fill", color: amber),
            .init(label: "Passenger or reception", icon: "circle.fill", color: aqua)
          ]
        )
        stage
      }.clipped()
      .sceneScroll(active: active) { fraction in
        playing = false
        move(by: fraction * (times.upperBound - times.lowerBound))
      }
      .environment(\.colorScheme, .dark)
      controls
    }

    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      move(by: 0.9 * dt)
      if platformTime == times.upperBound { playing = false }
    }
  }

  private var stage: some View {
    ExperimentComparison(display: spacetime, sceneTitle: "Scene", diagramTitle: "Spacetime") { diagram in
      GeometryReader { panel in
        let rail = backdropRail - panel.frame(in: .named("TrainBackdrop")).minY
        Canvas { context, size in
          if diagram {
            drawDiagram(context, size: size)
          } else {
            drawScene(context, size: size, rail: rail)
          }
        }.accessibilityHidden(true)
      }
    }.id(spacetime).transition(.opacity)
    .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: spacetime)
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 22) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Train speed · " + number(speed, 2) + "c").monospacedDigit()
          SteppedExperimentSlider(title: "Train speed", value: $speed, range: 0...0.8, step: 0.01)
        }.frame(minWidth: 130, maxWidth: 205)
        Spacer()
      }
      HStack(spacing: 16) {
        ExperimentPlayback(
          playing: playing, resetTitle: "Reset timeline",
          togglePlayback: {
            if platformTime >= times.upperBound { platformTime = times.lowerBound }
            playing.toggle()
          },
          step: {
            playing = false
            move(by: 0.1)
          },
          reset: {
            playing = false
            platformTime = times.lowerBound
          }
        )
        Slider(value: $platformTime, in: times, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Timeline")
          .accessibilityValue(number(passenger.t, 2) + " years in the selected frame")
        Text("t " + signedTime(passenger.t)).monospacedDigit().frame(
          minWidth: 105, alignment: .trailing)
      }
      HStack(alignment: .top, spacing: 24) {
        timeReadout("Strikes", color: labWarm) { model.strike($0, trainFrame: trainFrame).t }
        timeReadout("Flash arrivals", color: labInk) { model.reception($0, trainFrame: trainFrame).t }
      }
    }.experimentShelf(active: active)
  }

  private func timeReadout(
    _ title: String, color: Color, time: (TrainLightning.Bolt) -> Double
  ) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(title).font(.caption).foregroundStyle(color)
      Text("Front " + signedTime(time(.front)) + "    Rear " + signedTime(time(.rear)))
        .font(.callout.monospacedDigit())
    }.frame(maxWidth: .infinity, alignment: .leading)
  }

  private func signedTime(_ t: Double) -> String { number(abs(t) < 0.0005 ? 0 : t, 2) + " yr" }
  private func move(by increment: Double) {
    platformTime = min(times.upperBound, max(times.lowerBound, platformTime + increment))
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize, rail: CGFloat) {
    let scale = size.width / 10
    func x(_ position: Double) -> Double { size.width * 0.5 + scale * position }
    let passengerX = x(passenger.x)
    let restWidth = scale * 1.45
    let carWidth = restWidth * (trainFrame ? 1 : sqrt(1 - speed * speed))
    let imageHeight = min(112, max(30, restWidth / 3))
    // Transparent padding below the wheels lets the sprite sit directly on the rail.
    let car = CGRect(
      x: passengerX - carWidth / 2, y: rail - imageHeight * 0.88,
      width: carWidth, height: imageHeight
    )
    if let artwork = TrainArtwork.carriage {
      context.draw(context.resolve(artwork), in: car)
    } else {
      let body = car.insetBy(dx: 0, dy: imageHeight * 0.18)
      context.fill(
        Path(roundedRect: body, cornerRadius: 5),
        with: .color(Color(red: 0.08, green: 0.29, blue: 0.31))
      )
    }
    let pulseY = car.minY + imageHeight * 0.40
    let passengerPosition = CGPoint(x: passengerX, y: pulseY)
    context.drawDot(at: passengerPosition, radius: 7, color: .black.opacity(0.72))
    context.drawDot(at: passengerPosition, radius: 4.5, color: aqua)
    for bolt in TrainLightning.Bolt.allCases {
      let strike = model.strike(bolt, trainFrame: trainFrame)
      let arrival = model.reception(bolt, trainFrame: trainFrame)
      let markerX = x(model.station(bolt, at: passenger.t, trainFrame: trainFrame))
      let base = CGPoint(x: markerX, y: rail)
      context.drawLine(from: base, to: CGPoint(x: markerX, y: rail + 16), color: amber, width: 1)
      context.drawLabel(
        bolt == .front ? "Front strike site" : "Rear strike site",
        at: CGPoint(x: markerX, y: rail + 30), color: amber, anchor: .center)
      if (0...0.25).contains(passenger.t - strike.t) {
        var flash = Path()
        flash.move(to: CGPoint(x: markerX + 24, y: rail - 175))
        flash.addLine(to: CGPoint(x: markerX - 13, y: rail - 110))
        flash.addLine(to: CGPoint(x: markerX + 8, y: rail - 122))
        flash.addLine(to: base)
        context.stroke(flash, with: .color(amber.opacity(0.15)), lineWidth: 9)
        context.stroke(flash, with: .color(amber.opacity(0.75)), lineWidth: 3)
        context.stroke(flash, with: .color(.white), lineWidth: 0.9)
      }
      if let position = model.lightPosition(bolt, at: passenger.t, trainFrame: trainFrame) {
        context.drawDot(at: CGPoint(x: x(position), y: pulseY), radius: 5, color: amber)
      }
      if (0...0.20).contains(passenger.t - arrival.t) {
        context.stroke(
          Path(ellipseIn: CGRect(x: passengerX - 12, y: pulseY - 12, width: 24, height: 24)),
          with: .color(aqua), lineWidth: 2)
      }
    }
  }

  private func drawDiagram(_ context: GraphicsContext, size: CGSize) {
    let top = 120.0
    let bottom = max(top + 100, size.height - 55)
    func point(_ x: Double, _ t: Double) -> CGPoint {
      CGPoint(x: size.width * (0.5 + x / 10), y: bottom - (bottom - top) * (t + 1.5) / 7)
    }
    for x in -4...4 {
      context.drawLine(
        from: point(Double(x), -1.5), to: point(Double(x), 5.5),
        color: .white.opacity(x == 0 ? 0.35 : 0.1), width: 1)
    }
    for year in -1...5 {
      context.drawLine(
        from: point(-4.5, Double(year)), to: point(4.5, Double(year)),
        color: .white.opacity(year == 0 ? 0.35 : 0.1), width: 1)
    }
    context.drawLabel("x (light-years)", at: point(4, -1.3), color: .secondary, anchor: .center)
    context.drawLabel("t (years)", at: point(-4, 5.3), color: .secondary, anchor: .center)
    let start = model.passenger(at: times.lowerBound, trainFrame: trainFrame)
    let end = model.passenger(at: times.upperBound, trainFrame: trainFrame)
    context.drawLine(from: point(start.x, start.t), to: point(end.x, end.t), color: aqua, width: 2)
    context.drawLine(
      from: point(-4.5, passenger.t), to: point(4.5, passenger.t),
      color: .white.opacity(0.42), width: 1)
    for bolt in TrainLightning.Bolt.allCases {
      let emission = model.strike(bolt, trainFrame: trainFrame)
      let arrival = model.reception(bolt, trainFrame: trainFrame)
      let emissionPoint = point(emission.x, emission.t)
      let arrivalPoint = point(arrival.x, arrival.t)
      context.drawLine(from: emissionPoint, to: arrivalPoint, color: amber.opacity(0.7), width: 1.8)
      context.drawDot(at: emissionPoint, radius: 5, color: amber)
      context.drawDot(at: arrivalPoint, radius: 4, color: aqua)
      context.drawLabel(
        bolt == .front ? "Front strike" : "Rear strike",
        at: CGPoint(x: emissionPoint.x, y: emissionPoint.y + 17), color: amber, anchor: .center)
      if let position = model.lightPosition(bolt, at: passenger.t, trainFrame: trainFrame) {
        context.drawDot(at: point(position, passenger.t), radius: 6, color: amber)
      }
    }
    context.drawDot(at: point(passenger.x, passenger.t), radius: 6, color: aqua)
  }
}
