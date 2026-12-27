import RelativityPhysics
import SwiftUI

/// Ideas that extend relativity, each marked with how well it is supported.
struct BeyondEinstein: View {
  private enum Idea: String, CaseIterable {
    case forces = "Forces as curvature"
    case mass = "Motion and mass"
    case hidden = "A hidden dimension"

    var status: String {
      switch self {
      case .forces: "Established physics"
      case .mass: "Established, with an open question"
      case .hidden: "Unconfirmed idea"
      }
    }
    var statusIcon: String {
      switch self {
      case .forces: "checkmark.seal"
      case .mass: "questionmark.circle"
      case .hidden: "exclamationmark.triangle"
      }
    }
  }

  @State private var idea = Idea.forces
  @State private var fieldTurn = 60.0
  @State private var warming = 80.0
  @State private var winding = 2.0

  /// One kilogram of water, 4,186 J per degree, in nanograms.
  private var addedMass: Double { 4186 * warming / (Field.c * Field.c) * 1e12 }

  var body: some View {
    Text("Follow the geometry past Einstein’s equation. Each idea says how well it is supported.")
    ScrollView(.horizontal) {
      GlassSelection("Idea", selection: $idea, options: Idea.allCases) { $0.rawValue }
    }.scrollIndicators(.hidden)
    Label(idea.status, systemImage: idea.statusIcon)
      .font(.callout.weight(.medium))
      .foregroundStyle(idea == .hidden ? labWarm : labInk)
    switch idea {
    case .forces: forces
    case .mass: mass
    case .hidden: hidden
    }
  }

  @ViewBuilder private var forces: some View {
    Text("Carry an arrow around a loop. If it comes back turned, something inside is curved.")
      .font(.title3)
    Canvas { context, size in
      let radius = min(size.height * 0.3, size.width * 0.2)
      let center = CGPoint(x: size.width / 2, y: size.height / 2)
      let loop = CGRect(
        x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
      context.fill(Path(ellipseIn: loop), with: .color(amber.opacity(0.05 + fieldTurn / 180 * 0.25)))
      context.stroke(Path(ellipseIn: loop), with: .color(.white.opacity(0.5)), lineWidth: 1.5)
      context.drawLabel("Magnetic field", at: center, color: amber, anchor: .center)
      func arrow(_ position: Double, turn: Double, color: Color) {
        let start = CGPoint(
          x: center.x + radius * cos(position), y: center.y - radius * sin(position))
        let angle = Double.pi / 2 + turn
        let end = CGPoint(x: start.x + 34 * cos(angle), y: start.y - 34 * sin(angle))
        context.drawLine(from: start, to: end, color: color, width: 2.5)
        context.drawDot(at: end, radius: 3.5, color: color)
      }
      let total = fieldTurn * .pi / 180
      for step in 1..<8 {
        let f = Double(step) / 8
        arrow(f * 2 * .pi, turn: f * total, color: aqua.opacity(0.4))
      }
      arrow(0, turn: 0, color: .white)
      arrow(0, turn: total, color: aqua)
    }.frame(height: 220).labDiagramSurface().accessibilityHidden(true)
    Slider(value: $fieldTurn, in: 0...180) { Text("Magnetic flux through the loop") }
    Text("Start: white arrow     Return: turned by " + number(fieldTurn, 0) + "°")
      .labMeasurementReadout()
    MathEquationView(
      #"<math display="block"><mrow><mi>Δ</mi><mi>θ</mi><mo>=</mo><mfrac><mi>q</mi><mi>ℏ</mi></mfrac><mo>×</mo><mtext>magnetic flux through the loop</mtext></mrow></math>"#,
      accessibleText: "Turn of the arrow equals charge over h-bar times the magnetic flux through the loop")
    Text(
      "Gravity turns an arrow that points in spacetime. For electromagnetism the arrow is the phase of a charged particle’s quantum wave, which lives in a small internal space attached to every event. Its turning around a loop has been measured. The strong and weak forces work the same way with larger internal spaces. In this sense all four forces are curvature, but only gravity is the curvature of spacetime itself."
    )
  }

  @ViewBuilder private var mass: some View {
    Text("Warm a kilogram of water. Its molecules move faster, and the water gets heavier.")
      .font(.title3)
    Canvas { context, size in
      let vessel = CGRect(x: size.width / 2 - 90, y: 22, width: 180, height: size.height - 44)
      context.fill(
        Path(roundedRect: vessel, cornerRadius: 12),
        with: .color(aqua.opacity(0.10)))
      context.stroke(Path(roundedRect: vessel, cornerRadius: 12), with: .color(aqua), lineWidth: 2)
      for index in 0..<28 {
        let x = vessel.minX + 18 + Double((index * 37) % 29) / 29 * (vessel.width - 36)
        let y = vessel.minY + 18 + Double((index * 61) % 31) / 31 * (vessel.height - 36)
        let angle = Double(index) * 2.4
        let reach = 3 + warming * 0.14
        let color = warming > 50 ? amber : aqua
        context.drawLine(
          from: CGPoint(x: x, y: y),
          to: CGPoint(x: x - reach * cos(angle), y: y - reach * sin(angle)),
          color: color.opacity(0.55), width: 2)
        context.drawDot(at: CGPoint(x: x, y: y), radius: 3, color: color)
      }
    }.frame(height: 200).labDiagramSurface().accessibilityHidden(true)
    Slider(value: $warming, in: 0...80) { Text("Warming in degrees Celsius") }
    Text(
      "Warmed by " + number(warming, 0) + " °C     Added mass  " + number(addedMass)
        + " billionths of a gram"
    ).labMeasurementReadout()
    MathEquationView(
      #"<math display="block"><mrow><mi>Δ</mi><mi>m</mi><mo>=</mo><mfrac><mrow><mi>Δ</mi><mi>E</mi></mrow><msup><mi>c</mi><mn>2</mn></msup></mfrac></mrow></math>"#,
      accessibleText: "Δm = ΔE/c²")
    Text(
      "Energy held inside an object counts as its mass, whether it is heat, trapped light or fast particles. Most of a proton’s mass comes this way, from the energy of the quarks and gluons inside it. Mass and energy curve spacetime, and that curvature steers how everything moves."
    )
    Text(
      "The open question is whether geometry could also be where mass comes from in the first place. That would close the circle, but no confirmed theory does it."
    )
  }

  @ViewBuilder private var hidden: some View {
    Text("Give every point in space a tiny extra circle. Send a particle around it as it travels.")
      .font(.title3)
    Canvas { context, size in
      let left = size.width * 0.12
      let right = size.width * 0.88
      let middle = size.height * 0.46
      let radius = min(46, size.height * 0.24)
      let tilt = radius * 0.32
      func point(_ f: Double, _ angle: Double) -> CGPoint {
        CGPoint(
          x: left + (right - left) * f + tilt * cos(angle), y: middle - radius * sin(angle))
      }
      for ring in 0...12 {
        var circle = Path()
        for step in 0...40 {
          let next = point(Double(ring) / 12, Double(step) / 20 * .pi)
          if step == 0 { circle.move(to: next) } else { circle.addLine(to: next) }
        }
        context.stroke(circle, with: .color(.white.opacity(0.22)), lineWidth: 1)
      }
      var path = Path()
      for step in 0...400 {
        let f = Double(step) / 400
        let next = point(f, f * winding * 2 * .pi)
        if step == 0 { path.move(to: next) } else { path.addLine(to: next) }
      }
      context.stroke(path, with: .color(aqua), lineWidth: 2.5)
      let shadow = size.height * 0.88
      context.drawLine(
        from: CGPoint(x: left, y: shadow), to: CGPoint(x: right, y: shadow), color: amber, width: 2.5)
      context.drawLabel(
        "What we would see: a straight path", at: CGPoint(x: left, y: shadow - 13), color: amber)
    }.frame(height: 230).labDiagramSurface().accessibilityHidden(true)
    SteppedExperimentSlider(
      title: "Motion around the hidden circle", value: $winding, range: 0...6, step: 1)
    Text(
      winding == 0
        ? "No hidden motion     Electric charge  0"
        : "Hidden motion  " + number(winding, 0) + " units     Electric charge  "
          + number(winding, 0) + " units, plus extra apparent mass"
    ).labMeasurementReadout()
    MathEquationView(
      #"<math display="block"><mrow><mi>q</mi><mo>∝</mo><mfrac><mrow><mi>n</mi><mi>ℏ</mi></mrow><mtext>radius of the circle</mtext></mfrac></mrow></math>"#,
      accessibleText: "Charge is proportional to n h-bar over the radius of the circle")
    Text(
      "In the 1920s Theodor Kaluza and Oskar Klein wrote Einstein’s empty-space equations in five dimensions and curled the fifth into a circle too small to see. If nothing varies around the circle, the mathematics splits into ordinary gravity, Maxwell’s equations for electricity and magnetism, and one extra field. Electric charge becomes motion in the hidden direction."
    )
    Text(
      "No extra dimension has ever been detected, and the simplest version makes charged particles far heavier than an electron. It remains a striking example of how geometry might unify forces."
    )
  }
}
