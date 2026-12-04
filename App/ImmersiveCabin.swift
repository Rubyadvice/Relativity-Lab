import Combine
import RelativityPhysics
import SwiftUI

enum CabinArtwork {
  static let image = bundledArtwork("Cabin")
}

struct ImmersiveCabin: View {
  @Binding var freeFall: Bool
  @Binding var elapsed: Double
  @Binding var geometry: Bool
  let fromReader: Bool
  let close: () -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
  private let timer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
  private let magnification = 100.0
  private static let particles: [SIMD3<Double>] = {
    // Evenly distribute a shell, then place a second set of beads through the volume.
    func points(count: Int, interior: Bool) -> [SIMD3<Double>] {
      (0..<count).map { index in
        let fraction = (Double(index) + 0.5) / Double(count)
        let y = 1 - 2 * fraction
        let longitude = Double(index) * .pi * (3 - sqrt(5))
        let ring = sqrt(1 - y * y)
        let radius =
          interior ? pow((Double((index * 37) % count) + 0.5) / Double(count), 1.0 / 3) : 1
        return SIMD3(cos(longitude) * ring, y, sin(longitude) * ring) * radius
      }
    }
    return (points(count: 180, interior: false) + points(count: 72, interior: true))
      .sorted { $0.z < $1.z }
  }()
  private var model: FallingCabin { FallingCabin(freeFall: freeFall) }
  private var sample: FallingCabin.Sample { model.sample(at: elapsed) }

  var body: some View {
    VStack(spacing: 0) {
      ZStack(alignment: .topLeading) {
        Color(red: 0.028, green: 0.055, blue: 0.075)
        Canvas { context, size in
          if geometry { drawGeometry(context, size: size) } else { drawCabin(context, size: size) }
        }.id(geometry).transition(.opacity).accessibilityHidden(true)
        LinearGradient(
          colors: [.black.opacity(0.65), .clear, .clear],
          startPoint: .top, endPoint: .bottom
        ).allowsHitTesting(false)
        ExperimentHeader(
          title: "The Falling Cabin",
          subtitle: freeFall
            ? "The accelerometer reads zero. Watch the particle sphere stretch vertically and squeeze sideways."
            : "The support holds the cabin up while the released beads fall.",
          fromReader: fromReader, close: close
        ).padding(28)
        VStack {
          Spacer()
          Text(
            geometry
              ? (freeFall
                ? "Bead paths · time runs upward · changes magnified 100×"
                : "Bead paths · time runs upward")
              : freeFall
                ? "Dashed circle · initial shape    |    Shape changes magnified 100×"
                : "Uniform local gravity · shared downward motion"
          )
          .font(.caption).foregroundStyle(.secondary)
          .padding(8).background(.black.opacity(0.65), in: Capsule())
        }.padding(20).allowsHitTesting(false)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: geometry)
      Divider()
      controls
    }
    .background(Color(red: 0.035, green: 0.055, blue: 0.076))
    .onExitCommand(perform: close)
    .onChange(of: reduceMotion) { playing = false }
    .onChange(of: freeFall) {
      elapsed = 0
      playing = false
    }
    .onReceive(timer) { _ in
      guard playing else { return }
      advance(model.duration / 180)
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 18) {
        Picker("Cabin state", selection: $freeFall) {
          Text("Supported").tag(false)
          Text("Free fall").tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 190)
        Picker("Display", selection: $geometry) {
          Text("Cabin").tag(false)
          Text("Geometry").tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 175)
        Spacer()
        Text("Earth model · 7,000 km from centre").foregroundStyle(.secondary)
      }
      HStack(spacing: 14) {
        Button {
          if elapsed >= model.duration { elapsed = 0 }
          playing.toggle()
        } label: {
          Label(
            playing ? "Pause" : "Release / play", systemImage: playing ? "pause.fill" : "play.fill")
        }.disabled(reduceMotion).keyboardShortcut(.space, modifiers: [])
        Button("Step") {
          playing = false
          advance(freeFall ? 1 : 0.01)
        }.keyboardShortcut(.rightArrow, modifiers: [])
        Button("Reset") {
          playing = false
          elapsed = 0
        }
        if freeFall {
          Button("40 s example") {
            playing = false
            elapsed = FallingCabin.exampleTime
          }
        }
        Slider(value: $elapsed, in: 0...model.duration, onEditingChanged: { _ in playing = false })
          .accessibilityLabel("Time since bead release")
          .accessibilityValue(number(elapsed, 2) + " seconds")
        Text(number(elapsed, 2) + " s").monospacedDigit().frame(width: 78, alignment: .trailing)
      }
      HStack(spacing: 24) {
        reading("Accelerometer", number(model.accelerometer, 2) + " m/s²", color: .white)
        reading("Radial gap", number(sample.radial, 4) + " m", color: amber)
        reading("Sideways gap", number(sample.transverse, 4) + " m", color: aqua)
      }
      Text(
        freeFall
          ? "Short-time tidal model. Radial means along the line to Earth’s centre."
          : "The beads share the same drop in the uniform-field approximation. The cabin floor pushes up on its accelerometer."
      )
      .font(.caption).foregroundStyle(.secondary)
    }.padding(.horizontal, 28).padding(.vertical, 16)
  }

  private func reading(_ label: String, _ value: String, color: Color) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      Text(label).font(.caption).foregroundStyle(color)
      Text(value).font(.system(.title3, design: .monospaced))
    }.frame(maxWidth: .infinity, alignment: .leading)
  }

  private func advance(_ increment: Double) {
    elapsed = min(model.duration, elapsed + increment)
    if elapsed == model.duration { playing = false }
  }

  private func drawCabin(_ context: GraphicsContext, size: CGSize) {
    if let artwork = CabinArtwork.image {
      let width = max(size.width, size.height * 1.5)
      let height = width / 1.5
      context.draw(
        context.resolve(artwork),
        in: CGRect(
          x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height))
    }
    let unit = min(size.width * 0.22, size.height * 0.27)
    let center = CGPoint(x: size.width / 2, y: size.height * 0.56 + sample.commonDrop * unit)
    let radial = 1 + (sample.radial - 1) * magnification
    let sideways = 1 + (sample.transverse - 1) * magnification
    if freeFall {
      let original = CGRect(
        x: center.x - unit, y: center.y - unit, width: 2 * unit, height: 2 * unit)
      context.stroke(
        Path(ellipseIn: original), with: .color(.white.opacity(0.45)),
        style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
    }

    // Orthographic projection keeps a sphere circular. Paint the far beads first.
    let beadRadius = max(2, min(3.8, unit / 37))
    for bead in Self.particles {
      let depth = bead.z * sideways
      let brightness = (depth + 1) / 2
      let location = CGPoint(
        x: center.x + bead.x * unit * sideways, y: center.y - bead.y * unit * radial)
      let radius = beadRadius * (0.73 + brightness * 0.55)
      let shape = Path(
        ellipseIn: CGRect(
          x: location.x - radius, y: location.y - radius, width: radius * 2, height: radius * 2))
      let lit = max(0, 0.28 * bead.y - 0.24 * bead.x + 0.45 * bead.z)
      let color = Color(red: 0.41 + 0.52 * lit, green: 0.76 + 0.24 * lit, blue: 0.97)
      context.fill(shape, with: .color(color.opacity(0.27 + brightness * 0.7)))
    }
  }

  private func drawGeometry(_ context: GraphicsContext, size: CGSize) {
    let top = min(130, size.height * 0.36)
    let bottom = size.height - 56
    for radial in [true, false] {
      let center = size.width * (radial ? 0.28 : 0.72)
      let scale = size.width * 0.12
      func point(_ position: Double, _ fraction: Double) -> CGPoint {
        CGPoint(x: center + position * scale, y: bottom - fraction * (bottom - top))
      }
      label(
        context, radial ? "Radial position" : "Sideways position",
        at: CGPoint(x: center - scale, y: top - 17), color: radial ? amber : aqua)
      for position in [-1.0, 0.0, 1.0] {
        line(context, from: point(position, 0), to: point(position, 1), color: .white.opacity(0.14))
      }
      let fraction = min(1, elapsed / model.duration)
      line(
        context, from: point(-1.55, fraction), to: point(1.30, fraction),
        color: .white.opacity(0.45))
      for initialPosition in [-1.0, -0.66, -0.33, 0, 0.33, 0.66, 1] {
        func position(_ f: Double) -> Double {
          let reading = model.sample(at: f * model.duration)
          let reference = radial ? -reading.commonDrop : 0
          let gap = radial ? reading.radial : reading.transverse
          return reference + initialPosition * (1 + (gap - 1) * magnification)
        }
        var path = Path()
        path.move(to: point(position(0), 0))
        for step in 1...60 {
          let f = Double(step) / 60
          path.addLine(to: point(position(f), f))
        }
        let color: Color = initialPosition == 0 ? .white : (radial ? amber : aqua)
        let selected = initialPosition == 0 || abs(initialPosition) == 1
        let ink = color.opacity(selected ? 0.9 : 0.4)
        context.stroke(path, with: .color(ink), lineWidth: selected ? 2 : 1)
        dot(context, point(position(fraction), fraction), color: ink, radius: selected ? 5 : 3)
      }
    }
  }

  private func label(_ context: GraphicsContext, _ text: String, at point: CGPoint, color: Color) {
    context.draw(
      Text(text).font(.caption.weight(.semibold)).foregroundStyle(color),
      at: point, anchor: .leading)
  }

  private func dot(_ context: GraphicsContext, _ point: CGPoint, color: Color, radius: Double) {
    let ring = Path(
      ellipseIn: CGRect(
        x: point.x - radius, y: point.y - radius, width: 2 * radius, height: 2 * radius))
    context.fill(ring, with: .color(color))
    context.stroke(ring, with: .color(.black.opacity(0.45)))
  }

  private func line(_ context: GraphicsContext, from start: CGPoint, to end: CGPoint, color: Color)
  {
    var path = Path()
    path.move(to: start)
    path.addLine(to: end)
    context.stroke(path, with: .color(color), lineWidth: 1.5)
  }
}
