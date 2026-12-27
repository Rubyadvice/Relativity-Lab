import Charts
import RelativityPhysics
import SwiftUI

enum AtlasTopic: String, CaseIterable {
  case special = "Special relativity"
  case chase = "Chasing light"
  case intervals = "Three kinds of interval"
  case minkowski = "Minkowski spacetime"
  case rapidity = "Rapidity"
  case equivalence = "Equivalence principle"
  case disk = "Rotating clocks and rods"
  case geometry = "Non-Euclidean geometry"
  case coordinates = "Gaussian coordinates"
  case tensors = "Tensor calculus primer"
  case metric = "Metric tensor"
  case geodesic = "Geodesics"
  case curvature = "Riemann–Christoffel tensor"
  case field = "Gravitational field equations"
  case inverseSquare = "Inverse-square law"
  case radiation = "Gravity, matter and electromagnetism"
  case redshift = "Gravitational redshift"
  case bending = "Light bending"
  case mercury = "Mercury’s perihelion precession"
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
    case .chase: "figure.run"
    case .intervals: "arrow.left.arrow.right"
    case .rapidity: "angle"
    case .inverseSquare: "circle.dotted.circle"
    }
  }

  /// An immersive experiment that shows this idea at full size.
  var experiment: (title: String, destination: Workspace)? {
    switch self {
    case .special: (MotionLab.doorway.rawValue, .motion(.doorway))
    case .chase: (Lab.train.rawValue, .immersive(.train))
    case .minkowski, .rapidity: (MotionLab.sky.rawValue, .motion(.sky))
    case .stress: (MotionLab.lamp.rawValue, .motion(.lamp))
    case .bending: ("Light bending", .eclipse)
    case .redshift: (galleryTitle(for: .clocks), .immersive(.clocks))
    case .mercury: (galleryTitle(for: .orbit), .immersive(.orbit))
    case .equivalence: (galleryTitle(for: .cloud), .immersive(.cloud))
    default: nil
    }
  }

  var showsSpacetimeDiagram: Bool {
    [.chase, .intervals, .minkowski, .rapidity].contains(self)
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
    case .special:
      return .init(
        prompt: "Watch a clock and a ruler fly past. Raise their speed.",
        reason:
          "The moving clock ticks slower and the moving ruler is shorter by the same factor, 1/γ. The ruler has not been squashed. Two observers in relative motion disagree about which events happen “now”, so they mark the ruler’s two ends at different moments. The effect is mutual: whoever rides with the ruler finds your clock slow and your ruler short by the same amount.",
        input: "Relative speed v/c", output: "Fraction of the value at rest",
        law: "Δτ/Δt = L/L₀ = 1/γ = √(1 − v²/c²)",
        lawMathML: #"<math display="block"><mrow><mfrac><mrow><mi>Δ</mi><mi>τ</mi></mrow><mrow><mi>Δ</mi><mi>t</mi></mrow></mfrac><mo>=</mo><mfrac><mi>L</mi><msub><mi>L</mi><mn>0</mn></msub></mfrac><mo>=</mo><mfrac><mn>1</mn><mi>γ</mi></mfrac><mo>=</mo><msqrt><mrow><mn>1</mn><mo>−</mo><msup><mi>v</mi><mn>2</mn></msup><mo>/</mo><msup><mi>c</mi><mn>2</mn></msup></mrow></msqrt></mrow></math>"#,
        range: 0...0.99,
        curves: [("Clock rate and length", { (x: Double) -> Double in 1 / Motion.gamma(x) })])
    case .chase:
      return .init(
        prompt: "Run after a light beam. How fast does it pull away from you?",
        reason:
          "From the ground, the gap between runner and light grows at c − v. The runner still measures c. Slow clocks and short rulers alone cannot explain that: at 0.6c they would give 0.625c. The missing piece is “now”. The runner’s synchronized clocks place distant events at different times than the ground’s clocks do, as in the lightning and train experiment. All three effects together give exactly c at every speed.",
        input: "Runner’s speed v/c", output: "Light’s lead grows at (units of c)",
        law: "c′ = (c − v)/(1 − v/c) = c",
        lawMathML: #"<math display="block"><mrow><msup><mi>c</mi><mo>′</mo></msup><mo>=</mo><mfrac><mrow><mi>c</mi><mo>−</mo><mi>v</mi></mrow><mrow><mn>1</mn><mo>−</mo><mi>v</mi><mo>/</mo><mi>c</mi></mrow></mfrac><mo>=</mo><mi>c</mi></mrow></math>"#,
        range: 0...0.95,
        curves: [
          ("Seen from the ground", { (x: Double) -> Double in 1 - x }),
          ("Slow clocks and short rulers only", { (x: Double) -> Double in Motion.chasedLightWithoutSimultaneity(x) }),
          ("Runner’s measurement", { (x: Double) -> Double in Motion.chasedLight(x) }),
        ])
    case .intervals:
      return .init(
        prompt: "Fix two events 5 years apart in time. Move them apart in space.",
        reason:
          "The speed of light converts time into distance: one year is worth one light-year. Compare the two separations in the same units. If time wins, the interval is negative, or timelike: an object with mass can visit both events, and its own clock ticks between them. Mass gives objects a timeline. If space wins, the interval is positive, or spacelike: nothing can link the events, and observers can disagree about which came first. At exactly 5 light-years the interval is zero. Light connects two distinct events, and no time of its own passes between them.",
        input: "Separation in space (light-years)", output: "Interval Δs² (light-years²)",
        law: "Δs² = Δx² − (cΔt)²",
        lawMathML: #"<math display="block"><mrow><mi>Δ</mi><msup><mi>s</mi><mn>2</mn></msup><mo>=</mo><mi>Δ</mi><msup><mi>x</mi><mn>2</mn></msup><mo>−</mo><msup><mrow><mo>(</mo><mi>c</mi><mspace width="0.1em"/><mi>Δ</mi><mi>t</mi><mo>)</mo></mrow><mn>2</mn></msup></mrow></math>"#,
        range: 0...8,
        curves: [
          ("Interval", { (x: Double) -> Double in x * x - 25 }), ("Light", { _ in 0 }),
        ])
    case .rapidity:
      return .init(
        prompt: "Keep adding equal pushes, each measured by whoever is on board.",
        reason:
          "A turn through an angle keeps a point on a circle, x² + y² = r². A change of speed keeps an event on a hyperbola, (ct)² − x² = constant, because time and space enter with opposite signs. The angle of that turn is the rapidity η. Rapidities simply add, while speeds do not: 0.6c plus 0.6c makes 0.88c. However large η grows, tanh η stays below one, so no number of pushes reaches c.",
        input: "Total rapidity η", output: "Speed (units of c)",
        law: "η = artanh(v/c)     η₁₂ = η₁ + η₂",
        lawMathML: #"<math display="block"><mrow><mi>η</mi><mo>=</mo><mi>artanh</mi><mrow><mo>(</mo><mi>v</mi><mo>/</mo><mi>c</mi><mo>)</mo></mrow><mo>,</mo><mspace width="1.6em"/><msub><mi>η</mi><mn>12</mn></msub><mo>=</mo><msub><mi>η</mi><mn>1</mn></msub><mo>+</mo><msub><mi>η</mi><mn>2</mn></msub></mrow></math>"#,
        range: 0...2.5,
        curves: [
          ("Actual speed", { (x: Double) -> Double in Motion.speed(rapidity: x) }),
          ("If speeds simply added", { (x: Double) -> Double in x }),
          ("Speed of light", { _ in 1 }),
        ])
    case .inverseSquare:
      return .init(
        prompt: "Walk away from a mass and compare how its pull spreads in spaces with 3 and 4 dimensions.",
        reason:
          "Picture field lines leaving a mass. In three-dimensional space they spread over a sphere whose area grows as r², so doubling the distance quarters the pull. This is the everyday limit of Einstein’s equation. In four spatial dimensions the same lines would spread over an area growing as r³. Gravity would fade too fast, and planets nudged off a circular orbit would spiral in or fly away. Time does not count here: the sphere surrounds the mass in space.",
        input: "Distance (starting distance = 1)", output: "Strength (start = 1)",
        law: "g ∝ 1/r² in 3 dimensions     g ∝ 1/r³ in 4",
        lawMathML: #"<math display="block"><mrow><mi>g</mi><mo>⋅</mo><mn>4</mn><mi>π</mi><msup><mi>r</mi><mn>2</mn></msup><mo>=</mo><mtext>constant</mtext><mo>,</mo><mspace width="1.4em"/><mi>g</mi><mo>∝</mo><mfrac><mn>1</mn><msup><mi>r</mi><mn>2</mn></msup></mfrac></mrow></math>"#,
        range: 1...5,
        curves: [
          ("3 dimensions", { (x: Double) -> Double in FluxSpreading.strength(distance: x, spatialDimensions: 3) }),
          ("4 dimensions", { (x: Double) -> Double in FluxSpreading.strength(distance: x, spatialDimensions: 4) }),
        ])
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
          "Minkowski combined distance and time into a spacetime interval. Here the original displacement is 3 light-years in 5 years. Boosting mixes the components, while the timelike interval length stays 4 light-years. At v/c = 0.6 both events occur at one location in the boosted frame, so a clock moving that way reads 4 years between them. That reading is the proper time. Every observer’s version of the later event lies on the same hyperbola.",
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
  let openWorkspace: (Workspace) -> Void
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
          } else if topic.showsSpacetimeDiagram {
            SpacetimeDiagram(topic: topic, parameter: x)
            Text(SpacetimeDiagram.caption(for: topic, parameter: x))
              .font(.caption).foregroundStyle(.secondary)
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
          if topic == .special {
            Text("Compare the platform and the train").font(.title2)
              .accessibilityAddTraits(.isHeader)
            instrument(.train)
          }
        } else if topic == .equivalence {
          Studio(page: .intuition).frame(minHeight: 520)
        } else {
          instrument(topic == .mercury ? .orbit : .clocks)
        }
        if let experiment = topic.experiment {
          Button {
            openWorkspace(experiment.destination)
          } label: {
            Label("Open experiment · " + experiment.title, systemImage: "arrow.up.forward.app")
          }.glassNavigationButton()
        }
      }.padding(isCompact ? 16 : 28).frame(maxWidth: 816, alignment: .leading).frame(maxWidth: .infinity)
    }
  }
}

extension AtlasView {
  @ViewBuilder private func instrument(_ lab: Lab) -> some View {
    Text(lab.explanation)
    Instrument(lab: lab, s: $settings)
    Slider(value: $settings.progress, in: 0...1) { Text("Experiment time") }
  }
}

/// Space runs across and time runs up, in the same units, so light travels at 45°.
private struct SpacetimeDiagram: View {
  let topic: AtlasTopic
  let parameter: Double

  static func caption(for topic: AtlasTopic, parameter: Double) -> String {
    switch topic {
    case .chase:
      "Ground’s view. The red runner never catches the yellow light. The white line is the runner’s “now”."
    case .intervals:
      parameter < 4.995
        ? "Timelike: the second event lies inside the light cone."
        : parameter > 5.005
          ? "Spacelike: the second event lies outside the light cone."
          : "Lightlike: the second event lies exactly on the light cone."
    case .minkowski:
      "The later event slides along the hyperbola as the observer’s speed changes."
    default:
      "The time and space axes close like scissors toward the light line, and never reach it."
    }
  }

  var body: some View {
    Canvas { context, size in
      let extent = topic == .rapidity || topic == .chase ? 1.3 : 8.6
      let height = size.height - 40
      let scale = min(height / extent, size.width / (2.1 * extent))
      let origin = CGPoint(x: size.width / 2, y: size.height - 22)
      let light = Color.yellow
      func point(_ x: Double, _ t: Double) -> CGPoint {
        CGPoint(x: origin.x + x * scale, y: origin.y - t * scale)
      }
      context.drawLine(from: point(-extent, 0), to: point(extent, 0), color: .white.opacity(0.3), width: 1)
      context.drawLine(from: point(0, 0), to: point(0, extent), color: .white.opacity(0.3), width: 1)
      context.drawLabel("time", at: CGPoint(x: origin.x + 7, y: 12), color: .secondary)
      context.drawLabel(
        "space", at: CGPoint(x: origin.x + extent * scale, y: origin.y + 12), color: .secondary,
        anchor: .trailing)
      for sign in [-1.0, 1.0] {
        context.drawLine(
          from: point(0, 0), to: point(sign * extent, extent), color: light.opacity(0.55),
          width: 1.2, dash: [5, 5])
      }
      switch topic {
      case .chase:
        context.drawLine(from: point(0, 0), to: point(1.2, 1.2), color: light, width: 2.5)
        context.drawLine(from: point(0, 0), to: point(parameter * 1.2, 1.2), color: amber, width: 2.5)
        // Events the runner calls simultaneous with the runner's position at ground time 0.6.
        let x = parameter * 0.6
        let meets = (0.6 - parameter * x) / (1 - parameter)
        context.drawLine(
          from: point(x, 0.6), to: point(min(extent, meets), 0.6 + parameter * (min(extent, meets) - x)),
          color: .white, width: 1.5, dash: [4, 4])
        context.drawDot(at: point(x, 0.6), radius: 5, color: amber)
        if meets <= extent { context.drawDot(at: point(meets, meets), radius: 5, color: light) }
      case .rapidity:
        let beta = Motion.speed(rapidity: parameter)
        for (index, end) in [(beta * extent, extent), (extent, beta * extent)].enumerated() {
          context.drawLine(
            from: point(0, 0), to: point(end.0, end.1), color: index == 0 ? amber : aqua, width: 3)
        }
        drawHyperbola(context, radius: 0.5, extent: extent, point: point)
        let gamma = Motion.gamma(beta)
        if 0.5 * gamma <= extent {
          context.drawDot(at: point(0.5 * gamma * beta, 0.5 * gamma), radius: 5, color: amber)
        }
      case .minkowski:
        drawHyperbola(context, radius: 4, extent: extent, point: point)
        let event = Event(3, 5).boosted(parameter)
        context.drawLine(from: point(0, 0), to: point(event.x, event.t), color: amber, width: 2.5)
        context.drawDot(at: point(event.x, event.t), radius: 6, color: amber)
      default:
        let color: Color = abs(parameter - 5) < 0.005 ? light : parameter < 5 ? aqua : amber
        context.drawLine(from: point(0, 0), to: point(parameter, 5), color: color, width: 2.5)
        context.drawDot(at: point(parameter, 5), radius: 6, color: color)
      }
      context.drawDot(at: point(0, 0), radius: 4, color: .white)
    }.frame(height: 230).labDiagramSurface().accessibilityHidden(true)
  }

  private func drawHyperbola(
    _ context: GraphicsContext, radius: Double, extent: Double, point: (Double, Double) -> CGPoint
  ) {
    let edge = sqrt(extent * extent - radius * radius)
    var path = Path()
    for step in 0...80 {
      let x = edge * (Double(step) / 40 - 1)
      let next = point(x, hypot(radius, x))
      if step == 0 { path.move(to: next) } else { path.addLine(to: next) }
    }
    context.stroke(path, with: .color(.white.opacity(0.55)), lineWidth: 1.3)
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
