import Foundation

public struct Event: Sendable, Equatable {
  // Light-years and years, with c = 1.
  public let x: Double, t: Double
  public init(_ x: Double, _ t: Double) {
    self.x = x
    self.t = t
  }
  public func boosted(_ beta: Double) -> Event {
    precondition(abs(beta) < 1, "Relative speed |beta| must be less than 1.")
    let gamma = 1 / sqrt(1 - beta * beta)
    return Event(gamma * (x - beta * t), gamma * (t - beta * x))
  }
}

public enum Field {
  /// GM_sun / c² in metres.
  public static let solarGravitationalRadius = 1476.625
  /// Nominal solar radius in metres.
  public static let solarRadius = 695_700_000.0
  public static let earthGM = 3.986004418e14
  public static let c = 299792458.0

  public static func solarDeflection(impactRadii: Double) -> Double {
    precondition(impactRadii > 0, "Impact parameter must be positive.")
    return 4 * solarGravitationalRadius / (solarRadius * impactRadii) * 180 / .pi * 3600
  }
  public static func tide(radius: Double) -> Double {
    precondition(radius > 0, "Radius must be positive.")
    return earthGM / pow(radius, 3)
  }
  // Initially comoving particles, leading short-time term in the local falling frame.
  public static func cloud(radius: Double, seconds: Double) -> (radial: Double, transverse: Double)
  {
    let q = tide(radius: radius) * seconds * seconds
    return (1 + q, 1 - q / 2)
  }
  public static func lapse(_ r: Double, gm: Double) -> Double {
    let factor = 1 - 2 * gm / (c * c * r)
    precondition(r > 0 && factor > 0, "Radius must lie outside the Schwarzschild radius.")
    return sqrt(factor)
  }
  // Outer/inner clock rate minus one. Rationalized to retain Earth-scale precision.
  public static func excess(inner: Double, height: Double, gm: Double) -> Double {
    let outer = inner + height
    let a = lapse(inner, gm: gm)
    let b = lapse(outer, gm: gm)
    return (2 * gm / (c * c)) * (height / outer) / inner / (a * (a + b))
  }
}

public struct OrbitPoint: Sendable, Equatable {
  public let angle: Double, radius: Double
}
public struct Orbit: Sendable, Equatable {
  public let points: [OrbitPoint], periapses: [Double]
  public static let mercurySemiMajorAxis = 57.90905e9
  public static let mercuryEccentricity = 0.20563
  public static let mercury =
    Field.solarGravitationalRadius
    / (mercurySemiMajorAxis * (1 - pow(mercuryEccentricity, 2)))
  // y = p/r, p = h²/GM, k = GM/(p c²). Primes denote azimuth derivatives.
  public init(
    k: Double, eccentricity e: Double = mercuryEccentricity, steps: Int = 1600, turns: Int = 9
  ) {
    precondition(steps > 0 && turns > 0, "Orbit integration requires positive steps and turns.")
    let h = 2 * Double.pi / Double(steps)
    var y = 1 + e
    var v = 0.0
    var samples = [OrbitPoint(angle: 0, radius: 1 / y)]
    var maxima = [0.0]
    func acceleration(_ u: Double) -> Double { 1 - u + 3 * k * u * u }
    for i in 1...(steps * turns) {
      let a = acceleration(y)
      let v2 = v + h * a / 2
      let b = acceleration(y + h * v / 2)
      let v3 = v + h * b / 2
      let c = acceleration(y + h * v2 / 2)
      let v4 = v + h * c
      let d = acceleration(y + h * v3)
      let previous = v
      y += h * (v + 2 * v2 + 2 * v3 + v4) / 6
      v += h * (a + 2 * b + 2 * c + d) / 6
      let angle = Double(i) * h
      if previous > 0 && v <= 0 { maxima.append(angle - h * v / (v - previous)) }
      samples.append(OrbitPoint(angle: angle, radius: 1 / y))
    }
    points = samples
    periapses = maxima
  }
  public var advance: Double {
    (periapses.last ?? 0) / Double(max(1, periapses.count - 1)) - 2 * .pi
  }
}

/// Einstein's train experiment, with light-years and years as units (c = 1).
/// Both strikes occur at platform time zero, one light-year on either side of the passenger.
public struct TrainLightning: Sendable, Equatable {
  public let speed: Double

  public enum Bolt: CaseIterable, Sendable {
    case rear, front

    public var direction: Double { self == .rear ? 1 : -1 }
  }

  public init(speed: Double) { self.speed = min(0.8, max(0, speed)) }

  public func passenger(at platformTime: Double, trainFrame: Bool) -> Event {
    frame(Event(speed * platformTime, platformTime), trainFrame: trainFrame)
  }

  public func strike(_ bolt: Bolt, trainFrame: Bool) -> Event {
    frame(Event(-bolt.direction, 0), trainFrame: trainFrame)
  }

  public func reception(_ bolt: Bolt, trainFrame: Bool) -> Event {
    passenger(at: 1 / (1 - bolt.direction * speed), trainFrame: trainFrame)
  }

  public func station(_ bolt: Bolt, at frameTime: Double, trainFrame: Bool) -> Double {
    let start = strike(bolt, trainFrame: trainFrame)
    return start.x - (trainFrame ? speed : 0) * (frameTime - start.t)
  }

  public func lightPosition(_ bolt: Bolt, at frameTime: Double, trainFrame: Bool) -> Double? {
    let start = strike(bolt, trainFrame: trainFrame)
    let end = reception(bolt, trainFrame: trainFrame)
    guard frameTime >= start.t, frameTime <= end.t else { return nil }
    return start.x + bolt.direction * (frameTime - start.t)
  }

  public func strikeDifference(trainFrame: Bool) -> Double {
    strike(.front, trainFrame: trainFrame).t - strike(.rear, trainFrame: trainFrame).t
  }

  private func frame(_ event: Event, trainFrame: Bool) -> Event {
    trainFrame ? event.boosted(speed) : event
  }
}

/// Three beads released together at a radius of 7,000 km from Earth's center.
/// The central bead sets the origin of the tidal measurement.
public struct FallingCabin: Sendable, Equatable {
  public static let radius = 7_000_000.0
  public static let exampleTime = 40.0
  public let freeFall: Bool

  public init(freeFall: Bool) { self.freeFall = freeFall }

  public var duration: Double { freeFall ? 45 : 0.36 }
  public var accelerometer: Double { freeFall ? 0 : Field.earthGM / pow(Self.radius, 2) }

  public struct Sample: Sendable, Equatable {
    public let radial: Double
    public let transverse: Double
    public let commonDrop: Double
  }

  public func sample(at time: Double) -> Sample {
    let seconds = min(duration, max(0, time))
    if freeFall {
      let shape = Field.cloud(radius: Self.radius, seconds: seconds)
      return Sample(radial: shape.radial, transverse: shape.transverse, commonDrop: 0)
    }
    return Sample(radial: 1, transverse: 1, commonDrop: accelerometer * seconds * seconds / 2)
  }
}

/// Supported clocks in a static spherical exterior, using Schwarzschild areal radii.
public struct GravitationalClocks: Sendable, Equatable {
  public enum Body: String, CaseIterable, Sendable {
    case earth, compactStar

    public var baseRadius: Double { self == .earth ? 6_371_000 : 15_000 }
    public var gm: Double { self == .earth ? Field.earthGM : 1.858e20 }
  }

  public let body: Body
  public let height: Double
  public init(body: Body, height: Double) {
    self.body = body
    self.height = max(0, height)
  }

  /// Upper clock rate divided by lower clock rate, minus one.
  public var upperRateExcess: Double {
    Field.excess(inner: body.baseRadius, height: height, gm: body.gm)
  }

  public func upperGain(lowerSeconds: Double) -> Double { upperRateExcess * lowerSeconds }

  /// Fractional change from the emitted frequency, retaining precision near Earth.
  public func receivedFrequencyShift(fromUpper: Bool) -> Double {
    let excess = upperRateExcess
    return fromUpper ? excess : -excess / (1 + excess)
  }

  /// Receiver interval minus sender interval, for pulses emitted once per local second.
  public func receivedIntervalChange(fromUpper: Bool) -> Double {
    let excess = upperRateExcess
    return fromUpper ? -excess / (1 + excess) : excess
  }
}

public enum OrbitPreset: String, CaseIterable, Sendable {
  case mercury
  case compact

  public static let reference = Orbit(k: 0)
  private static let solarOrbit = Orbit(k: Orbit.mercury)
  private static let compactOrbit = Orbit(k: 0.018, turns: 12)

  public var orbit: Orbit { self == .mercury ? Self.solarOrbit : Self.compactOrbit }

  public func displayedAdvance(_ radians: Double) -> Double {
    let degrees = radians * 180 / .pi
    return self == .mercury ? degrees * 3600 * 36525 / 87.969 : degrees
  }
}

extension Orbit {
  /// Interpolate azimuth between successive closest approaches.
  public func angle(atCycle cycle: Double) -> Double {
    let last = periapses.count - 1
    guard last >= 1 else { return 0 }
    let position = min(Double(last), max(0, cycle))
    let index = min(last - 1, Int(position))
    let fraction = position - Double(index)
    return periapses[index] + fraction * (periapses[index + 1] - periapses[index])
  }

  public func radius(atAngle angle: Double) -> Double {
    let last = points.count - 1
    guard last >= 1 else { return points[0].radius }
    let position = min(Double(last), max(0, angle / points[1].angle))
    let index = min(last - 1, Int(position))
    return points[index].radius
      + (position - Double(index)) * (points[index + 1].radius - points[index].radius)
  }

  /// Closest-approach direction relative to the first one, with whole revolutions removed.
  public func accumulatedAdvance(after cycles: Int) -> Double {
    let completed = max(0, min(cycles, periapses.count - 1))
    return periapses[completed] - Double(completed) * 2 * .pi
  }
}
