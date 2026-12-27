import Foundation

/// Relations between inertial observers in flat spacetime. Speeds are fractions of c.
public enum Motion {
  public static func gamma(_ beta: Double) -> Double {
    precondition(abs(beta) < 1, "Relative speed |beta| must be less than 1.")
    return 1 / sqrt(1 - beta * beta)
  }

  /// The additive angle of a boost.
  public static func rapidity(_ beta: Double) -> Double { atanh(beta) }
  public static func speed(rapidity: Double) -> Double { tanh(rapidity) }

  /// Received over emitted frequency for a source moving straight toward the observer.
  /// Use a negative speed for a source moving away.
  public static func doppler(approaching beta: Double) -> Double {
    precondition(abs(beta) < 1, "Relative speed |beta| must be less than 1.")
    return sqrt((1 + beta) / (1 - beta))
  }

  /// Light speed a runner would find by correcting only for slow clocks and short rulers,
  /// while still borrowing the ground's idea of "now".
  public static func chasedLightWithoutSimultaneity(_ beta: Double) -> Double {
    let gap = gamma(beta) * (1 - beta)
    let elapsed = 1 / gamma(beta)
    return gap / elapsed
  }

  /// Light speed the runner measures, from the full Lorentz transformation of the light's path.
  public static func chasedLight(_ beta: Double) -> Double {
    let light = Event(1, 1).boosted(beta)
    return light.x / light.t
  }
}

/// An everyday couch turning in front of a doorway, in metres.
public struct TurningCouch: Sendable, Equatable {
  public static let length = 2.0
  public static let depth = 0.8
  public static let doorway = 1.0
  /// Zero when the couch lies parallel to the wall, π/2 when it points through the doorway.
  public let angle: Double

  public init(angle: Double) { self.angle = min(.pi / 2, max(0, angle)) }

  /// Room the couch takes up across the doorway.
  public var width: Double { Self.length * cos(angle) + Self.depth * sin(angle) }
  public var fits: Bool { width <= Self.doorway }
}

/// A ship crossing a tunnel shorter than itself. Lengths are in units of the ship's rest length,
/// times in the light travel time over that length, and the two centers meet at time zero.
public struct TunnelShip: Sendable, Equatable {
  public static let restLength = 1.0
  public static let tunnelRestLength = 0.8
  /// The slowest speed at which the tunnel observers find the whole ship inside.
  public static let fittingSpeed = 0.6
  public let speed: Double

  public enum Door: CaseIterable, Sendable {
    case entry, exit
    var side: Double { self == .entry ? -1 : 1 }
  }

  public init(speed: Double) { self.speed = min(0.9, max(0, speed)) }

  public func shipLength(shipFrame: Bool) -> Double {
    shipFrame ? Self.restLength : Self.restLength / Motion.gamma(speed)
  }

  public func tunnelLength(shipFrame: Bool) -> Double {
    shipFrame ? Self.tunnelRestLength / Motion.gamma(speed) : Self.tunnelRestLength
  }

  /// Whether the ship is wholly inside when both doors close. All observers agree.
  public var clearsDoors: Bool {
    shipLength(shipFrame: false) <= Self.tunnelRestLength + 1e-12
  }

  public func shipCenter(at time: Double, shipFrame: Bool) -> Double {
    shipFrame ? 0 : speed * time
  }

  public func tunnelCenter(at time: Double, shipFrame: Bool) -> Double {
    shipFrame ? -speed * time : 0
  }

  /// The doors close together according to the tunnel's own clocks.
  public func closing(_ door: Door, shipFrame: Bool) -> Event {
    let event = Event(door.side * Self.tunnelRestLength / 2, 0)
    return shipFrame ? event.boosted(speed) : event
  }

  /// The other observer's "now" cuts the ship's worldtube at a slant. Drawn on paper that cut
  /// is longer than the ship; measured with the spacetime interval it is shorter.
  public var slantedCut: (drawn: Double, measured: Double) {
    let run = Self.restLength
    let rise = speed * run
    return (hypot(run, rise), sqrt(run * run - rise * rise))
  }
}

/// A straight wire that is neutral in the laboratory, with an electron outside it keeping pace
/// with the electrons drifting inside. Charge densities are relative to the wire's positive
/// charge at rest. Forces are relative to the pull of that positive charge alone.
public struct CurrentWire: Sendable, Equatable {
  public let speed: Double
  public init(speed: Double) { self.speed = min(0.8, max(0, speed)) }

  public func positiveDensity(chargeFrame: Bool) -> Double {
    chargeFrame ? Motion.gamma(speed) : 1
  }

  /// Magnitude of the negative charge per length.
  public func negativeDensity(chargeFrame: Bool) -> Double {
    chargeFrame ? 1 / Motion.gamma(speed) : 1
  }

  public func netDensity(chargeFrame: Bool) -> Double {
    positiveDensity(chargeFrame: chargeFrame) - negativeDensity(chargeFrame: chargeFrame)
  }

  public func electricPull(chargeFrame: Bool) -> Double { netDensity(chargeFrame: chargeFrame) }

  /// The outside electron must move to feel a magnetic force.
  public func magneticPull(chargeFrame: Bool) -> Double { chargeFrame ? 0 : speed * speed }

  public func totalPull(chargeFrame: Bool) -> Double {
    electricPull(chargeFrame: chargeFrame) + magneticPull(chargeFrame: chargeFrame)
  }

  /// Distance moved toward the wire, for a light push over the electron's own elapsed time.
  public func approach(properTime: Double, chargeFrame: Bool) -> Double {
    let gamma = Motion.gamma(speed)
    // Sideways inertia grows by γ and lab time runs γ longer than the electron's own time.
    let inertia = chargeFrame ? 1 : gamma
    let elapsed = chargeFrame ? properTime : gamma * properTime
    return totalPull(chargeFrame: chargeFrame) / inertia * elapsed * elapsed / 2
  }
}

/// A lamp that sends equal flashes forward and backward. The lamp's starting mass is 1 and c = 1.
public struct FlashingLamp: Sendable, Equatable {
  /// Total energy of both flashes in the lamp's own frame.
  public let energy: Double
  /// Speed of the lamp past the observer.
  public let speed: Double

  public init(energy: Double, speed: Double) {
    self.energy = min(0.5, max(0, energy))
    self.speed = min(0.8, max(0, speed))
  }

  public var massAfter: Double { 1 - energy }
  public func frequency(forward: Bool) -> Double {
    Motion.doppler(approaching: forward ? speed : -speed)
  }
  /// A flash carries momentum equal to its energy when c = 1.
  public func flashMomentum(forward: Bool) -> Double {
    energy / 2 * frequency(forward: forward)
  }
  public var netFlashMomentum: Double {
    flashMomentum(forward: true) - flashMomentum(forward: false)
  }
  public var momentumBefore: Double { Motion.gamma(speed) * speed }
  public var momentumAfter: Double { massAfter * Motion.gamma(speed) * speed }
}

/// Starlight seen by a traveler. Angles are measured from the direction of travel.
public struct TravelerSky: Sendable, Equatable {
  public let speed: Double
  public init(speed: Double) { self.speed = min(0.95, max(0, speed)) }

  /// Where a star appears, given its direction for someone at rest among the stars.
  public func apparentAngle(_ angle: Double) -> Double {
    let c = cos(angle)
    return acos(min(1, max(-1, (c + speed) / (1 + speed * c))))
  }

  /// Received over emitted frequency for a star in the given rest direction.
  public func shift(_ angle: Double) -> Double {
    Motion.gamma(speed) * (1 + speed * cos(angle))
  }

  /// Share of an evenly spread sky that appears in the forward half.
  public var forwardShare: Double { (1 + speed) / 2 }
}

/// Spreading of a conserved flux through space with a chosen number of dimensions.
public enum FluxSpreading {
  /// Strength relative to its value at unit distance.
  public static func strength(distance: Double, spatialDimensions: Int) -> Double {
    precondition(distance > 0 && spatialDimensions > 0, "Distance and dimensions must be positive.")
    return pow(distance, Double(1 - spatialDimensions))
  }
}
