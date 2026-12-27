import Foundation
import SwiftUI

/// Renders publication-grade MathML equations natively in SwiftUI with interactive hover/tap term descriptions.
struct MathEquationView: View {
  let mathML: String
  let accessibleText: String
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var inspected: MathTermInfo?

  private let blocks: [MathBlock]

  init(_ mathML: String, accessibleText: String) {
    self.mathML = mathML
    self.accessibleText = accessibleText
    self.blocks = MathMLParser.parse(mathML)
  }

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
    VStack(alignment: .leading, spacing: 0) {
      ScrollView(.horizontal) {
        VStack(alignment: .leading, spacing: 14) {
          ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            switch block {
            case .math(let node):
              MathNodeView(node: node, size: isTouchPlatform ? 23 : 27, inspected: $inspected)
                .foregroundStyle(labInk)
            case .note(let text):
              Text(text)
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
          }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
      }
      .scrollIndicators(.hidden)

      Divider()
        .overlay(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.07))

      Group {
        if let term = inspected {
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(term.symbol)
              .font(.system(.callout, design: .serif).weight(.semibold))
              .foregroundStyle(labWarm)
            Text(term.name)
              .font(.callout.weight(.semibold))
              .foregroundStyle(.primary)
            Text("— " + term.description)
              .font(.callout)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)
          }
          .transition(.opacity)
        } else {
          Text(isTouchPlatform ? "Tap any symbol to see its meaning" : "Hover over any symbol to see its meaning")
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
      }
      .padding(.horizontal, 22)
      .padding(.vertical, 10)
      .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
      .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: inspected)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      colorScheme == .dark
        ? Color.white.opacity(0.055)
        : Color(red: 0.957, green: 0.969, blue: 0.984),
      in: shape
    )
    .overlay {
      shape.strokeBorder(
        colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.10),
        lineWidth: 1
      )
      .allowsHitTesting(false)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibleText)
  }
}

// MARK: - Plain-English Glossary for Equation Terms

struct MathTermInfo: Equatable {
  let symbol: String
  let name: String
  let description: String
}

private enum MathGlossary {
  static func lookup(_ key: String) -> MathTermInfo? {
    entries[key]
  }

  private static let entries: [String: MathTermInfo] = [
    // Composite tensors & indexed quantities
    "gμν": .init(symbol: "gμν", name: "Metric tensor", description: "Acts as the local spacetime ruler and clock, turning coordinate steps into real distances and proper time."),
    "g^ad": .init(symbol: "gᵃᵈ", name: "Inverse metric tensor", description: "Raises tensor indices and contracts derivatives to build curvature from the metric."),
    "guu": .init(symbol: "gᵤᵤ", name: "Metric component", description: "Measures the squared length of a unit step along the u coordinate axis."),
    "gvv": .init(symbol: "gᵥᵥ", name: "Metric component", description: "Measures the squared length of a unit step along the v coordinate axis."),
    "guv": .init(symbol: "gᵤᵥ", name: "Off-diagonal metric term", description: "Captures how tilted the u and v coordinate axes are relative to each other."),
    "Rμν": .init(symbol: "Rμν", name: "Ricci curvature tensor", description: "Measures how a small cloud of freely falling particles changes volume as it moves through curved spacetime."),
    "R00": .init(symbol: "R₀₀", name: "Time-time Ricci curvature", description: "Measures how freely falling particles focus inward toward a mass—the relativistic link to Newtonian gravity."),
    "Gμν": .init(symbol: "Gμν", name: "Einstein tensor", description: "The divergence-free combination of spacetime curvature (Rμν − ½gμνR) that equals the matter source."),
    "Tμν": .init(symbol: "Tμν", name: "Stress-energy tensor", description: "Encodes energy density, momentum flow, and pressure—everything that acts as a source of gravity."),
    "T00": .init(symbol: "T⁰⁰", name: "Energy density", description: "Total energy per unit volume measured in the detector’s frame."),
    "T0x": .init(symbol: "T⁰ˣ", name: "Energy flux", description: "Rate at which energy flows across a surface in the x direction."),
    "Txx": .init(symbol: "Tˣˣ", name: "Momentum flux", description: "Rate at which x-momentum crosses a surface—pressure and moving matter both contribute."),
    "Hμν": .init(symbol: "Hμν", name: "Trial curvature tensor", description: "A test combination Rμν + a·gμνR used to find the unique trace coefficient that conserves energy."),
    "Γ": .init(symbol: "Γ", name: "Christoffel symbol", description: "Measures how coordinate axes twist and curve from point to point, guiding freely falling objects."),
    "Ri0j0": .init(symbol: "Rⁱ₀ⱼ₀", name: "Tidal Riemann curvature", description: "The exact components of spacetime curvature that stretch and squeeze a falling cloud of particles."),
    "Rabcd": .init(symbol: "Rᵃ_bcd", name: "Riemann curvature tensor", description: "Measures the full intrinsic curvature of spacetime—how much a vector rotates around an infinitesimal loop."),
    "er": .init(symbol: "eᵣ", name: "Radial unit vector", description: "Local measuring arrow pointing straight outward from the center."),
    "eθ": .init(symbol: "eθ", name: "Tangential unit vector", description: "Local measuring arrow pointing along the circle’s direction of motion."),
    "∇θ": .init(symbol: "∇θ", name: "Covariant derivative", description: "Measures true change in a vector by accounting for both its components and the turning basis."),
    "∇²": .init(symbol: "∇²", name: "Laplacian operator", description: "Measures how sharply a field curves away from its surrounding average."),
    "∂b": .init(symbol: "∂", name: "Partial derivative", description: "Rate of change of a metric component with respect to a single coordinate."),
    "∂c": .init(symbol: "∂", name: "Partial derivative", description: "Rate of change of a component with respect to a single coordinate."),
    "∂d": .init(symbol: "∂", name: "Partial derivative", description: "Rate of change of a component with respect to a single coordinate."),
    "νreceived": .init(symbol: "ν_received", name: "Received frequency", description: "Number of light wave crests counted per local second by the receiving clock."),
    "νemitted": .init(symbol: "ν_emitted", name: "Emitted frequency", description: "Number of light wave crests sent out per local second by the emitting clock."),
    "slat": .init(symbol: "s_lat", name: "Latitude path length", description: "Distance traveled by following a constant-latitude circle instead of a great-circle geodesic."),
    "η1": .init(symbol: "η₁", name: "First rapidity", description: "The boost angle of the first change of speed."),
    "η2": .init(symbol: "η₂", name: "Second rapidity", description: "The boost angle of the second change of speed, measured by whoever is already moving."),
    "η12": .init(symbol: "η₁₂", name: "Combined rapidity", description: "The boost angle of both changes of speed together: a plain sum."),
    "L0": .init(symbol: "L₀", name: "Rest length", description: "Length measured by someone moving along with the object."),
    "ξr": .init(symbol: "ξᵣ", name: "Radial separation", description: "Small outward distance between two freely falling particles along the line to Earth’s center."),
    "ξi": .init(symbol: "ξⁱ", name: "Separation vector", description: "Small displacement between two neighboring freely falling particles used to detect curvature."),
    "ξj": .init(symbol: "ξʲ", name: "Separation vector", description: "Small displacement between two neighboring freely falling particles used to detect curvature."),
    "ar": .init(symbol: "aᵣ", name: "Radial acceleration", description: "Relative outward acceleration pulling radially separated falling particles apart."),

    // Single symbols
    "Δ": .init(symbol: "Δ", name: "Change / difference", description: "Difference between two measurements or events (for example, front strike minus rear strike)."),
    "t": .init(symbol: "t", name: "Coordinate time", description: "Time recorded by synchronized clocks in the chosen reference frame."),
    "τ": .init(symbol: "τ", name: "Proper time", description: "Actual elapsed time ticked off by a clock moving along its own path through spacetime."),
    "γ": .init(symbol: "γ", name: "Lorentz factor", description: "Measures how much time slows and lengths contract as speed approaches the speed of light."),
    "v": .init(symbol: "v", name: "Relative speed", description: "Speed of the moving observer or frame relative to the rest frame."),
    "x": .init(symbol: "x", name: "Spatial position", description: "Coordinate location along the direction of motion."),
    "c": .init(symbol: "c", name: "Speed of light", description: "The invariant speed of light in vacuum (299,792,458 m/s) linking time and space."),
    "G": .init(symbol: "G", name: "Gravitational constant", description: "Universal constant setting how strongly mass and energy curve spacetime."),
    "M": .init(symbol: "M", name: "Central mass", description: "Mass of the star or planet creating the surrounding gravitational field."),
    "r": .init(symbol: "r", name: "Radial distance", description: "Distance from the center of the spherical mass."),
    "g": .init(symbol: "g", name: "Gravitational acceleration", description: "Inward acceleration experienced by a freely falling object near the mass."),
    "R": .init(symbol: "R", name: "Ricci scalar / radius", description: "In field equations, the trace of Ricci curvature; on a sphere, its radius."),
    "T": .init(symbol: "T", name: "Stress-energy trace", description: "Contracted sum of energy density and pressures (zero for pure light, negative for slow matter)."),
    "Φ": .init(symbol: "Φ", name: "Gravitational potential", description: "Newtonian potential whose spatial slope gives the familiar downward pull of gravity."),
    "ρ": .init(symbol: "ρ", name: "Mass density", description: "Amount of rest mass packed per unit volume of space."),
    "α": .init(symbol: "α", name: "Lapse / deflection angle", description: "Relates local proper clock rate to coordinate time, or measures total starlight bending."),
    "κ": .init(symbol: "κ", name: "Einstein coupling", description: "Proportionality factor (8πG/c⁴) converting stress-energy into spacetime curvature."),
    "π": .init(symbol: "π", name: "Pi (3.14159…)", description: "Geometric constant appearing from spherical symmetry and 3D flux conservation."),
    "ε": .init(symbol: "ε", name: "Energy density", description: "Total energy per unit volume, including both matter and electromagnetic radiation."),
    "p": .init(symbol: "p", name: "Pressure", description: "Isotropic pressure of matter or light—in General Relativity, pressure also creates gravity."),
    "b": .init(symbol: "b", name: "Impact parameter", description: "Closest straight-line distance a distant light ray would pass from the Sun’s center."),
    "β": .init(symbol: "β", name: "Speed fraction (v/c)", description: "Velocity divided by the speed of light, ranging from 0 to 1."),
    "a": .init(symbol: "a", name: "Trace coefficient", description: "Tunable coefficient on gμνR; only a = −½ satisfies local energy-momentum conservation."),
    "s": .init(symbol: "s", name: "Spacetime interval", description: "Invariant distance between nearby events that every observer agrees on."),
    "d": .init(symbol: "d", name: "Differential / distance", description: "An infinitesimal step along a path (or great-circle angular distance on a sphere)."),
    "C": .init(symbol: "C", name: "Circumference", description: "Total rim length measured by comoving rulers laid end-to-end around the rotating disk."),
    "K": .init(symbol: "K", name: "Gaussian curvature", description: "Intrinsic curvature of a surface (1/R² on a sphere of radius R)."),
    "A": .init(symbol: "A", name: "Loop area / triangle angle", description: "Enclosed area of a transport loop (or interior angle of a spherical triangle)."),
    "B": .init(symbol: "B", name: "Triangle angle", description: "Second interior angle of the spherical triangle."),
    "θ": .init(symbol: "θ", name: "Angle", description: "Angular position around a circle or angle between two basis vectors."),
    "φ": .init(symbol: "φ", name: "Latitude", description: "Angular distance north or south of the sphere’s equator."),
    "η": .init(symbol: "η", name: "Rapidity", description: "The angle of a boost. Unlike speeds, rapidities along one line simply add."),
    "L": .init(symbol: "L", name: "Measured length", description: "Length found by marking both ends of a moving object at the same moment."),
    "q": .init(symbol: "q", name: "Electric charge", description: "How strongly a particle responds to electric and magnetic fields."),
    "ℏ": .init(symbol: "ℏ", name: "Reduced Planck constant", description: "Sets the scale at which quantum waves and discrete steps appear."),
    "n": .init(symbol: "n", name: "Winding number", description: "A whole number of waves that fit around the hidden circle."),
    "E": .init(symbol: "E", name: "Energy", description: "Any energy an object gains or loses at rest, including heat and trapped light."),
    "m": .init(symbol: "m", name: "Mass", description: "Resistance to being pushed, and a source of gravity."),
    "λ": .init(symbol: "λ", name: "Longitude", description: "East-west angular coordinate around the sphere."),
    "k": .init(symbol: "k", name: "Grid shear", description: "How strongly the oblique coordinate grid is tilted relative to Cartesian axes."),
    "u": .init(symbol: "u", name: "Grid coordinate u", description: "First Gaussian coordinate label along the sheared grid."),
    "V": .init(symbol: "V", name: "Vector", description: "A physical arrow whose geometric direction stays constant even as local axes rotate."),
    "∇": .init(symbol: "∇", name: "Gradient operator", description: "Measures how rapidly a field changes across space."),
    "∂": .init(symbol: "∂", name: "Partial derivative", description: "Rate of change with respect to a single coordinate while holding others fixed."),
  ]
}

// MARK: - MathML AST & Native SwiftUI Renderer

private enum MathBlock {
  case math(MathNode)
  case note(String)
}

private indirect enum MathNode {
  case row([MathNode])
  case mi(String, bold: Bool)
  case mn(String)
  case mo(String)
  case mtext(String)
  case mspace(CGFloat)
  case mfrac(MathNode, MathNode)
  case msqrt(MathNode)
  case msup(MathNode, MathNode)
  case msub(MathNode, MathNode)
  case msubsup(MathNode, MathNode, MathNode)

  var flatText: String {
    switch self {
    case .row(let children): children.map(\.flatText).joined()
    case .mi(let s, _), .mn(let s), .mo(let s), .mtext(let s): s
    case .mspace: ""
    case .mfrac(let a, let b): "\(a.flatText)/\(b.flatText)"
    case .msqrt(let a): "√(\(a.flatText))"
    case .msup(let a, let b): "\(a.flatText)\(b.flatText)"
    case .msub(let a, let b): "\(a.flatText)\(b.flatText)"
    case .msubsup(let a, let b, let c): "\(a.flatText)\(b.flatText)\(c.flatText)"
    }
  }

  /// Resolves a whole composite term (e.g. gμν, Rμν, Γ, T00) when available.
  var compositeTerm: MathTermInfo? {
    switch self {
    case .msub(let base, let sub):
      let key = base.flatText + sub.flatText
      return MathGlossary.lookup(key)
    case .msup(let base, let sup):
      if sup.flatText == "′" { return MathGlossary.lookup(base.flatText) }
      let key = base.flatText + sup.flatText
      return MathGlossary.lookup(key) ?? (base.flatText == "g" && sup.flatText == "ad" ? MathGlossary.lookup("g^ad") : nil)
    case .msubsup(let base, let sub, let sup):
      if base.flatText == "Γ" { return MathGlossary.lookup("Γ") }
      if base.flatText == "R" && sub.flatText.contains("0j0") { return MathGlossary.lookup("Ri0j0") }
      if base.flatText == "R" && sub.flatText.contains("bcd") { return MathGlossary.lookup("Rabcd") }
      return MathGlossary.lookup(base.flatText + sub.flatText + sup.flatText) ?? MathGlossary.lookup(base.flatText)
    case .mi(let s, _):
      return MathGlossary.lookup(s)
    case .mo(let s):
      if s == "∇" || s == "∂" { return MathGlossary.lookup(s) }
      return nil
    default:
      return nil
    }
  }
}

private struct MathNodeView: View {
  let node: MathNode
  let size: CGFloat
  @Binding var inspected: MathTermInfo?
  @State private var isHovered = false

  var body: some View {
    if let term = node.compositeTerm, shouldWrapWholeTerm {
      rawContent
        .padding(.horizontal, 2)
        .padding(.vertical, 1)
        .background(
          isHovered || inspected == term ? labWarm.opacity(0.16) : .clear,
          in: RoundedRectangle(cornerRadius: 6, style: .continuous)
        )
        .foregroundStyle(isHovered || inspected == term ? labWarm : labInk)
        .contentShape(Rectangle())
        .onHover { hovering in
          isHovered = hovering
          if hovering {
            inspected = term
          } else if inspected == term {
            inspected = nil
          }
        }
        .onTapGesture {
          inspected = (inspected == term) ? nil : term
        }
    } else {
      rawContent
    }
  }

  private var shouldWrapWholeTerm: Bool {
    switch node {
    case .msub, .msubsup, .mi:
      return true
    case .msup(let base, let sup):
      // Treat T00, T0x, Txx, g^ad, ∇² as whole terms; keep simple squares like c², v² inspectable on base.
      let key = base.flatText + sup.flatText
      return MathGlossary.lookup(key) != nil || (base.flatText == "g" && sup.flatText == "ad")
    case .mo(let s):
      return s == "∇" || s == "∂"
    default:
      return false
    }
  }

  @ViewBuilder private var rawContent: some View {
    switch node {
    case .row(let children):
      HStack(alignment: .center, spacing: 2) {
        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
          MathNodeView(node: child, size: size, inspected: $inspected)
        }
      }

    case .mi(let text, let bold):
      let isFunction = text.count > 1 && text.allSatisfy(\.isLetter)
      let isUpright = isFunction || text == "Δ" || text == "Γ" || text == "Φ" || text == "π"
        || text == "Λ" || bold
      Text(text)
        .font(.system(size: size, weight: bold ? .bold : .regular, design: .serif))
        .italic(!isUpright)
        .padding(.horizontal, isFunction ? 2 : 0)

    case .mn(let text):
      Text(text)
        .font(.system(size: size, weight: .regular, design: .serif))

    case .mo(let text):
      let wide = ["=", "+", "−", "-", "≈", "⇒", "∝", "⋅"].contains(text)
      let isParen = ["(", ")", "[", "]", "|"].contains(text)
      Text(text)
        .font(.system(size: isParen ? size * 1.06 : size, weight: .regular, design: .serif))
        .padding(.horizontal, wide ? 5 : (text == "," ? 1.5 : 0))

    case .mtext(let text):
      Text(text)
        .font(.system(size: size * 0.76, weight: .regular, design: .default))
        .padding(.horizontal, 2)

    case .mspace(let em):
      Color.clear.frame(width: max(2, em * size * 0.65), height: 1)

    case .mfrac(let num, let den):
      VStack(spacing: 3) {
        MathNodeView(node: num, size: size * 0.80, inspected: $inspected)
          .padding(.horizontal, 4)
        Rectangle()
          .frame(height: max(1.2, size * 0.055))
        MathNodeView(node: den, size: size * 0.80, inspected: $inspected)
          .padding(.horizontal, 4)
      }
      .fixedSize(horizontal: true, vertical: false)
      .padding(.horizontal, 3)

    case .msqrt(let inner):
      HStack(alignment: .center, spacing: 0) {
        Text("√")
          .font(.system(size: size * 1.18, weight: .light, design: .serif))
          .padding(.trailing, 1)
        MathNodeView(node: inner, size: size * 0.92, inspected: $inspected)
          .padding(.top, 2)
          .padding(.horizontal, 4)
          .overlay(alignment: .top) {
            Rectangle().frame(height: max(1.2, size * 0.052))
          }
      }

    case .msup(let base, let exp):
      HStack(alignment: .top, spacing: 0.5) {
        MathNodeView(node: base, size: size, inspected: $inspected)
        MathNodeView(node: exp, size: size * 0.66, inspected: $inspected)
          .offset(y: -size * 0.24)
      }

    case .msub(let base, let sub):
      HStack(alignment: .bottom, spacing: 0.5) {
        MathNodeView(node: base, size: size, inspected: $inspected)
        MathNodeView(node: sub, size: size * 0.66, inspected: $inspected)
          .offset(y: size * 0.16)
      }

    case .msubsup(let base, let sub, let sup):
      HStack(alignment: .center, spacing: 1) {
        MathNodeView(node: base, size: size, inspected: $inspected)
        VStack(alignment: .leading, spacing: 0) {
          MathNodeView(node: sup, size: size * 0.62, inspected: $inspected)
          MathNodeView(node: sub, size: size * 0.62, inspected: $inspected)
        }
      }
    }
  }
}

// MARK: - Lightweight Foundation XMLParser for MathML

private final class MathMLParser: NSObject, XMLParserDelegate {
  private struct Frame {
    let tag: String
    let bold: Bool
    let widthEm: CGFloat
    var text: String = ""
    var children: [MathNode] = []
  }

  private var stack: [Frame] = []
  private var blocks: [MathBlock] = []

  static func parse(_ snippet: String) -> [MathBlock] {
    let wrapped = "<root>\(snippet)</root>"
    guard let data = wrapped.data(using: .utf8) else { return [] }
    let delegate = MathMLParser()
    let parser = XMLParser(data: data)
    parser.delegate = delegate
    parser.parse()
    return delegate.blocks
  }

  func parser(
    _ parser: XMLParser, didStartElement elementName: String,
    namespaceURI: String?, qualifiedName qName: String?,
    attributes attributeDict: [String: String] = [:]
  ) {
    guard elementName != "root" else { return }
    let bold = attributeDict["mathvariant"] == "bold"
    let widthStr = attributeDict["width"]?.replacingOccurrences(of: "em", with: "") ?? "0.2"
    let widthEm = CGFloat(Double(widthStr) ?? 0.2)
    stack.append(Frame(tag: elementName, bold: bold, widthEm: widthEm))
  }

  func parser(_ parser: XMLParser, foundCharacters string: String) {
    guard !stack.isEmpty else { return }
    stack[stack.count - 1].text += string
  }

  func parser(
    _ parser: XMLParser, didEndElement elementName: String,
    namespaceURI: String?, qualifiedName qName: String?
  ) {
    guard elementName != "root", let frame = stack.popLast() else { return }
    let trimmed = frame.text.trimmingCharacters(in: .whitespacesAndNewlines)

    if frame.tag == "span" {
      if !trimmed.isEmpty { blocks.append(.note(trimmed)) }
      return
    }

    let node: MathNode
    switch frame.tag {
    case "math", "mrow":
      node = frame.children.count == 1 ? frame.children[0] : .row(frame.children)
    case "mi":
      node = .mi(trimmed, bold: frame.bold)
    case "mn":
      node = .mn(trimmed)
    case "mo":
      node = .mo(trimmed)
    case "mtext":
      node = .mtext(trimmed)
    case "mspace":
      node = .mspace(frame.widthEm)
    case "mfrac":
      if frame.children.count >= 2 {
        node = .mfrac(frame.children[0], frame.children[1])
      } else {
        node = .row(frame.children)
      }
    case "msqrt":
      node = .msqrt(frame.children.count == 1 ? frame.children[0] : .row(frame.children))
    case "msup":
      if frame.children.count >= 2 {
        node = .msup(frame.children[0], frame.children[1])
      } else {
        node = .row(frame.children)
      }
    case "msub":
      if frame.children.count >= 2 {
        node = .msub(frame.children[0], frame.children[1])
      } else {
        node = .row(frame.children)
      }
    case "msubsup":
      if frame.children.count >= 3 {
        node = .msubsup(frame.children[0], frame.children[1], frame.children[2])
      } else {
        node = .row(frame.children)
      }
    default:
      node = .row(frame.children)
    }

    if frame.tag == "math" {
      blocks.append(.math(node))
    } else if !stack.isEmpty {
      stack[stack.count - 1].children.append(node)
    }
  }
}
