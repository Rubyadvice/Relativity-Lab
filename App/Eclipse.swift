import RelativityPhysics
import SwiftUI

enum EclipseArtwork {
  static let image = bundledArtwork("Eclipse")
}

struct EclipseView: View {
  @Binding var impact: Double
  let geometry: ExperimentDisplay
  var close: () -> Void
  @State private var benchmark: Benchmark?

  private enum Benchmark: Double, CaseIterable {
    case limb = 1
    case twoRadii = 2

    var title: String { self == .limb ? "Solar limb" : "2 solar radii" }
  }

  private var benchmarkPage: Binding<Benchmark> {
    Binding(
      get: { benchmark ?? (abs(impact - 2) < abs(impact - 1) ? .twoRadii : .limb) },
      set: {
        benchmark = $0
        impact = $0.rawValue
      }
    )
  }
  var body: some View {
    ExperimentPages(selection: benchmarkPage, pages: Benchmark.allCases, label: { $0.title }) {
      page, active in
      EclipsePage(
        impact: active ? $impact : .constant(page.rawValue), geometry: geometry,
        active: active
      ).disabled(!active)
    }
    .background { ImmersiveBackdrop(artwork: SpaceArtwork.starfield) }
    .environment(\.colorScheme, .dark)
    .onAppear { benchmark = benchmarkPage.wrappedValue }
    .platformExitCommand(perform: close)
  }
}

private struct EclipsePage: View {
  @Binding var impact: Double
  let geometry: ExperimentDisplay
  let active: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var dragStart: Double?
  private var angle: Double { Field.solarDeflection(impactRadii: impact) }

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ExperimentInfoTile(
          subtitle: geometry == .combined
            ? "Compare the apparent shift with the path of the ray."
            : geometry == .diagram
            ? "Drag the ray up to pass farther from the Sun."
            : "Drag the star to measure its apparent shift.",
          scrollHint: isTouchPlatform
            ? "Drag the star or ray to change the impact parameter."
            : "Scroll to change the impact parameter.",
          note: geometry == .combined
            ? "Separation and bending magnified"
            : geometry == .diagram
            ? "Starlight path · bending magnified"
            : "Simulated eclipse · separation magnified"
        )
        ExperimentComparison(display: geometry, sceneTitle: "Observe", diagramTitle: "Geometry") {
          eclipseScene(geometry: $0)
        }.id(geometry).transition(.opacity)
      }
      #if os(macOS)
        .sceneScroll(active: active) { impact = min(8, max(1, impact + $0 * 7)) }
      #endif
      .environment(\.colorScheme, .dark)
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 28) {
          impactControl.frame(maxWidth: 320)
          Divider().frame(height: 55)
          deflectionReadout
          Spacer()
        }
        VStack(alignment: .leading, spacing: 10) {
          HStack(alignment: .firstTextBaseline) {
            Text("Predicted deflection").font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(number(angle, 2) + "″").font(.title.bold()).monospacedDigit()
          }
          impactControl
        }
      }.experimentShelf(active: active)
    }
    .animation(reduceMotion ? nil : .easeInOut(duration: 0.36), value: geometry)
  }

  private var impactControl: some View {
    VStack(alignment: .leading) {
      Text("Impact parameter   " + number(impact, 2) + " R☉").monospacedDigit()
      SteppedExperimentSlider(title: "Impact parameter", value: $impact, range: 1...8, step: 0.05)
    }
  }

  private var deflectionReadout: some View {
    VStack(alignment: .leading) {
      Text("Predicted deflection").foregroundStyle(.secondary)
      Text(number(angle, 2) + "″").font(.system(size: 36)).monospacedDigit()
    }
  }

  private func eclipseScene(geometry: Bool) -> some View {
    GeometryReader { proxy in
      let w = proxy.size.width
      let h = proxy.size.height
      let radius = min(h * 0.24, w * 0.14) / max(1, impact / (geometry ? 1.45 : 2.3))
      let scale = radius / 176
      let center = CGPoint(x: w * 0.44, y: h * 0.55)
      ZStack {
        if let artwork = EclipseArtwork.image {
          Canvas { context, _ in
            let frame = CGRect(
              x: center.x - 761 * scale, y: center.y - 526 * scale,
              width: 1536 * scale, height: 1024 * scale)
            // Blend the photograph's edge into the starfield while keeping the lunar disk opaque.
            context.drawLayer { layer in
              layer.draw(layer.resolve(artwork), in: frame)
              layer.blendMode = .destinationIn
              layer.fill(Path(frame), with: .radialGradient(
                Gradient(colors: [.white, .clear]), center: center,
                startRadius: radius * 1.4, endRadius: radius * 2.7))
            }
          }
          .opacity(geometry ? 0 : 1)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
        }
        Canvas { ctx, size in
          if geometry {
            drawSun(ctx, center: center, radius: radius)

            let closestApproach = radius * impact
            let y = center.y - closestApproach
            // Magnify the angle while keeping the change in direction smooth near the Sun.
            let slope = tan(angle * 0.06)
            func ray(_ x: Double) -> Double {
              y + slope * (hypot(x - center.x, closestApproach) - closestApproach)
            }

            let start = w * 0.04
            let end = w * 0.96
            var path = Path()
            path.move(to: CGPoint(x: start, y: ray(start)))
            for step in 1...240 {
              let x = start + (end - start) * Double(step) / 240
              path.addLine(to: CGPoint(x: x, y: ray(x)))
            }

            // Extend the tangent at the observer back toward the apparent source.
            let offset = end - center.x
            let outgoingSlope = slope * offset / hypot(offset, closestApproach)
            func sightline(_ x: Double) -> Double {
              ray(end) + outgoingSlope * (x - end)
            }
            ctx.drawLine(
              from: CGPoint(x: start, y: sightline(start)), to: CGPoint(x: end, y: ray(end)),
              color: .white.opacity(0.56), dash: [6, 5])

            drawStarlight(ctx, path: path, source: CGPoint(x: start, y: ray(start)))
            ctx.drawLabel("Incoming starlight →", at: CGPoint(x: w * 0.05, y: ray(w * 0.05) + 20), font: .callout)
            ctx.drawLabel("Observer", at: CGPoint(x: min(w * 0.87, w - 62), y: ray(end) + 20), font: .callout)
            ctx.drawLabel("Backward sightline", at: CGPoint(x: w * 0.13, y: sightline(w * 0.13) - 13), font: .callout)
          } else {
            let distance = radius * impact
            let reference = CGPoint(x: center.x + 0.94 * distance, y: center.y - 0.342 * distance)
            let shift = angle * 18
            let apparent = CGPoint(x: reference.x + 0.94 * shift, y: reference.y - 0.342 * shift)
            ctx.drawLine(from: reference, to: apparent, color: aqua)
            for (point, name, dy) in [
              (reference, "Reference position", 24.0), (apparent, "Apparent position", -22.0),
            ] {
              let tip = CGPoint(x: point.x + 25, y: point.y + dy)
              ctx.drawLine(from: point, to: tip, color: aqua)
              ctx.drawDot(at: point, radius: 3, color: aqua)
              ctx.drawLabel(name, at: CGPoint(x: min(tip.x + 5, max(4, w - 110)), y: tip.y), font: .callout)
            }
          }
        }
        .id(geometry)
        .transition(.opacity)
        .accessibilityHidden(true)
        .contentShape(Rectangle())
        .gesture(
          DragGesture(minimumDistance: 2).onChanged { drag in
            let start = dragStart ?? impact
            dragStart = start
            let shift =
              geometry
              ? -drag.translation.height
              : 0.94 * drag.translation.width - 0.342 * drag.translation.height
            impact = min(8, max(1, start + shift / max(40, min(h * 0.24, w * 0.14))))
          }.onEnded { _ in dragStart = nil })
        let selectedX = geometry ? center.x : center.x + 0.94 * radius * impact
        let selectedY =
          geometry
          ? center.y - radius * impact
          : center.y - 0.342 * radius * impact
        Circle().strokeBorder(aqua.opacity(0.9), lineWidth: 1.2)
          .frame(width: 13, height: 13).position(x: selectedX, y: selectedY)
          .allowsHitTesting(false).accessibilityHidden(true)
      }.frame(width: w, height: h).clipped()
    }
  }
  private func drawSun(_ context: GraphicsContext, center: CGPoint, radius: CGFloat) {
    guard radius > 0 else { return }
    let haloRadius = radius * 1.42
    let halo = CGRect(x: center.x - haloRadius, y: center.y - haloRadius,
                      width: 2 * haloRadius, height: 2 * haloRadius)
    context.fill(
      Path(ellipseIn: halo),
      with: .radialGradient(
        Gradient(colors: [Color.orange.opacity(0.34), .clear]), center: center,
        startRadius: radius * 0.94, endRadius: haloRadius))

    let bounds = CGRect(x: center.x - radius, y: center.y - radius,
                        width: 2 * radius, height: 2 * radius)
    let disk = Path(ellipseIn: bounds)
    if let artwork = MercuryArtwork.image {
      // The disk occupies about 85% of the square artwork.
      let padding = radius * (1 / 0.85 - 1)
      var solarContext = context
      solarContext.clip(to: disk)
      solarContext.draw(solarContext.resolve(artwork), in: bounds.insetBy(dx: -padding, dy: -padding))
    } else {
      context.fill(disk, with: .radialGradient(
        Gradient(colors: [.yellow, .orange, .red]), center: center,
        startRadius: 0, endRadius: radius))
    }
  }

  private func drawStarlight(_ context: GraphicsContext, path: Path, source: CGPoint) {
    let tint = Color(red: 0.65, green: 0.82, blue: 1)
    context.stroke(path, with: .color(tint.opacity(0.09)), lineWidth: 8)
    context.stroke(path, with: .color(tint.opacity(0.28)), lineWidth: 3.2)
    context.stroke(path, with: .color(.white.opacity(0.98)), lineWidth: 1.15)
    let glow = CGRect(x: source.x - 8, y: source.y - 8, width: 16, height: 16)
    context.fill(Path(ellipseIn: glow), with: .radialGradient(
      Gradient(colors: [.white, tint.opacity(0.4), .clear]), center: source,
      startRadius: 0.6, endRadius: 8))
  }

}
