import Charts
import RelativityPhysics
import SwiftUI

enum AtlasTopic: String, CaseIterable {
  case equivalence = "Equivalence principle"
  case disk = "Rotating clocks and rods"
  case geometry = "Non-Euclidean geometry"
  case coordinates = "Gaussian coordinates"
  case tensors = "Tensor calculus primer"
  case metric = "Metric tensor"
  case geodesic = "Geodesics"
  case curvature = "Riemann–Christoffel tensor"
  case field = "Gravitational field equations"
  case radiation = "Gravity, matter and electromagnetism"
  case redshift = "Gravitational redshift"
  case bending = "Light bending"
  case mercury = "Mercury’s perihelion precession"
  case minkowski = "Minkowski spacetime"
  case special = "Special relativity"
  case stress = "Energy–momentum tensor"
}

private struct CurveSample: Identifiable {
  let id: Int
  let x: Double
  let y: Double
}

private struct CurveSeries {
  let name: String
  let samples: [CurveSample]
}

private struct CurveLesson {
  let prompt: String, reason: String, input: String, output: String, law: String, lawMathML: String
  let range: ClosedRange<Double>
  let curves: [(String, (Double) -> Double)]
  let sampled: [CurveSeries]

  init(
    prompt: String, reason: String, input: String, output: String, law: String, lawMathML: String,
    range: ClosedRange<Double>, curves: [(String, (Double) -> Double)]
  ) {
    self.prompt = prompt
    self.reason = reason
    self.input = input
    self.output = output
    self.law = law
    self.lawMathML = lawMathML
    self.range = range
    self.curves = curves
    let span = range.upperBound - range.lowerBound
    self.sampled = curves.map { name, fn in
      let points = (0...64).map { i in
        let u = range.lowerBound + Double(i) / 64 * span
        return CurveSample(id: i, x: u, y: fn(u))
      }
      return CurveSeries(name: name, samples: points)
    }
  }
}
extension AtlasTopic {
  var icon: String {
    switch self {
    case .equivalence: "arrow.down.circle"
    case .disk: "clock.arrow.circlepath"
    case .geometry: "triangle"
    case .coordinates: "grid"
    case .tensors: "chart.bar.doc.horizontal"
    case .metric: "ruler"
    case .geodesic: "point.topleft.down.to.point.bottomright.curvepath"
    case .curvature: "globe"
    case .field: "function"
    case .radiation: "bolt.horizontal"
    case .redshift: "waveform"
    case .bending: "sun.horizon"
    case .mercury: "globe.americas"
    case .minkowski: "diamond"
    case .special: "arrow.left.and.right"
    case .stress: "chart.bar"
    }
  }

  private static let cachedLessons: [AtlasTopic: CurveLesson] = {
    var result: [AtlasTopic: CurveLesson] = [:]
    for topic in AtlasTopic.allCases {
      if let built = topic.buildLesson() { result[topic] = built }
    }
    return result
  }()

  fileprivate var lesson: CurveLesson? { Self.cachedLessons[self] }

  private func buildLesson() -> CurveLesson? {
    switch self {
    case .tensors:
      return .init(
        prompt:
          "Carry an east-pointing unit arrow around a circle. Rotate the local measuring axes as you move.",
        reason:
          "The arrow stays parallel in the plane. Its components in the local radial and tangential unit basis vary as the basis turns. The covariant derivative combines component change with basis change. For this parallel arrow the two contributions cancel. The same rule applies to each index of a tensor; for a geodesic the vector carried parallel is the path’s own tangent.",
        input: "Position around circle (°)", output: "Unit vector component",
        law: "V = cos θ eᵣ − sin θ eθ      ∇θV = 0",
        lawMathML: #"<math display="block"><mrow><mi mathvariant="bold">V</mi><mo>=</mo><mi>cos</mi><mi>θ</mi><mspace width="0.16em"/><msub><mi mathvariant="bold">e</mi><mi>r</mi></msub><mo>−</mo><mi>sin</mi><mi>θ</mi><mspace width="0.16em"/><msub><mi mathvariant="bold">e</mi><mi>θ</mi></msub><mo>,</mo><mspace width="1.6em"/><msub><mo>∇</mo><mi>θ</mi></msub><mi mathvariant="bold">V</mi><mo>=</mo><mn>0</mn></mrow></math>"#,
        range: 0...360,
        curves: [
          ("Radial", { (x: Double) -> Double in cos(x * .pi / 180) }),
          ("Tangential", { (x: Double) -> Double in -sin(x * .pi / 180) }),
        ])
    case .disk:
      return .init(
        prompt: "Compare a rim observer with a clock and ruler at the stationary hub.",
        reason:
          "During one hub second the moving rim clock records 1/γ seconds. A tangential comoving rod is length-contracted in the hub frame, so more rods fit around the rim. Adding local rim rod lengths gives C = 2πrγ. Radial rods are perpendicular to the motion. This is the spatial geometry measured by rotating observers in flat spacetime.",
        input: "Rim speed v/c", output: "Ratio to hub standard", law: "dτ/dt = 1/γ     C/(2πr) = γ",
        lawMathML: #"<math display="block"><mrow><mfrac><mrow><mi>d</mi><mi>τ</mi></mrow><mrow><mi>d</mi><mi>t</mi></mrow></mfrac><mo>=</mo><mfrac><mn>1</mn><mi>γ</mi></mfrac><mo>,</mo><mspace width="1.8em"/><mfrac><mi>C</mi><mrow><mn>2</mn><mi>π</mi><mi>r</mi></mrow></mfrac><mo>=</mo><mi>γ</mi></mrow></math>"#,
        range: 0...0.9,
        curves: [
          ("Clock", { (x: Double) -> Double in sqrt(1 - x * x) }),
          ("Rim length", { (x: Double) -> Double in 1 / sqrt(1 - x * x) }),
        ])
    case .geometry:
      return .init(
        prompt:
          "Walk from the north pole to the equator, turn along the equator, then return up a different meridian.",
        reason:
          "All three edges are great-circle arcs on a sphere. Both equatorial corners are right angles. Opening the angle at the pole increases the enclosed area and the excess over the Euclidean angle sum.",
        input: "Longitude separation (°)", output: "Triangle angle sum (°)",
        law: "A + B + C = 180° + longitude separation",
        lawMathML: #"<math display="block"><mrow><mi>A</mi><mo>+</mo><mi>B</mi><mo>+</mo><mi>C</mi><mo>=</mo><mn>180</mn><mo>°</mo><mo>+</mo><mi>Δ</mi><mi>λ</mi></mrow></math>"#,
        range: 1...150,
        curves: [("Sphere", { (x: Double) -> Double in 180 + x }), ("Euclidean", { _ in 180 })])
    case .coordinates:
      return .init(
        prompt: "Skew a coordinate grid while keeping a physical arrow fixed at (x, y) = (1, 1).",
        reason:
          "Gaussian coordinates label points with a grid. Labels can be oblique or curved. Here x = u + kv and y = v. The same arrow has changing u and fixed v; its measured length stays √2 because the metric transforms with the grid.",
        input: "Grid shear k", output: "Coordinate displacement",
        law: "Δu = 1 − k     Δv = 1     ds² = (du + k dv)² + dv²",
        lawMathML: #"<math display="block"><mrow><mi>Δ</mi><mi>u</mi><mo>=</mo><mn>1</mn><mo>−</mo><mi>k</mi><mo>,</mo><mspace width="1.2em"/><mi>Δ</mi><mi>v</mi><mo>=</mo><mn>1</mn><mo>,</mo><mspace width="1.4em"/><mi>d</mi><msup><mi>s</mi><mn>2</mn></msup><mo>=</mo><msup><mrow><mo>(</mo><mi>d</mi><mi>u</mi><mo>+</mo><mi>k</mi><mspace width="0.12em"/><mi>d</mi><mi>v</mi><mo>)</mo></mrow><mn>2</mn></msup><mo>+</mo><mi>d</mi><msup><mi>v</mi><mn>2</mn></msup></mrow></math>"#,
        range: 0...1.5,
        curves: [("Δu", { (x: Double) -> Double in 1 - x }), ("Δv", { _ in 1 })])
    case .metric:
      return .init(
        prompt:
          "Hold the coordinate step fixed at du = dv = 1 and change the angle between two unit basis vectors.",
        reason:
          "A metric turns coordinate increments into a measured length. The off-diagonal entry is the dot product of the basis vectors. It contributes twice in the contraction. At 90° the cross term vanishes.",
        input: "Basis angle (°)", output: "Physical length",
        law: "gᵤᵤ = gᵥᵥ = 1     gᵤᵥ = cos θ     ds² = 2 + 2 cos θ",
        lawMathML: #"<math display="block"><mrow><msub><mi>g</mi><mrow><mi>u</mi><mi>u</mi></mrow></msub><mo>=</mo><msub><mi>g</mi><mrow><mi>v</mi><mi>v</mi></mrow></msub><mo>=</mo><mn>1</mn><mo>,</mo><mspace width="1.2em"/><msub><mi>g</mi><mrow><mi>u</mi><mi>v</mi></mrow></msub><mo>=</mo><mi>cos</mi><mi>θ</mi><mo>,</mo><mspace width="1.2em"/><mi>d</mi><msup><mi>s</mi><mn>2</mn></msup><mo>=</mo><mn>2</mn><mo>+</mo><mn>2</mn><mi>cos</mi><mi>θ</mi></mrow></math>"#,
        range: 20...160,
        curves: [("Length", { (x: Double) -> Double in sqrt(2 + 2 * cos(x * .pi / 180)) })])
    case .geodesic:
      return .init(
        prompt:
          "Connect two cities on latitude 60° on a unit sphere. Change their longitude separation.",
        reason:
          "A geodesic carries its tangent parallel along itself. On a sphere, great circles are geodesics. The shorter great-circle arc minimizes distance here; a route following the 60° parallel bends within the surface.",
        input: "Longitude separation (°)", output: "Path length (sphere radii)",
        law: "cos d = sin²φ + cos²φ cos Δλ     latitude path = cos φ · Δλ (radians)",
        lawMathML: #"<math display="block"><mrow><mi>cos</mi><mi>d</mi><mo>=</mo><msup><mi>sin</mi><mn>2</mn></msup><mi>φ</mi><mo>+</mo><msup><mi>cos</mi><mn>2</mn></msup><mi>φ</mi><mspace width="0.16em"/><mi>cos</mi><mi>Δ</mi><mi>λ</mi><mo>,</mo><mspace width="1.4em"/><msub><mi>s</mi><mtext>lat</mtext></msub><mo>=</mo><mi>cos</mi><mi>φ</mi><mo>⋅</mo><mi>Δ</mi><mi>λ</mi></mrow></math>"#,
        range: 1...180,
        curves: [
          ("Great circle", { (x: Double) -> Double in acos(0.75 + 0.25 * cos(x * .pi / 180)) }),
          ("Latitude", { (x: Double) -> Double in 0.5 * x * .pi / 180 }),
        ])
    case .curvature:
      return .init(
        prompt:
          "Parallel-transport an arrow around a triangle bounded by two meridians and the equator.",
        reason:
          "Keep the arrow locally parallel along each leg. On returning to the pole its orientation has changed. For this sphere the rotation magnitude equals area divided by radius squared. For tiny loops, the Riemann–Christoffel tensor maps the loop’s oriented area and the arrow into its change. A flat plane gives zero.",
        input: "Loop area / radius²", output: "Returned arrow rotation (°)",
        law: "|Δθ| = K × area     K = 1/R² on the sphere",
        lawMathML: #"<math display="block"><mrow><mrow><mo>|</mo><mi>Δ</mi><mi>θ</mi><mo>|</mo></mrow><mo>=</mo><mi>K</mi><mo>⋅</mo><mi>A</mi><mo>,</mo><mspace width="1.6em"/><mi>K</mi><mo>=</mo><mfrac><mn>1</mn><msup><mi>R</mi><mn>2</mn></msup></mfrac></mrow></math>"#,
        range: 0...2,
        curves: [("Sphere", { (x: Double) -> Double in x * 180 / .pi }), ("Plane", { _ in 0 })])
    case .field:
      return .init(
        prompt:
          "Increase the density of a uniform sphere and measure the inward acceleration one kilometre from its centre.",
        reason:
          "In the static weak-field limit, Einstein’s field equation becomes Poisson’s equation. Integrating it inside a uniform sphere gives the enclosed mass and hence this acceleration. The spherical exterior has zero local density but still has a gravitational field.",
        input: "Density (kg/m³)", output: "Inward acceleration (m/s²)",
        law: "Gμν = 8πG Tμν/c⁴     ∇²Φ = 4πGρ     |g| = 4πGρr/3",
        lawMathML: #"<math display="block"><mrow><msub><mi>G</mi><mrow><mi>μ</mi><mi>ν</mi></mrow></msub><mo>=</mo><mfrac><mrow><mn>8</mn><mi>π</mi><mi>G</mi></mrow><msup><mi>c</mi><mn>4</mn></msup></mfrac><msub><mi>T</mi><mrow><mi>μ</mi><mi>ν</mi></mrow></msub><mo>,</mo><mspace width="1.3em"/><msup><mo>∇</mo><mn>2</mn></msup><mi>Φ</mi><mo>=</mo><mn>4</mn><mi>π</mi><mi>G</mi><mi>ρ</mi><mo>,</mo><mspace width="1.3em"/><mrow><mo>|</mo><mi>g</mi><mo>|</mo></mrow><mo>=</mo><mfrac><mn>4</mn><mn>3</mn></mfrac><mi>π</mi><mi>G</mi><mi>ρ</mi><mi>r</mi></mrow></math>"#,
        range: 0...10000,
        curves: [("Gravity", { (x: Double) -> Double in 4 * .pi * 6.67430e-11 * x * 1000 / 3 })])
    case .radiation:
      return .init(
        prompt:
          "Replace cold matter with isotropic electromagnetic radiation at fixed total energy density.",
        reason:
          "Einstein’s equation couples to the combined matter and electromagnetic stress-energy. Dust has negligible pressure; isotropic radiation has p = εᵣ/3. For a comoving observer the local Ricci focusing term depends on ε + 3p. Radiation also follows null geodesics in the geometric-optics limit.",
        input: "Radiation fraction", output: "Normalized source",
        law: "R₀₀ = 4πG(ε + 3p)/c⁴   in the local rest frame, Λ = 0",
        lawMathML: #"<math display="block"><mrow><msub><mi>R</mi><mn>00</mn></msub><mo>=</mo><mfrac><mrow><mn>4</mn><mi>π</mi><mi>G</mi></mrow><msup><mi>c</mi><mn>4</mn></msup></mfrac><mo>(</mo><mi>ε</mi><mo>+</mo><mn>3</mn><mi>p</mi><mo>)</mo></mrow></math><span class="eq-note">in the local rest frame, Λ = 0</span>"#,
        range: 0...1,
        curves: [
          ("Energy density", { _ in 1 }), ("Ricci focusing", { (x: Double) -> Double in 1 + x }),
        ])
    case .bending:
      return .init(
        prompt:
          "Slide a distant light ray’s impact parameter away from the Sun and compare its incoming and outgoing directions.",
        reason:
          "For a static spherical mass in weak gravity, a null geodesic bends toward the mass. The plotted angle is the total deflection between the asymptotic directions. A grazing solar ray gives about 1.75 arcseconds; doubling the impact parameter halves that angle.",
        input: "Impact parameter (solar radii)", output: "Deflection (arcseconds)",
        law: "α ≈ 4GM/(bc²) radians",
        lawMathML: #"<math display="block"><mrow><mi>α</mi><mo>≈</mo><mfrac><mrow><mn>4</mn><mi>G</mi><mi>M</mi></mrow><mrow><mi>b</mi><msup><mi>c</mi><mn>2</mn></msup></mrow></mfrac><mspace width="0.4em"/><mtext>radians</mtext></mrow></math>"#,
        range: 1...8,
        curves: [
          (
            "Deflection",
            { (x: Double) -> Double in Field.solarDeflection(impactRadii: x) }
          )
        ])
    case .minkowski:
      return .init(
        prompt: "Describe the same pair of events from observers moving at different speeds.",
        reason:
          "Minkowski combined distance and time into a spacetime interval. Here the original displacement is 3 light-years in 5 years. Boosting mixes the components, while the timelike interval length stays 4 light-years. At v/c = 0.6 both events occur at one location in the boosted frame.",
        input: "Observer speed v/c", output: "Light-years (ct or x)",
        law: "(cΔτ)² = (cΔt′)² − (Δx′)²",
        lawMathML: #"<math display="block"><mrow><msup><mrow><mo>(</mo><mi>c</mi><mspace width="0.1em"/><mi>Δ</mi><mi>τ</mi><mo>)</mo></mrow><mn>2</mn></msup><mo>=</mo><msup><mrow><mo>(</mo><mi>c</mi><mspace width="0.1em"/><mi>Δ</mi><msup><mi>t</mi><mo>′</mo></msup><mo>)</mo></mrow><mn>2</mn></msup><mo>−</mo><msup><mrow><mo>(</mo><mi>Δ</mi><msup><mi>x</mi><mo>′</mo></msup><mo>)</mo></mrow><mn>2</mn></msup></mrow></math>"#,
        range: 0...0.9,
        curves: [
          ("ct′", { (x: Double) -> Double in Event(3, 5).boosted(x).t }),
          ("x′", { (x: Double) -> Double in Event(3, 5).boosted(x).x }),
          ("cΔτ", { _ in 4 }),
        ])
    case .stress:
      return .init(
        prompt:
          "Watch pressureless matter pass a detector. Increase its speed while keeping its proper density fixed.",
        reason:
          "A rank-two tensor transforms on both indices. For a stream of dust, T⁽μν⁾ has components ρU^μ U^ν in contravariant form. In the detector frame T⁰⁰ is energy density, cT⁰ˣ energy flux, and Tˣˣ momentum flux. Even dust with zero rest-frame pressure transports momentum across the detector.",
        input: "Stream speed v/c", output: "Component / rest energy density",
        law: "T⁰⁰ = ρc²γ²     T⁰ˣ = βT⁰⁰     Tˣˣ = β²T⁰⁰",
        lawMathML: #"<math display="block"><mrow><msup><mi>T</mi><mn>00</mn></msup><mo>=</mo><mi>ρ</mi><msup><mi>c</mi><mn>2</mn></msup><msup><mi>γ</mi><mn>2</mn></msup><mo>,</mo><mspace width="1.3em"/><msup><mi>T</mi><mrow><mn>0</mn><mi>x</mi></mrow></msup><mo>=</mo><mi>β</mi><msup><mi>T</mi><mn>00</mn></msup><mo>,</mo><mspace width="1.3em"/><msup><mi>T</mi><mrow><mi>x</mi><mi>x</mi></mrow></msup><mo>=</mo><msup><mi>β</mi><mn>2</mn></msup><msup><mi>T</mi><mn>00</mn></msup></mrow></math>"#,
        range: 0...0.85,
        curves: [
          ("T⁰⁰", { (x: Double) -> Double in 1 / (1 - x * x) }),
          ("T⁰ˣ", { (x: Double) -> Double in x / (1 - x * x) }),
          ("Tˣˣ", { (x: Double) -> Double in x * x / (1 - x * x) }),
        ])
    default: return nil
    }
  }
}
struct AtlasView: View {
  @Binding var topic: AtlasTopic
  @State private var fraction = 0.4
  @State private var settings = Settings(progress: 0.45)
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  private var isCompact: Bool { horizontalSizeClass == .compact }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: isCompact ? 145 : 155), spacing: 8)], spacing: 8) {
          ForEach(AtlasTopic.allCases, id: \.self) { item in
            Button { topic = item } label: {
              Label(item.rawValue, systemImage: item.icon)
                .font(.callout).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 3)
                .background(topic == item ? labInk.opacity(0.16) : Color.secondary.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 10))
                .overlay { if topic == item { RoundedRectangle(cornerRadius: 10).strokeBorder(labInk) } }
                .contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityAddTraits(topic == item ? .isSelected : [])
          }
        }
        Text(topic.rawValue).font(.system(size: 32, weight: .medium))
        if let item = topic.lesson {
          let x = item.range.lowerBound + fraction * (item.range.upperBound - item.range.lowerBound)
          Text(item.prompt).font(.title3)
          if topic == .coordinates || topic == .metric {
            BasisDiagram(topic: topic, parameter: x)
            Text(
              topic == .coordinates
                ? "Gold marks the fixed physical arrow; the coordinate lines shear around it."
                : "Gold joins opposite corners of a cell formed by the two unit basis vectors."
            ).font(.caption).foregroundStyle(.secondary)
          }
          Chart {
            ForEach(item.sampled.indices, id: \.self) { j in
              let series = item.sampled[j]
              ForEach(series.samples) { sample in
                LineMark(x: .value(item.input, sample.x), y: .value(item.output, sample.y))
                  .foregroundStyle(by: .value("Quantity", series.name))
              }
              let curve = item.curves[j]
              PointMark(x: .value(item.input, x), y: .value(item.output, curve.1(x)))
                .foregroundStyle(by: .value("Quantity", curve.0))
            }
            RuleMark(x: .value(item.input, x)).foregroundStyle(.secondary).lineStyle(
              StrokeStyle(dash: [3, 4]))
          }
          .chartForegroundStyleScale(range: [aqua, amber, Color(red: 0.72, green: 0.67, blue: 1)])
          .chartXAxisLabel(item.input)
          .chartYAxisLabel(item.output)
          .frame(height: 240)
          .padding(14)
          .labDiagramSurface()
          Slider(value: $fraction, in: 0...1).accessibilityLabel(item.input)
          Text(item.input + "   " + number(x, 3)).bold()
          ForEach(item.curves.indices, id: \.self) { j in
            Text(
              item.curves[j].0 + "   "
                + item.curves[j].1(x).formatted(.number.precision(.significantDigits(1...5))))
          }
          MathEquationView(item.lawMathML, accessibleText: item.law)
          Text(item.reason)
        } else if topic == .equivalence {
          Studio(page: .intuition).frame(minHeight: 520)
        } else {
          let lab: Lab = topic == .mercury ? .orbit : topic == .redshift ? .clocks : .train
          Text(lab.explanation)
          Instrument(lab: lab, s: $settings)
          Slider(value: $settings.progress, in: 0...1) { Text("Experiment time") }
        }
      }.padding(isCompact ? 16 : 28).frame(maxWidth: 816, alignment: .leading).frame(maxWidth: .infinity)
    }
  }
}

private struct BasisDiagram: View {
  let topic: AtlasTopic
  let parameter: Double
  var body: some View {
    Canvas { ctx, size in
      let scale = min(size.height / 2.7, size.width / 6)
      let origin = CGPoint(x: size.width * 0.43, y: size.height * 0.72)
      let vx = topic == .coordinates ? parameter : cos(parameter * .pi / 180)
      let vy = topic == .coordinates ? 1 : sin(parameter * .pi / 180)
      func point(_ u: Double, _ v: Double) -> CGPoint {
        CGPoint(x: origin.x + scale * (u + vx * v), y: origin.y - scale * vy * v)
      }
      func line(_ a: CGPoint, _ b: CGPoint, _ color: Color, _ width: Double = 1) {
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        ctx.stroke(path, with: .color(color), lineWidth: width)
      }
      for n in -8...8 {
        let i = Double(n)
        line(point(i, -5), point(i, 5), aqua.opacity(0.22))
        line(point(-10, i), point(10, i), aqua.opacity(0.22))
      }
      line(origin, point(1, 0), aqua, 3)
      line(origin, point(0, 1), aqua, 3)
      let end = point(topic == .coordinates ? 1 - parameter : 1, 1)
      line(origin, end, amber, 3)
      ctx.fill(
        Path(ellipseIn: CGRect(x: end.x - 4, y: end.y - 4, width: 8, height: 8)),
        with: .color(amber))
    }.frame(height: 150).labDiagramSurface()
      .accessibilityHidden(true)
  }
}
