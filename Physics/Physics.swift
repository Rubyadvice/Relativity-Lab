import Foundation

public struct Event {
  // Light-years and years, with c = 1.
  public let x: Double, t: Double
  public init(_ x: Double, _ t: Double) {
    self.x = x
    self.t = t
  }
  public func boosted(_ beta: Double) -> Event {
    let gamma = 1 / sqrt(1 - beta * beta)
    return Event(gamma * (x - beta * t), gamma * (t - beta * x))
  }
}

public enum Field {
  public static let earthGM = 3.986004418e14
  public static let c = 299792458.0
  public static func tide(radius: Double) -> Double { earthGM / pow(radius, 3) }
  // Initially comoving particles, leading short-time term in the local falling frame.
  public static func cloud(radius: Double, seconds: Double) -> (radial: Double, transverse: Double)
  {
    let q = tide(radius: radius) * seconds * seconds
    return (1 + q, 1 - q / 2)
  }
  public static func lapse(_ r: Double, gm: Double) -> Double { sqrt(1 - 2 * gm / (c * c * r)) }
  // Outer/inner clock rate minus one. Rationalized to retain Earth-scale precision.
  public static func excess(inner: Double, height: Double, gm: Double) -> Double {
    let outer = inner + height
    let a = lapse(inner, gm: gm)
    let b = lapse(outer, gm: gm)
    return (2 * gm / (c * c)) * (height / outer) / inner / (a * (a + b))
  }
}

public struct OrbitPoint {
  public let angle: Double, radius: Double
}
public struct Orbit {
  public let points: [OrbitPoint], periapses: [Double]
  public static let mercury = 1476.625 / (57.90905e9 * (1 - pow(0.20563, 2)))
  // y = p/r, p = h²/GM, k = GM/(p c²). Primes denote azimuth derivatives.
  public init(k: Double, eccentricity e: Double = 0.20563, steps: Int = 1600, turns: Int = 9) {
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
