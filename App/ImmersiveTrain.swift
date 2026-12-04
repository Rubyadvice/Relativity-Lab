import Combine
import RelativityPhysics
import SwiftUI

enum TrainArtwork {
  static let image = bundledArtwork("Embankment")
}

struct ImmersiveTrain: View {
  @Binding var speed: Double
  @Binding var platformTime: Double
  @Binding var trainFrame: Bool
  @Binding var spacetime: Bool
  let fromReader: Bool
  let close: () -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let playback = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
  private let times = -1.5...5.5
  private var model: TrainLightning { TrainLightning(speed: speed) }
  private var passenger: Event { model.passenger(at: platformTime, trainFrame: trainFrame) }

  var body: some View {
    VStack(spacing: 0) {
      ZStack(alignment: .topLeading) {
        stage
        ExperimentHeader(
          title: "Lightning and the train",
          subtitle: spacetime
            ? "Follow each flash from its strike to the passenger’s worldline."
            : "Scrub through the strikes, then compare the two observers’ clocks.",
          fromReader: fromReader, close: close
        ).padding(28)
        VStack {
          Spacer()
          HStack(spacing: 15) {
            Label("Strike or light pulse", systemImage: "bolt.fill").foregroundStyle(amber)
            Label("Passenger or reception", systemImage: "circle.fill").foregroundStyle(aqua)
            Spacer()
            Text(spacetime ? "Time runs upward" : "Schematic scene · distances in light-years")
              .foregroundStyle(.secondary)
          }.font(.caption)
        }.padding(.horizontal, 28).padding(.bottom, 16).allowsHitTesting(false)
      }.clipped()
      Divider()
      controls
    }
    .background(Color(red: 0.035, green: 0.055, blue: 0.076))
    .onExitCommand(perform: close)
    .onChange(of: reduceMotion) { playing = false }
    .onReceive(playback) { _ in
      guard playing else { return }
      move(by: 0.03)
      if platformTime == times.upperBound { playing = false }
    }
  }

  private var stage: some View {
    ZStack {
      Color(red: 0.025, green: 0.044, blue: 0.07)
      Canvas { context, size in
        if spacetime { drawDiagram(context, size: size) } else { drawScene(context, size: size) }
      }.id(spacetime).transition(.opacity).accessibilityHidden(true)
      LinearGradient(
        colors: [.black.opacity(0.72), .clear, .clear, .black.opacity(0.48)],
        startPoint: .top, endPoint: .bottom
      ).allowsHitTesting(false)
    }
    .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: spacetime)
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 22) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Train speed · " + number(speed, 2) + "c").monospacedDigit()
          Slider(value: $speed, in: 0...0.8, step: 0.01).accessibilityLabel("Train speed")
        }.frame(minWidth: 130, maxWidth: 205)
        Spacer()
        Picker("Reference frame", selection: $trainFrame) {
          Text("Platform").tag(false)
          Text("Train").tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 170)
        Picker("Display", selection: $spacetime) {
          Text("Scene").tag(false)
          Text("Spacetime").tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 180)
      }
      HStack(spacing: 16) {
        Button {
          if platformTime >= times.upperBound { platformTime = times.lowerBound }
          playing.toggle()
        } label: {
          Label(playing ? "Pause" : "Play", systemImage: playing ? "pause.fill" : "play.fill")
        }.disabled(reduceMotion).keyboardShortcut(.space, modifiers: [])
        Button("Step") {
          playing = false
          move(by: 0.1)
        }.keyboardShortcut(.rightArrow, modifiers: [])
        Button("Reset timeline") {
          playing = false
          platformTime = times.lowerBound
        }
        Slider(value: $platformTime, in: times, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Timeline")
          .accessibilityValue(number(passenger.t, 2) + " years in the selected frame")
        Text("t " + signedTime(passenger.t)).monospacedDigit().frame(
          minWidth: 105, alignment: .trailing)
      }
      HStack(alignment: .top, spacing: 24) {
        timeReadout("Strikes", color: amber) { model.strike($0, trainFrame: trainFrame).t }
        timeReadout("Flash arrivals", color: aqua) { model.reception($0, trainFrame: trainFrame).t }
      }
    }.padding(.horizontal, 28).padding(.vertical, 16)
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
    platformTime = min(times.upperBound, platformTime + increment)
  }

  private func drawScene(_ context: GraphicsContext, size: CGSize) {
    let rail = size.height * 0.65
    if let image = TrainArtwork.image {
      let width = max(size.width, size.height * 1.5)
      let height = width / 1.5
      context.draw(
        context.resolve(image),
        in: CGRect(
          x: (size.width - width) / 2,
          y: rail - height * 0.65, width: width, height: height))
    }
    let scale = size.width / 10
    func x(_ position: Double) -> Double { size.width * 0.5 + scale * position }
    let passengerX = x(passenger.x)
    let carWidth = scale * 1.45 * (trainFrame ? 1 : sqrt(1 - speed * speed))
    let car = CGRect(x: passengerX - carWidth / 2, y: rail - 61, width: carWidth, height: 51)
    let outline = Path(roundedRect: car, cornerRadius: 8)
    context.fill(
      outline,
      with: .linearGradient(
        Gradient(colors: [Color(white: 0.38), Color(red: 0.1, green: 0.17, blue: 0.22)]),
        startPoint: CGPoint(x: car.midX, y: car.minY), endPoint: CGPoint(x: car.midX, y: car.maxY)))
    context.stroke(outline, with: .color(.white.opacity(0.45)))
    let windowWidth = carWidth / 8
    for index in -2...2 {
      let window = CGRect(
        x: passengerX + Double(index) * carWidth / 5 - windowWidth / 2,
        y: car.minY + 10, width: windowWidth, height: 18)
      context.fill(Path(roundedRect: window, cornerRadius: 2), with: .color(amber.opacity(0.55)))
    }
    for direction in [-1.0, 1.0] {
      dot(
        context, at: CGPoint(x: passengerX + direction * carWidth * 0.31, y: rail - 9),
        radius: 7, color: .black)
    }
    let pulseY = rail - 43
    dot(context, at: CGPoint(x: passengerX, y: pulseY), radius: 5, color: aqua)
    for bolt in TrainLightning.Bolt.allCases {
      let strike = model.strike(bolt, trainFrame: trainFrame)
      let arrival = model.reception(bolt, trainFrame: trainFrame)
      let markerX = x(model.station(bolt, at: passenger.t, trainFrame: trainFrame))
      let base = CGPoint(x: markerX, y: rail)
      line(context, from: base, to: CGPoint(x: markerX, y: rail + 16), color: amber)
      label(
        context, bolt == .front ? "Front strike site" : "Rear strike site",
        at: CGPoint(x: markerX, y: rail + 30), color: amber)
      if (0...0.25).contains(passenger.t - strike.t) {
        var flash = Path()
        flash.move(to: CGPoint(x: markerX + 24, y: rail - 175))
        flash.addLine(to: CGPoint(x: markerX - 13, y: rail - 110))
        flash.addLine(to: CGPoint(x: markerX + 8, y: rail - 122))
        flash.addLine(to: base)
        context.stroke(flash, with: .color(amber), lineWidth: 3)
      }
      if let position = model.lightPosition(bolt, at: passenger.t, trainFrame: trainFrame) {
        dot(context, at: CGPoint(x: x(position), y: pulseY), radius: 5, color: amber)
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
      line(
        context, from: point(Double(x), -1.5), to: point(Double(x), 5.5),
        color: .white.opacity(x == 0 ? 0.35 : 0.1))
    }
    for year in -1...5 {
      line(
        context, from: point(-4.5, Double(year)), to: point(4.5, Double(year)),
        color: .white.opacity(year == 0 ? 0.35 : 0.1))
    }
    label(context, "x (light-years)", at: point(4, -1.3), color: .secondary)
    label(context, "t (years)", at: point(-4, 5.3), color: .secondary)
    let start = model.passenger(at: times.lowerBound, trainFrame: trainFrame)
    let end = model.passenger(at: times.upperBound, trainFrame: trainFrame)
    line(context, from: point(start.x, start.t), to: point(end.x, end.t), color: aqua, width: 2)
    line(
      context, from: point(-4.5, passenger.t), to: point(4.5, passenger.t),
      color: .white.opacity(0.42))
    for bolt in TrainLightning.Bolt.allCases {
      let emission = model.strike(bolt, trainFrame: trainFrame)
      let arrival = model.reception(bolt, trainFrame: trainFrame)
      let emissionPoint = point(emission.x, emission.t)
      let arrivalPoint = point(arrival.x, arrival.t)
      line(context, from: emissionPoint, to: arrivalPoint, color: amber.opacity(0.7), width: 1.8)
      dot(context, at: emissionPoint, radius: 5, color: amber)
      dot(context, at: arrivalPoint, radius: 4, color: aqua)
      label(
        context, bolt == .front ? "Front strike" : "Rear strike",
        at: CGPoint(x: emissionPoint.x, y: emissionPoint.y + 17), color: amber)
      if let position = model.lightPosition(bolt, at: passenger.t, trainFrame: trainFrame) {
        dot(context, at: point(position, passenger.t), radius: 6, color: amber)
      }
    }
    dot(context, at: point(passenger.x, passenger.t), radius: 6, color: aqua)
  }

  private func line(
    _ context: GraphicsContext, from a: CGPoint, to b: CGPoint,
    color: Color, width: Double = 1
  ) {
    var path = Path()
    path.move(to: a)
    path.addLine(to: b)
    context.stroke(path, with: .color(color), lineWidth: width)
  }

  private func dot(_ context: GraphicsContext, at point: CGPoint, radius: Double, color: Color) {
    let bounds = CGRect(
      x: point.x - radius, y: point.y - radius, width: 2 * radius, height: 2 * radius)
    context.fill(Path(ellipseIn: bounds), with: .color(color))
  }

  private func label(_ context: GraphicsContext, _ text: String, at point: CGPoint, color: Color) {
    context.draw(Text(text).font(.caption.weight(.semibold)).foregroundStyle(color), at: point)
  }
}
