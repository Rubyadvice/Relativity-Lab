import SwiftUI

enum Perspective: String, CaseIterable {
  case intuition = "Thought experiments"
  case overview = "Mathematical overview"
  case derivation = "Derivation from scratch"
  case history = "Historical evolution"
  var icon: String {
    switch self {
    case .intuition: "lightbulb"
    case .overview: "function"
    case .derivation: "pencil.and.outline"
    case .history: "calendar"
    }
  }
}

struct Studio: View {
  let page: Perspective
  @State private var falling = false
  @State private var time = 0.0
  @State private var term = 0
  @State private var step = 0
  @State private var epoch = 0
  @State private var coefficient = 0.0
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  private var isCompact: Bool { horizontalSizeClass == .compact }
  private let terms = [
    (
      "Rμν", "Ricci curvature",
      "Contract the Riemann tensor to measure how a small freely falling bundle changes volume. In vacuum a cloud can still change shape through tidal stretching and squeezing."
    ),
    (
      "−½gμν R", "Trace correction",
      "Contract Ricci curvature with the inverse metric to obtain the scalar R. Multiplying by the metric restores two indices. The coefficient −½ makes the divergence of the full geometry side vanish."
    ),
    (
      "8πG/c⁴", "Gravitational coupling",
      "This factor sets how strongly stress-energy curves spacetime in SI units. Matching the slow-motion, weak-field prediction to Newtonian gravity fixes its value."
    ),
    (
      "Tμν", "Stress-energy",
      "In a local inertial frame its components encode energy density, momentum flow and stresses. Pressure also contributes to gravity."
    ),
  ]
  private let stages = [
    (
      "Measure intervals", "ds² = gμν dxμ dxν",
      "Assume four-dimensional Lorentzian spacetime, the metric-compatible torsion-free connection, local stress-energy conservation and zero cosmological constant. Seek a local metric equation linear in curvature. These are physical inputs."
    ),
    (
      "Build curvature", "Γ^a_bc = ½ g^ad (∂_b g_cd + ∂_c g_bd − ∂_d g_bc)",
      "The connection compares vectors at neighboring events. In this formula all three derivatives are ordinary coordinate derivatives with lower indices. Commuting two covariant derivatives measures the change around an infinitesimal loop."
    ),
    (
      "Contract the curvature", "R^a_bcd = ∂_c Γ^a_db − ∂_d Γ^a_cb + Γ^a_ce Γ^e_db − Γ^a_de Γ^e_cb",
      "Contract the first and third indices to obtain Ricci curvature Rᵦ𝚍. Contract once more with the inverse metric to obtain R. The symmetric rank-two curvature terms available under our assumptions are Rμν and gμνR."
    ),
    (
      "Enforce conservation", "Hμν = Rμν + a gμνR",
      "The contracted Bianchi identity gives ∇ᵘRμν = ½∂νR. Metric compatibility then gives ∇ᵘHμν = (½ + a)∂νR. Try the coefficient below. To match a conserved source for arbitrary curvature gradients, the residual must vanish."
    ),
    (
      "Fix the coupling", "Rμν − ½gμνR = κTμν",
      "Take the trace in four dimensions: −R = κT. Substitution gives Rμν = κ(Tμν − ½gμνT). For slowly moving dust T₀₀ ≈ ρc² and T ≈ −ρc², so R₀₀ ≈ κρc²/2."
    ),
    (
      "Recover Newton’s law", "∇²Φ/c² = κρc²/2   ⇒   κ = 8πG/c⁴",
      "For weak static gravity g₀₀ ≈ −1 − 2Φ/c². The connection gives Γⁱ₀₀ ≈ ∂ᵢΦ/c²; differentiating and summing gives R₀₀ ≈ ∇²Φ/c². Insert Poisson’s equation ∇²Φ = 4πGρ. Matching both sides fixes κ and completes the field equation."
    ),
  ]
  private let milestones = [
    (
      "1913", "The Entwurf theory", "Metric + restricted equations",
      "Einstein and Grossmann give the metric a gravitational role. Their proposed field equations admit a restricted class of coordinate transformations."
    ),
    (
      "4 Nov", "Back to Ricci curvature", "Curvature as the starting point",
      "Einstein replaces the Entwurf equations with a curvature-based proposal using coordinates adapted to transformations of unit determinant."
    ),
    (
      "11 Nov", "A restriction on matter", "Rμν ∝ Tμν   with T = 0",
      "Einstein explores generally covariant equations under the assumption that the trace of matter’s stress-energy vanishes."
    ),
    (
      "18 Nov", "A test in the solar system", "Rμν = 0 outside the Sun",
      "The vacuum equations account for Mercury’s residual perihelion advance. The exterior calculation leaves the general matter coupling open."
    ),
    (
      "25 Nov", "The trace term", "Rμν − ½gμνR = (8πG/c⁴)Tμν",
      "The final equations accommodate a general matter trace. The geometry side has identically vanishing covariant divergence."
    ),
  ]
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        Text(page.rawValue).font(.system(size: 32, weight: .medium))
        switch page {
        case .intuition:
          Text(
            "Release a bead in a windowless cabin. What could an observer infer from its motion?")
          GlassSelection("Cabin", selection: $falling, options: [false, true]) {
            $0 ? "Freely falling" : "Supported near Earth"
          }
          Canvas { ctx, size in
            let cabin = CGRect(x: size.width / 2 - 85, y: 12, width: 170, height: 164)
            ctx.stroke(
              Path(roundedRect: cabin, cornerRadius: 8), with: .color(aqua), lineWidth: 2)
            let drop = falling ? 0 : 4.905 * time * time
            let bead = CGRect(x: size.width / 2 - 7, y: 36 + drop * 95, width: 14, height: 14)
            ctx.fill(Path(ellipseIn: bead), with: .color(amber))
          }.frame(height: 190).labDiagramSurface()
            .accessibilityHidden(true)
          Slider(value: $time, in: 0...0.5) { Text("Seconds after release") }
          Text(
            "After " + number(time) + " s    •    Drop relative to cabin  "
              + number(falling ? 0 : 4.905 * time * time, 3) + " m"
          ).labMeasurementReadout()
          Text(
            falling
              ? "The cabin and bead share free fall. A small laboratory also sees this motion when coasting far from gravity. Comparing two separated beads can reveal tidal curvature."
              : "The floor supports the cabin while the bead falls. An accelerating rocket far from Earth gives the same local result. This short-time model treats g as uniform."
          )
        case .overview:
          Text("Select a factor in Einstein’s equation to inspect its physical meaning.")
          HStack {
            ForEach(terms.indices, id: \.self) { i in
              if i == 2 { Text("=").foregroundStyle(aqua) }
              Button { term = i } label: {
                Text(terms[i].0).foregroundStyle(term == i ? amber : aqua)
              }
              .buttonStyle(.bordered)
              .accessibilityAddTraits(term == i ? .isSelected : [])
            }
          }
          .font(.title2.monospaced())
          .padding(12)
          .frame(maxWidth: .infinity, alignment: .leading)
          .labDiagramSurface()
          Text(terms[term].1).font(.title2)
          Text(terms[term].2)
          Text("Metric → connection → curvature → field equation").labHighlight()
          Text(
            "Given matter, boundary and initial conditions, solve for the metric. With that metric, the geodesic equation predicts the path of a freely falling test body."
          )
        case .derivation:
          Text("Reconstruct the field equation from its assumptions using modern notation.")
          ProgressView(value: Double(step + 1), total: Double(stages.count)).tint(labInk)
          Text("Step " + String(step + 1) + " of 6 · " + stages[step].0).font(.title2)
          formula(stages[step].1)
          Text(stages[step].2)
          if step == 3 {
            Slider(value: $coefficient, in: -1...0, step: 0.05) { Text("Trace coefficient") }
            Text(
              "a = " + number(coefficient) + "     Divergence residual = "
                + number(0.5 + coefficient) + " × ∂νR"
            ).monospacedDigit()
          }
          HStack {
            Button("Previous step") { step -= 1 }.disabled(step == 0)
            Button("Next step") { step += 1 }.disabled(step == stages.count - 1)
          }
        case .history:
          Text(
            "Follow the changing equation from the 1913 proposal through the four Berlin Academy presentations of November 1915."
          )
          GlassSelection(
            "Historical milestone", selection: $epoch, options: Array(milestones.indices)
          ) {
            milestones[$0].0
          }
          Text(milestones[epoch].1).font(.title2)
          formula(milestones[epoch].2)
          Text(milestones[epoch].3)
          Link(
            "Einstein Papers Project · historical account",
            destination: URL(
              string:
                "https://www.einstein.caltech.edu/news/one-hundred-years-of-einsteins-field-equations-and-of-the-explanation-of-mercurys-perihelion"
            )!)
        }
      }.padding(isCompact ? 16 : 28).frame(maxWidth: 816, alignment: .leading).frame(maxWidth: .infinity)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  private func formula(_ text: String) -> some View {
    Text(text).labEquation()
  }
}
