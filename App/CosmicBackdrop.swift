import SwiftUI

enum CosmicMode: Equatable {
  /// Full Home choreography: scroll-driven solar eclipse transitioning into a gentle galaxy warp.
  case combined
  /// Solar eclipse & Einstein-ring lensing (Light bending, Schwarzschild metric, Mercury, History).
  case eclipse
  /// Relativistic 3D star-warp with Doppler tinting (Special relativity, Comparing clocks, Minkowski).
  case warp
  /// Drifting stars, nebula clouds, and subtle asteroids in a tidal field (Equivalence, Curvature, Redshift).
  case starfield
}

struct CosmicBackdrop: View {
  let mode: CosmicMode
  var scrollProgress: Double = 0
  var scrollVelocity: Double = 0
  var pointerLocation: CGPoint? = nil
  /// Lower intensity on text-heavy reading screens keeps typography crisp and effortless to read.
  var intensity: Double = 1.0

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  private struct StarParticle {
    let x: Double
    let y: Double
    let z: Double
    let size: Double
    let tint: Int  // 0: white, 1: aqua, 2: amber
    let isAsteroid: Bool
    let phase: Double
  }

  private static let stars: [StarParticle] = {
    var list: [StarParticle] = []
    list.reserveCapacity(180)
    for i in 0..<180 {
      // Deterministic low-discrepancy Halton-like sequence so stars are evenly & naturally scattered.
      let u = Double((i * 73 + 19) % 997) / 997.0
      let v = Double((i * 137 + 53) % 991) / 991.0
      let w = Double((i * 251 + 11) % 983) / 983.0
      let tint = (i % 9 == 0) ? 2 : (i % 5 == 0 ? 1 : 0)
      list.append(
        StarParticle(
          x: (u - 0.5) * 2.2,
          y: (v - 0.5) * 2.2,
          z: max(0.06, w),
          size: 0.75 + Double((i * 41) % 100) / 58.0,
          tint: tint,
          isAsteroid: i < 14,
          phase: Double(i) * 0.71
        )
      )
    }
    return list
  }()

  var body: some View {
    Group {
      if reduceTransparency {
        Color(red: 0.03, green: 0.045, blue: 0.07)
      } else {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: reduceMotion)) { timeline in
          let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
          Canvas { context, size in
            drawCosmos(context: context, size: size, time: t)
          }
        }
      }
    }
    .ignoresSafeArea()
    .modifier(CosmicBackgroundExtension())
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private struct CosmicBackgroundExtension: ViewModifier {
    func body(content: Content) -> some View {
      if #available(iOS 26, macOS 26, *) {
        content.backgroundExtensionEffect()
      } else {
        content
      }
    }
  }

  private func drawCosmos(context: GraphicsContext, size: CGSize, time: Double) {
    let w = size.width
    let h = size.height
    guard w > 1, h > 1 else { return }

    // 1. Deep cosmic obsidian base gradient
    let baseRect = CGRect(origin: .zero, size: size)
    context.fill(
      Path(baseRect),
      with: .linearGradient(
        Gradient(colors: [
          Color(red: 0.014, green: 0.024, blue: 0.048),
          Color(red: 0.022, green: 0.040, blue: 0.075),
          Color(red: 0.012, green: 0.020, blue: 0.040),
        ]),
        startPoint: .zero,
        endPoint: CGPoint(x: 0, y: h)
      )
    )

    let clampedScroll = min(1, max(0, scrollProgress))
    let px = pointerLocation.map { ($0.x / w - 0.5) * 2 } ?? 0
    let py = pointerLocation.map { ($0.y / h - 0.5) * 2 } ?? 0

    // 2. Soft ambient nebula light orbs (gives Liquid Glass cards real color depth to refract)
    let aquaCenter = CGPoint(
      x: w * (0.22 - px * 0.025),
      y: h * (0.68 - clampedScroll * 0.28 + sin(time * 0.18) * 0.02)
    )
    let aquaRadius = max(w, h) * 0.48
    context.fill(
      Path(
        ellipseIn: CGRect(
          x: aquaCenter.x - aquaRadius, y: aquaCenter.y - aquaRadius,
          width: aquaRadius * 2, height: aquaRadius * 2)),
      with: .radialGradient(
        Gradient(colors: [aqua.opacity(0.11 * intensity), .clear]),
        center: aquaCenter, startRadius: 10, endRadius: aquaRadius
      )
    )

    let amberCenter = CGPoint(
      x: w * (0.78 + px * 0.025),
      y: h * (0.30 + clampedScroll * 0.32 + cos(time * 0.15) * 0.02)
    )
    let amberRadius = max(w, h) * 0.44
    context.fill(
      Path(
        ellipseIn: CGRect(
          x: amberCenter.x - amberRadius, y: amberCenter.y - amberRadius,
          width: amberRadius * 2, height: amberRadius * 2)),
      with: .radialGradient(
        Gradient(colors: [amber.opacity(0.095 * intensity), .clear]),
        center: amberCenter, startRadius: 10, endRadius: amberRadius
      )
    )

    let showEclipse = (mode == .combined || mode == .eclipse)
    let showWarp = (mode == .combined || mode == .warp)
    let showAsteroids = (mode == .starfield || mode == .combined)

    let sunCenter = CGPoint(
      x: w * 0.52 + px * 18,
      y: h * (mode == .combined ? (0.28 - clampedScroll * 0.05) : 0.34) + py * 12
    )
    let sunRadius = min(w, h) * (mode == .combined ? 0.135 : 0.115)

    // Totality peaks smoothly around 42% scroll in combined/eclipse modes
    let focusPoint = mode == .combined ? 0.42 : 0.48
    let rawCurve = 1.0 - min(1.0, abs(clampedScroll - focusPoint) / 0.46)
    let totality = pow(max(0, rawCurve), 1.35)

    let lensCenter: CGPoint = {
      if mode == .starfield, let pointerLocation {
        return pointerLocation
      }
      return sunCenter
    }()

    let einsteinStrength: Double = {
      if showEclipse { return 1650 * (0.35 + totality * 0.95) * intensity }
      if mode == .starfield { return pointerLocation != nil ? 2100 : 950 }
      return 0
    }()

    // 3. Stars, Gravitational Lensing, Asteroids & Relativistic Warp Streaks
    let warpSpeed =
      showWarp
      ? (min(1.6, abs(scrollVelocity) * 1.4) + clampedScroll * (mode == .warp ? 0.55 : 0.28))
      : 0

    for star in Self.stars {
      let drift = time * (mode == .warp ? 0.018 : 0.0045)
      var z = (star.z - clampedScroll * (showWarp ? 0.52 : 0.14) - drift)
        .truncatingRemainder(dividingBy: 1.0)
      if z < 0 { z += 1.0 }
      z = max(0.06, z)

      let perspective = 0.46 / z
      var sx =
        w * 0.5 + (star.x * w * 0.52) * (showWarp ? perspective * 0.56 : 1.0)
        - px * (1 - z) * 28
      var sy =
        h * 0.5 + (star.y * h * 0.52) * (showWarp ? perspective * 0.56 : 1.0)
        - (showWarp ? 0 : clampedScroll * 110 * (1 - z))
        - py * (1 - z) * 28

      if mode == .starfield {
        // Gentle orbital/tidal drift
        sx += sin(time * 0.35 + star.phase) * 6 * (1 - z)
        sy += cos(time * 0.28 + star.phase) * 5 * (1 - z)
      }

      if einsteinStrength > 0 {
        let dx = sx - lensCenter.x
        let dy = sy - lensCenter.y
        let distSq = dx * dx + dy * dy + 950
        let push = einsteinStrength / distSq
        sx += dx * push
        sy += dy * push
      }

      guard sx >= -30, sx <= w + 30, sy >= -30, sy <= h + 30 else { continue }

      let alpha = min(0.9, (1 - z * 0.65) * (0.42 + (showEclipse ? totality * 0.42 : 0.25))) * intensity
      let radius = star.size * (showWarp ? min(2.0, 0.65 + (1 - z) * 0.95) : 1.0)
      let color: Color =
        star.tint == 2 ? amber : (star.tint == 1 ? aqua : .white)

      if showWarp && warpSpeed > 0.05 {
        let dx = sx - w * 0.5
        let dy = sy - h * 0.5
        let norm = max(1, hypot(dx, dy))
        let streak = min(26.0, warpSpeed * 18.0 * (1 - z))
        if streak > 1.2 {
          var line = Path()
          line.move(to: CGPoint(x: sx, y: sy))
          line.addLine(to: CGPoint(x: sx - dx / norm * streak, y: sy - dy / norm * streak))
          context.stroke(line, with: .color(color.opacity(alpha * 0.62)), lineWidth: max(0.8, radius * 0.85))
        }
      }

      if showAsteroids && star.isAsteroid {
        var rock = context
        rock.translateBy(x: sx, y: sy)
        rock.rotate(by: .radians(time * 0.45 + star.phase))
        let rect = CGRect(x: -radius * 1.9, y: -radius * 1.15, width: radius * 3.8, height: radius * 2.3)
        rock.fill(Path(ellipseIn: rect), with: .color(Color(white: 0.78).opacity(alpha * 0.72)))
      } else {
        let dot = CGRect(x: sx - radius, y: sy - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: dot), with: .color(color.opacity(alpha)))
      }
    }

    // 4. Subtle tidal lens halo in starfield mode when hovering
    if mode == .starfield, let pointerLocation {
      let r = 85.0
      let bounds = CGRect(x: pointerLocation.x - r, y: pointerLocation.y - r, width: r * 2, height: r * 2)
      context.fill(
        Path(ellipseIn: bounds),
        with: .radialGradient(
          Gradient(colors: [aqua.opacity(0.14 * intensity), amber.opacity(0.05 * intensity), .clear]),
          center: pointerLocation, startRadius: 6, endRadius: r
        )
      )
    }

    // 5. Scroll-driven Solar / Lunar Eclipse Choreography
    if showEclipse {
      let moonOffsetY = (focusPoint - clampedScroll) * sunRadius * 3.0
      let moonOffsetX = (focusPoint - clampedScroll) * sunRadius * 0.82
      let moonCenter = CGPoint(x: sunCenter.x + moonOffsetX, y: sunCenter.y + moonOffsetY)

      // Silky pearlescent solar corona (blooms at totality)
      let coronaRadius = sunRadius * (2.5 + totality * 1.35)
      let coronaRect = CGRect(
        x: sunCenter.x - coronaRadius, y: sunCenter.y - coronaRadius,
        width: coronaRadius * 2, height: coronaRadius * 2
      )
      context.fill(
        Path(ellipseIn: coronaRect),
        with: .radialGradient(
          Gradient(stops: [
            .init(color: Color(red: 1.0, green: 0.94, blue: 0.80).opacity((0.44 + totality * 0.34) * intensity), location: 0),
            .init(color: amber.opacity((0.22 - totality * 0.04) * intensity), location: 0.24),
            .init(color: aqua.opacity((0.06 + totality * 0.14) * intensity), location: 0.55),
            .init(color: .clear, location: 1),
          ]),
          center: sunCenter,
          startRadius: sunRadius * 0.88,
          endRadius: coronaRadius
        )
      )

      // Subtle Einstein ring halo near peak totality
      if totality > 0.32 {
        let ringRadius = sunRadius * 1.18
        let ringRect = CGRect(
          x: sunCenter.x - ringRadius, y: sunCenter.y - ringRadius,
          width: ringRadius * 2, height: ringRadius * 2
        )
        context.stroke(
          Path(ellipseIn: ringRect),
          with: .color(aqua.opacity((totality - 0.32) * 0.38 * intensity)),
          lineWidth: 1.3
        )
      }

      // Solar photosphere
      let sunRect = CGRect(
        x: sunCenter.x - sunRadius, y: sunCenter.y - sunRadius,
        width: sunRadius * 2, height: sunRadius * 2
      )
      context.fill(
        Path(ellipseIn: sunRect),
        with: .radialGradient(
          Gradient(stops: [
            .init(color: Color(red: 1.0, green: 0.99, blue: 0.93).opacity(0.92 * intensity), location: 0),
            .init(color: Color(red: 1.0, green: 0.82, blue: 0.48).opacity(0.88 * intensity), location: 0.70),
            .init(color: Color(red: 1.0, green: 0.58, blue: 0.20).opacity(0.75 * intensity), location: 0.95),
            .init(color: .clear, location: 1),
          ]),
          center: sunCenter,
          startRadius: 0,
          endRadius: sunRadius
        )
      )

      // Occulting lunar disk
      let moonRadius = sunRadius * 0.996
      let moonRect = CGRect(
        x: moonCenter.x - moonRadius, y: moonCenter.y - moonRadius,
        width: moonRadius * 2, height: moonRadius * 2
      )
      let moonPath = Path(ellipseIn: moonRect)
      context.fill(moonPath, with: .color(Color(red: 0.016, green: 0.026, blue: 0.050)))
      context.stroke(
        moonPath,
        with: .color(Color(red: 1.0, green: 0.93, blue: 0.80).opacity((0.16 + totality * 0.42) * intensity)),
        lineWidth: 1.2
      )

      // Diamond-ring glint near second and third contact
      let contactGlow = exp(-pow((totality - 0.79) / 0.13, 2))
      if contactGlow > 0.04 {
        let angle = atan2(sunCenter.y - moonCenter.y, sunCenter.x - moonCenter.x)
        let glintCenter = CGPoint(
          x: sunCenter.x + cos(angle) * sunRadius * 0.98,
          y: sunCenter.y + sin(angle) * sunRadius * 0.98
        )
        let glintRadius = sunRadius * 0.62
        let glintRect = CGRect(
          x: glintCenter.x - glintRadius, y: glintCenter.y - glintRadius,
          width: glintRadius * 2, height: glintRadius * 2
        )
        context.fill(
          Path(ellipseIn: glintRect),
          with: .radialGradient(
            Gradient(stops: [
              .init(color: .white.opacity(0.92 * contactGlow * intensity), location: 0),
              .init(color: aqua.opacity(0.48 * contactGlow * intensity), location: 0.28),
              .init(color: .clear, location: 1),
            ]),
            center: glintCenter,
            startRadius: 0,
            endRadius: glintRadius
          )
        )
      }
    }

    // Soft vignette veil when used behind dense reading text
    if intensity < 0.95 {
      context.fill(
        Path(baseRect),
        with: .color(Color(red: 0.015, green: 0.024, blue: 0.044).opacity(1.0 - intensity))
      )
    }
  }
}

// MARK: - Reusable Apple Liquid Glass Surface & Scroll Tracking

private struct LiquidGlassCardModifier: ViewModifier {
  let cornerRadius: CGFloat
  let hovered: Bool
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    if reduceTransparency {
      content
        .background(Color(red: 0.09, green: 0.12, blue: 0.17), in: shape)
        .overlay {
          shape.strokeBorder(.white.opacity(hovered ? 0.35 : 0.14), lineWidth: 1)
            .allowsHitTesting(false)
        }
    } else {
      content
        .background {
          ZStack {
            shape.fill(.ultraThinMaterial)
            shape.fill(
              LinearGradient(
                colors: [
                  .white.opacity(hovered ? 0.11 : 0.065),
                  .white.opacity(0.018),
                  aqua.opacity(hovered ? 0.07 : 0.025),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
              )
            )
          }
        }
        .clipShape(shape)
        .overlay {
          shape.strokeBorder(
            LinearGradient(
              colors: [
                hovered ? aqua.opacity(0.62) : .white.opacity(0.28),
                .white.opacity(0.08),
                hovered ? amber.opacity(0.32) : .white.opacity(0.12),
              ],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            ),
            lineWidth: hovered ? 1.25 : 1
          )
          .allowsHitTesting(false)
        }
        .shadow(
          color: .black.opacity(hovered ? 0.46 : 0.30),
          radius: hovered ? 24 : 16,
          x: 0,
          y: hovered ? 14 : 8
        )
    }
  }
}

extension View {
  func liquidGlassCard(cornerRadius: CGFloat = 22, hovered: Bool = false) -> some View {
    modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, hovered: hovered))
  }

  @ViewBuilder func trackCosmicScroll(
    progress: Binding<Double>, velocity: Binding<Double>
  ) -> some View {
    if #available(iOS 18, macOS 15, *) {
      self.onScrollGeometryChange(for: CGFloat.self) { geo in
        let scrollable = max(1, geo.contentSize.height - geo.containerSize.height)
        return min(1, max(0, geo.contentOffset.y / scrollable))
      } action: { oldValue, newValue in
        let delta = Double(newValue - oldValue)
        progress.wrappedValue = Double(newValue)
        velocity.wrappedValue = min(1.5, max(-1.5, delta * 28))
      }
    } else {
      self
    }
  }
}
