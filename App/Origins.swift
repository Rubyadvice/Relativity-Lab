import RelativityPhysics
import SwiftUI

#if os(iOS)
  import QuickLook
#endif

enum Origin: String, CaseIterable {
  case measurements = "Comparing clocks"
  case gravity = "Detecting curvature"
  case geometry = "Finding the metric"
  case redshift = "Comparing clock rates"
}

struct OriginsReader: View {
  @Binding var topic: Origin
  let measuredTrainSpeed: Double
  let measuredCabinTime: Double
  let measuredCabinFreeFall: Bool
  let measuredRedshift: GravitationalClocks?
  let measuredOrbitPreset: OrbitPreset
  let measuredOrbitCycles: Int
  let explore: (Lab) -> Void
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  #if os(iOS)
    @State private var previewPDF: URL?
  #endif

  private var isCompact: Bool { horizontalSizeClass == .compact }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("Origins and Derivations").font(isCompact ? .title.bold() : .system(.largeTitle))
      ScrollView(.horizontal) {
        GlassSelection("Chapter", selection: $topic, options: Origin.allCases) { $0.rawValue }
      }.scrollIndicators(.hidden)
      Divider()
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          switch topic {
          case .measurements:
            heading("How can two observers compare measurements?")
            Text(
              "A clock can timestamp a nearby event. To timestamp two distant lightning strikes, the embankment observer places a clock at each strike site. Those clocks need an agreed synchronization procedure."
            )
            heading("Set a distant clock with a round trip")
            Text(
              "Clock A emits a pulse at 0 μs and receives its reflection at 10 μs. Using Einstein synchronization, the observer assigns the reflection at B the midpoint time, 5 μs. This convention assigns equal travel times to the outward and return legs. A train crew can apply exactly the same procedure to clocks at rest aboard the train."
            )
            heading("Timestamp the strikes where they happen")
            Text(
              "Let the rear and front bolts strike at x = −1 and +1 light-years at embankment time t = 0. The passenger at the midpoint moves toward the front flash, so it arrives first. Arrival order alone cannot settle emission order. Instead, read the synchronized train clock passing each strike at the instant it occurs."
            )
            formula(
              #"<math display="block"><mrow><mi>Δ</mi><msup><mi>t</mi><mo>′</mo></msup><mo>=</mo><mi>γ</mi><mrow><mo>(</mo><mi>Δ</mi><mi>t</mi><mo>−</mo><mfrac><mrow><mi>v</mi><mspace width="0.12em"/><mi>Δ</mi><mi>x</mi></mrow><msup><mi>c</mi><mn>2</mn></msup></mfrac><mo>)</mo></mrow><mo>,</mo><mspace width="1.4em"/><mi>γ</mi><mo>=</mo><mfrac><mn>1</mn><msqrt><mrow><mn>1</mn><mo>−</mo><msup><mi>v</mi><mn>2</mn></msup><mo>/</mo><msup><mi>c</mi><mn>2</mn></msup></mrow></msqrt></mfrac></mrow></math>"#,
              accessible: "Δt′ = γ(Δt − vΔx/c²), γ = 1/√(1 − v²/c²)")
            Text(
              "Subtracting the Lorentz time coordinates of the two emissions gives this expression, with Δ meaning front minus rear. At v = 0.6c, γ = 1.25. The platform clocks give Δt = 0; the train clocks give Δt′ = −1.5 years. Thus the train assigns the front emission an earlier time even after accounting for light travel."
            )
            source(
              "Relativity: The Special and the General Theory · §§8–9",
              "Einstein_Penrose_Geroch_Relativity")
            VStack(alignment: .leading, spacing: 8) {
              Text("Strike times in the train frame").font(.headline)
              Text("Chapter example · 0.60c · front strike 1.50 yr earlier")
              if measuredTrainSpeed >= 0 {
                let delta = abs(
                  TrainLightning(speed: measuredTrainSpeed).strikeDifference(trainFrame: true))
                let result =
                  delta > 0
                  ? "front strike " + number(delta) + " yr earlier" : "simultaneous strikes"
                Text("Your measurement · " + number(measuredTrainSpeed) + "c · " + result)
                  .foregroundStyle(labInk)
              }
              Button("Expand train experiment") { explore(.train) }
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
              .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
          case .gravity:
            heading("What can you measure inside a falling cabin?")
            Text(
              "Einstein’s equivalence argument starts with universal free fall. Release a proof mass beside a freely falling observer and both initially accelerate together. The observer’s accelerometer reads zero. To look for a gravitational gradient, release a second mass a small distance away and track their separation."
            )
            heading("Subtract the accelerations")
            formula(
              #"<math display="block"><mrow><mi>g</mi><mo>(</mo><mi>r</mi><mo>)</mo><mo>=</mo><mo>−</mo><mfrac><mrow><mi>G</mi><mi>M</mi></mrow><msup><mi>r</mi><mn>2</mn></msup></mfrac></mrow></math><math display="block"><mrow><mi>Δ</mi><msub><mi>a</mi><mi>r</mi></msub><mo>≈</mo><mfrac><mrow><mi>d</mi><mi>g</mi></mrow><mrow><mi>d</mi><mi>r</mi></mrow></mfrac><mspace width="0.16em"/><msub><mi>ξ</mi><mi>r</mi></msub><mo>=</mo><mfrac><mrow><mn>2</mn><mi>G</mi><mi>M</mi></mrow><msup><mi>r</mi><mn>3</mn></msup></mfrac><mspace width="0.16em"/><msub><mi>ξ</mi><mi>r</mi></msub></mrow></math>"#,
              accessible: "g(r) = −GM/r², Δaᵣ ≈ (dg/dr) ξᵣ = (2GM/r³) ξᵣ")
            Text(
              "Here ξᵣ is the initial outward separation. The inner mass accelerates inward more strongly, so the gap grows. For a sideways separation ξ⊥, the inward directions differ by a small angle ξ⊥/r. Multiplying that angle by GM/r² gives a relative acceleration −(GM/r³) ξ⊥. The two sideways gaps shrink."
            )
            heading("Translate the cabin measurement into curvature")
            formula(
              #"<math display="block"><mrow><mfrac><mrow><msup><mi>d</mi><mn>2</mn></msup><msup><mi>ξ</mi><mi>i</mi></msup></mrow><mrow><mi>d</mi><msup><mi>τ</mi><mn>2</mn></msup></mrow></mfrac><mo>=</mo><mo>−</mo><msup><mi>c</mi><mn>2</mn></msup><mspace width="0.12em"/><msubsup><mi>R</mi><mrow><mspace width="0.15em"/><mn>0</mn><mi>j</mi><mn>0</mn></mrow><mi>i</mi></msubsup><mspace width="0.12em"/><msup><mi>ξ</mi><mi>j</mi></msup></mrow></math>"#,
              accessible: "d²ξⁱ/dτ² = −c² Rⁱ₀ⱼ₀ ξʲ")
            Text(
              "This is geodesic deviation in a freely falling orthonormal frame, with x⁰ = cτ on the central path and the curvature sign convention shown. The measured accelerations per unit separation determine tidal components of the Riemann tensor. A falling frame removes the shared acceleration at its origin, while measurements across the cabin still reveal curvature."
            )
            source(
              "The Foundation of the General Theory of Relativity · §§2–4, 12–13",
              "1916- The Foundation of the General Theory of Relativity (Einstein)")
            VStack(alignment: .leading, spacing: 8) {
              Text("Compare the bead separations").font(.headline)
              Text(
                cabinReading("Chapter example", freeFall: true, seconds: FallingCabin.exampleTime))
              if measuredCabinTime >= 0 {
                Text(
                  cabinReading(
                    "Your measurement", freeFall: measuredCabinFreeFall,
                    seconds: measuredCabinTime)
                ).foregroundStyle(labInk)
              }
              Button("Expand falling cabin") { explore(.cloud) }
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
              .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
          case .geometry:
            heading("Which geometry describes the Sun’s exterior?")
            Text(
              "With signature (−,+,+,+), a metric gives ds² = gμν dxμ dxν. A clock measures dτ = √(−ds²)/c along its timelike path. Light follows null geodesics, for which ds² = 0. Extremizing proper time for a freely falling test body gives the geodesic equation. Using it requires knowing the metric first."
            )
            formula(
              #"<math display="block"><mrow><mfrac><mrow><msup><mi>d</mi><mn>2</mn></msup><msup><mi>x</mi><mi>μ</mi></msup></mrow><mrow><mi>d</mi><msup><mi>τ</mi><mn>2</mn></msup></mrow></mfrac><mo>+</mo><msubsup><mi>Γ</mi><mrow><mi>α</mi><mi>β</mi></mrow><mi>μ</mi></msubsup><mfrac><mrow><mi>d</mi><msup><mi>x</mi><mi>α</mi></msup></mrow><mrow><mi>d</mi><mi>τ</mi></mrow></mfrac><mfrac><mrow><mi>d</mi><msup><mi>x</mi><mi>β</mi></msup></mrow><mrow><mi>d</mi><mi>τ</mi></mrow></mfrac><mo>=</mo><mn>0</mn></mrow></math>"#,
              accessible: "d²xᵘ/dτ² + Γᵘₐᵦ (dxᵃ/dτ)(dxᵇ/dτ) = 0")
            heading("Give the metric a field equation")
            Text(
              "The equivalence principle supplies the local free-fall description. An additional physical law determines how geometry responds to energy, momentum and stress. In Einstein’s equation the combination of Ricci curvature and its trace has vanishing covariant divergence, consistent with local stress-energy conservation. The Newtonian limit fixes the coupling strength."
            )
            formula(
              #"<math display="block"><mrow><msub><mi>R</mi><mrow><mi>μ</mi><mi>ν</mi></mrow></msub><mo>−</mo><mfrac><mn>1</mn><mn>2</mn></mfrac><msub><mi>g</mi><mrow><mi>μ</mi><mi>ν</mi></mrow></msub><mi>R</mi><mo>=</mo><mfrac><mrow><mn>8</mn><mi>π</mi><mi>G</mi></mrow><msup><mi>c</mi><mn>4</mn></msup></mfrac><msub><mi>T</mi><mrow><mi>μ</mi><mi>ν</mi></mrow></msub></mrow></math>"#,
              accessible: "Rμν − ½gμν R = (8πG/c⁴) Tμν")
            heading("Recover both halves of Newtonian gravity")
            Text(
              "Assume a weak, nearly static field, slow test bodies and matter dominated by rest-mass density ρ. Write g₀₀ ≈ −(1 + 2Φ/c²), with x⁰ = ct. The dominant connection term in the geodesic equation is Γⁱ₀₀ ≈ ∂ᵢΦ/c², giving acceleration −∇Φ. Independently, the time-time component of the trace-reversed field equation gives R₀₀ ≈ 4πGρ/c². The weak-field metric gives R₀₀ ≈ ∇²Φ/c². Equating them yields Poisson’s equation."
            )
            formula(
              #"<math display="block"><mrow><mfrac><mrow><msup><mi>d</mi><mn>2</mn></msup><mi mathvariant="bold">x</mi></mrow><mrow><mi>d</mi><msup><mi>t</mi><mn>2</mn></msup></mrow></mfrac><mo>≈</mo><mo>−</mo><mo>∇</mo><mi>Φ</mi><mo>,</mo><mspace width="1.8em"/><msup><mo>∇</mo><mn>2</mn></msup><mi>Φ</mi><mo>≈</mo><mn>4</mn><mi>π</mi><mi>G</mi><mi>ρ</mi></mrow></math>"#,
              accessible: "d²x/dt² ≈ −∇Φ, ∇²Φ ≈ 4πGρ")
            heading("Keep the first relativistic correction")
            Text(
              "For an isolated spherical Sun, the exterior vacuum solution is Schwarzschild. In its orbital equation for u = 1/r, the correction to the Newtonian equation is +3GMu²/c². It shifts the angle between successive closest approaches. For semimajor axis a and eccentricity e, the leading shift is 6πGM/[a(1−e²)c²] radians per orbit. For Mercury that accumulates to about 43 arcseconds per century beyond the Newtonian prediction."
            )
            source(
              "The Principle of Relativity · general-theory paper", "196174216674_10151069422921675"
            )
            source(
              "The Meaning of Relativity · lectures III and IV",
              "_Albert_Einstein__Brian_Greene__The_meaning_of_rel_BookZZ.org_")
            VStack(alignment: .leading, spacing: 8) {
              Text("Track the direction of closest approach").font(.headline)
              Text("Chapter example · Mercury · approximately 43″ per century")
              if measuredOrbitCycles >= 0 {
                let preset = measuredOrbitPreset
                let mean =
                  number(preset.displayedAdvance(preset.orbit.advance))
                  + (preset == .mercury ? "″ per century" : "° per cycle")
                Text(
                  "Your measurement · " + (preset == .mercury ? "Mercury" : "Compact orbit")
                    + " · " + String(measuredOrbitCycles) + " completed cycles · " + mean
                )
                .foregroundStyle(labInk)
              }
              Button("Expand perihelion experiment") { explore(.orbit) }
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
              .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
          case .redshift:
            heading("Why do the pulses arrive farther apart?")
            Text(
              "Hold one clock above another and send a flash upward every second on the lower clock. In a static field each flash takes the same coordinate time to make the trip. The upper receiver measures more than one second between arrivals because its proper time runs faster."
            )
            formula(
              #"<math display="block"><mrow><mi>α</mi><mo>(</mo><mi>r</mi><mo>)</mo><mo>=</mo><msqrt><mrow><mn>1</mn><mo>−</mo><mfrac><mrow><mn>2</mn><mi>G</mi><mi>M</mi></mrow><mrow><mi>r</mi><msup><mi>c</mi><mn>2</mn></msup></mrow></mfrac></mrow></msqrt><mo>,</mo><mspace width="1.5em"/><mfrac><msub><mi>ν</mi><mtext>received</mtext></msub><msub><mi>ν</mi><mtext>emitted</mtext></msub></mfrac><mo>=</mo><mfrac><mrow><mi>α</mi><mo>(</mo><mtext>sender</mtext><mo>)</mo></mrow><mrow><mi>α</mi><mo>(</mo><mtext>receiver</mtext><mo>)</mo></mrow></mfrac></mrow></math>"#,
              accessible: "α(r) = √(1 − 2GM/(rc²)), νreceived / νemitted = α(sender) / α(receiver)")
            Text(
              "Send the flashes downward and the ratio flips. The lower receiver now measures a higher frequency. Each observer beside a clock still measures the same local speed of light."
            )
            VStack(alignment: .leading, spacing: 8) {
              Text("Compare clock gains").font(.headline)
              Text(clockReading("Chapter example", GravitationalClocks(body: .earth, height: 100)))
              if let measuredRedshift {
                Text(clockReading("Your measurement", measuredRedshift)).foregroundStyle(labInk)
              }
              Button("Expand redshift experiment") { explore(.clocks) }
            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
              .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
          }
        }.frame(maxWidth: 760, alignment: .leading).padding(.bottom, 20).textSelection(.enabled)
      }.id(topic)
    }.padding(isCompact ? 16 : 28).frame(maxWidth: 816).frame(maxWidth: .infinity)
    #if os(iOS)
      .quickLookPreview($previewPDF)
    #endif
  }
  private func clockReading(_ label: String, _ clocks: GravitationalClocks) -> String {
    let gain = clocks.upperGain(lowerSeconds: 86_400)
    let isEarth = clocks.body == .earth
    let result = isEarth ? number(gain * 1e9, 2) + " ns" : number(gain, 2) + " s"
    return label + " · " + (isEarth ? "Earth" : "Compact star") + " · "
      + number(clocks.height, 0) + " m · upper gains " + result + " per lower day"
  }

  private func cabinReading(_ label: String, freeFall: Bool, seconds: Double) -> String {
    let sample = FallingCabin(freeFall: freeFall).sample(at: seconds)
    return label + " · " + (freeFall ? "Free fall" : "Supported") + " · " + number(seconds) + " s"
      + "\nRadial " + number(sample.radial, 4) + " m · Sideways " + number(sample.transverse, 4)
      + " m"
  }

  private func heading(_ text: String) -> some View {
    Text(text).font(.system(.title2)).padding(.top, 6).accessibilityAddTraits(
      .isHeader)
  }
  private func formula(_ mathML: String, accessible: String) -> some View {
    MathEquationView(mathML, accessibleText: accessible)
  }
  private func source(_ title: String, _ name: String) -> some View {
    Group {
      if let url = Bundle.main.url(
        forResource: name, withExtension: "pdf", subdirectory: "References")
      {
        Button {
          #if os(iOS)
            previewPDF = url
          #else
            openExternalURL(url)
          #endif
        } label: {
          Label(title, systemImage: "doc.text")
        }
        #if os(macOS)
          .buttonStyle(.link)
        #else
          .buttonStyle(.bordered)
        #endif
      } else {
        Label(title, systemImage: "book.closed").foregroundStyle(.secondary)
      }
    }
  }
}
