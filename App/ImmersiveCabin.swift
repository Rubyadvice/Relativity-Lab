import RelativityPhysics
import SwiftUI

enum CabinArtwork {
  static let image = bundledArtwork("Cabin")
}

struct ImmersiveCabin: View {
  @Binding var freeFall: Bool
  @Binding var elapsed: Double
  let geometry: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    ExperimentPages(selection: $freeFall, pages: [false, true], label: { $0 ? "Free fall" : "Supported" }) { page, active in
      CabinPage(
        freeFall: page, elapsed: active ? $elapsed : .constant(0), geometry: geometry,
        active: active
      ).allowsHitTesting(active).disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: CabinArtwork.image) }
    .environment(\.colorScheme, .dark)
    .platformExitCommand(perform: close)
    .onChange(of: freeFall) { elapsed = 0 }
  }
}

private struct CabinPage: View {
  let freeFall: Bool
  @Binding var elapsed: Double
  let geometry: ExperimentDisplay

  let active: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var playing = false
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
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: freeFall
            ? "The accelerometer reads zero as the particle sphere stretches vertically and squeezes sideways."
            : "The support holds the cabin up while the released beads fall.",
          note: geometry != .scene
            ? (freeFall ? "Bead paths · time runs upward · changes magnified 100×"
                        : "Bead paths · time runs upward")
            : (freeFall ? "Dashed circle shows the initial shape · changes magnified 100×"
                        : "Uniform local gravity · shared downward motion")
        )
        ExperimentComparison(display: geometry, sceneTitle: "Cabin", diagramTitle: "Geometry") { diagram in
          Canvas { context, size in
            if diagram { drawGeometry(context, size: size) } else { drawCabin(context, size: size) }
          }.accessibilityHidden(true)
        }.id(geometry).transition(.opacity)
      }.clipped().animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: geometry)
      .sceneScroll(active: active) { fraction in
        playing = false
        elapsed = min(model.duration, max(0, elapsed + fraction * model.duration))
      }
      .environment(\.colorScheme, .dark)
      controls
    }

    .onChange(of: active) { if !active { playing = false } }
    .onChange(of: reduceMotion) { playing = false }
    .playbackLoop(active: active && playing) { dt in
      advance(model.duration * dt / 6)
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 18) {
        Spacer()
        Text("Earth model · 7,000 km from centre").foregroundStyle(.secondary)
      }
      HStack(spacing: 14) {
        ExperimentPlayback(
          playing: playing, playTitle: "Release / play",
          togglePlayback: {
            if elapsed >= model.duration { elapsed = 0 }
            playing.toggle()
          },
          step: {
            playing = false
            advance(freeFall ? 1 : 0.01)
          },
          reset: {
            playing = false
            elapsed = 0
          }
        )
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
        reading("Accelerometer", number(model.accelerometer, 2) + " m/s²", color: .primary)
        reading("Radial gap", number(sample.radial, 4) + " m", color: labWarm)
        reading("Sideways gap", number(sample.transverse, 4) + " m", color: labInk)
      }
      Text(
        freeFall
          ? "Short-time tidal model. Radial means along the line to Earth’s centre."
          : "The beads share the same drop in the uniform-field approximation. The cabin floor pushes up on its accelerometer."
      )
      .font(.caption).foregroundStyle(.secondary)
    }.experimentShelf(active: active)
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
      context.drawLabel(
        radial ? "Radial position" : "Sideways position",
        at: CGPoint(x: center - scale, y: top - 17), color: radial ? amber : aqua)
      for position in [-1.0, 0.0, 1.0] {
        context.drawLine(from: point(position, 0), to: point(position, 1), color: .white.opacity(0.14))
      }
      let fraction = min(1, elapsed / model.duration)
      context.drawLine(
        from: point(-1.55, fraction), to: point(1.30, fraction),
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
        context.drawDot(
          at: point(position(fraction), fraction), radius: selected ? 5 : 3, color: ink,
          outline: .black.opacity(0.45))
      }
    }
  }
}
