import RelativityPhysics
import SwiftUI

enum EclipseArtwork {
  static let image = bundledArtwork("Eclipse")
}

struct EclipseView: View {
  @Binding var impact: Double
  @Binding var geometry: Bool
  var fromReader: Bool
  var close: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var dragStart: Double?
  private var angle: Double { Field.solarDeflection(impactRadii: impact) }

  var body: some View {
    VStack(spacing: 0) {
      GeometryReader { proxy in
        let w = proxy.size.width
        let h = proxy.size.height
        let radius = min(h * 0.24, w * 0.14) / max(1, impact / (geometry ? 1.45 : 2.3))
        let scale = radius / 176
        let center = CGPoint(x: w * 0.44, y: h * 0.55)
        ZStack {
          Color.black
          if let artwork = EclipseArtwork.image {
            Canvas { context, _ in
              let frame = CGRect(
                x: center.x - 761 * scale, y: center.y - 526 * scale,
                width: 1536 * scale, height: 1024 * scale)
              context.draw(context.resolve(artwork), in: frame)
            }
            .opacity(geometry ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
          }
          Canvas { ctx, size in
            func line(_ a: CGPoint, _ b: CGPoint, _ color: Color, _ dashed: Bool = false) {
              var path = Path()
              path.move(to: a)
              path.addLine(to: b)
              ctx.stroke(
                path, with: .color(color),
                style: StrokeStyle(lineWidth: 1.5, dash: dashed ? [6, 5] : []))
            }
            func label(_ t: String, _ x: Double, _ y: Double, _ color: Color = .white) {
              ctx.draw(
                Text(t).font(.callout).foregroundStyle(color), at: CGPoint(x: x, y: y),
                anchor: .leading)
            }
            if geometry {
              let disk = CGRect(
                x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
              ctx.fill(
                Path(ellipseIn: disk),
                with: .radialGradient(
                  Gradient(colors: [Color.orange.opacity(0.52), .black]), center: center,
                  startRadius: 0, endRadius: radius))
              ctx.stroke(Path(ellipseIn: disk), with: .color(amber))
              label("Sun", center.x - 12, center.y)
              let y = center.y - radius * impact
              // Smooth interpolation of the incoming and outgoing asymptotes; magnify deflection only.
              let slope = tan(angle * 0.06)
              let width = radius * 0.6
              func ray(_ x: Double) -> Double {
                let d = x - center.x
                return y + slope * (hypot(d, width) - width)
              }
              var path = Path()
              for i in 0...240 {
                let x = w * (0.04 + 0.92 * Double(i) / 240)
                let p = CGPoint(x: x, y: ray(x))
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
              }
              ctx.stroke(path, with: .color(aqua), lineWidth: 2.4)
              let end = w * 0.96
              line(
                CGPoint(x: w * 0.04, y: ray(end) - slope * (end - w * 0.04)),
                CGPoint(x: end, y: ray(end)), .white.opacity(0.6), true)
              label("Incoming ray →", w * 0.05, ray(w * 0.05) + 22, aqua)
              label("Observer", w * 0.87, ray(end) + 20)
              label("Backward sightline", w * 0.13, ray(end) - slope * (end - w * 0.13) - 14)
            } else {
              let distance = radius * impact
              let reference = CGPoint(x: center.x + 0.94 * distance, y: center.y - 0.342 * distance)
              let shift = angle * 18
              let apparent = CGPoint(x: reference.x + 0.94 * shift, y: reference.y - 0.342 * shift)
              line(reference, apparent, aqua)
              for (point, name, dy) in [
                (reference, "Reference position", 24.0), (apparent, "Apparent position", -22.0),
              ] {
                let tip = CGPoint(x: point.x + 25, y: point.y + dy)
                line(point, tip, aqua)
                ctx.fill(
                  Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)),
                  with: .color(aqua))
                label(name, tip.x + 5, tip.y)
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
          VStack(alignment: .leading) {
            ExperimentHeader(
              title: "Light bending",
              subtitle: geometry
                ? "Drag the ray up to pass farther from the Sun."
                : "Drag the star to measure its apparent shift.",
              fromReader: fromReader, close: close)
            Spacer()
            Text(
              geometry
                ? "Side view · bending magnified · schematic path"
                : "Simulated eclipse · separation magnified"
            )
            .font(.caption).foregroundStyle(.secondary)
          }.padding(28)
        }.frame(width: w, height: h).clipped()
      }
      Divider()
      HStack(spacing: 28) {
        VStack(alignment: .leading) {
          Text("Impact parameter   " + number(impact, 2) + " R☉").monospacedDigit()
          Slider(value: $impact, in: 1...8, step: 0.05).accessibilityLabel("Impact parameter")
          HStack {
            Button("Solar limb") { impact = 1 }
            Button("2 solar radii") { impact = 2 }
          }.controlSize(.small)
        }.frame(maxWidth: 320)
        Divider().frame(height: 55)
        VStack(alignment: .leading) {
          Text("Predicted deflection").foregroundStyle(.secondary)
          Text(number(angle, 2) + "″").font(.system(size: 36, design: .serif)).monospacedDigit()
        }
        Spacer()
        Picker("Perspective", selection: $geometry) {
          Text("Observe").tag(false)
          Text("Geometry").tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 185)
      }.padding(24).background(Color(white: 0.075))
    }.background(Color.black).preferredColorScheme(.dark)
      .onExitCommand(perform: close)
      .animation(reduceMotion ? nil : .easeInOut(duration: 0.36), value: geometry)
  }
}
