import Foundation

enum Lab: String, CaseIterable, Identifiable {
  case train = "Lightning and the train"
  case cloud = "The falling laboratory"
  case clocks = "Clocks at different heights"
  case orbit = "Mercury’s turning orbit"
  var id: Self { self }
  var icon: String {
    switch self {
    case .train: "tram"
    case .cloud: "circle.grid.3x3"
    case .clocks: "clock"
    case .orbit: "rotate.3d"
    }
  }
  var question: String {
    switch self {
    case .train:
      "Two bolts strike simultaneously on the platform. Which strike happens first in the train frame?"
    case .cloud: "Release a sphere of particles beside a falling observer. Will it keep its shape?"
    case .clocks: "Which supported clock accumulates more time during the same observation?"
    case .orbit:
      "After one radial cycle, does Mercury return to the same direction of closest approach?"
    }
  }
  var choices: [String] {
    switch self {
    case .train: ["Rear first", "Simultaneous", "Front first"]
    case .cloud: ["Stays spherical", "Stretches radially", "Flattens radially"]
    case .clocks: ["Lower clock", "Equal time", "Upper clock"]
    case .orbit: ["Same direction", "Advances", "Retreats"]
    }
  }
  var explanation: String {
    switch self {
    case .train:
      "For a rightward-moving train, the front strike has the earlier train-frame time. Reception is a separate event where a light ray meets the observer."
    case .cloud:
      "All particles fall freely. Neighboring trajectories converge sideways and separate radially. The central accelerometer still reads zero."
    case .clocks:
      "For positive height, the upper clock gains time. Incoming pulses from below are farther apart by the same clock-rate factor."
    case .orbit:
      "The relativistic orbit sweeps slightly more than a full turn between successive closest approaches. The direction of perihelion advances."
    }
  }
  var chapter: String {
    switch self {
    case .train: "Synchronizing distant clocks"
    case .cloud: "Reading curvature in free fall"
    case .clocks: "Measuring time in a gravitational field"
    case .orbit: "From a field equation to an orbit"
    }
  }
  var reading: String {
    switch self {
    case .train:
      "One clock timestamps events beside it. To compare distant events, place clocks along a platform and synchronize them by exchanging light. Assign a reflected flash the midpoint of the departure and return times on the sending clock. Repeat the construction aboard a moving train. Each frame measures the same speed for light, yet its synchronized clocks assign different time differences to the same pair of strikes."
    case .cloud:
      "An accelerometer registers the force per unit mass needed to keep its case alongside a freely suspended proof mass. In free fall both follow the same path and the reading vanishes. Extend the experiment across a cabin and a new measurement becomes possible. Track the separation of neighboring free particles. Toward a spherical mass, initially parallel paths converge sideways, while the nearer of two radially separated particles falls faster."
    case .clocks:
      "Proper time is what an ideal clock accumulates along its own path. In a static spherical exterior, hold two clocks at fixed radii with supports. Compare their elapsed times between the same two Schwarzschild coordinate times. The upper clock accumulates more proper time. Repeating light pulses let either observer measure that rate difference locally once the signal stream arrives."
    case .orbit:
      "Two problems enter a prediction for Mercury. First solve the field equation for the geometry outside an approximately spherical, stationary Sun. The exterior stress-energy vanishes, yet the Schwarzschild geometry has tidal curvature. Then follow a freely falling test mass in that geometry. Angular momentum and energy constrain its path. The relativistic correction shifts the angle of closest approach on each circuit."
    }
  }
  var equation: String {
    switch self {
    case .train:
      "t′ = γ(t − vx/c²),   x′ = γ(x − vt)\nThe two strikes have Δt = 0 on the platform. Substitution gives Δt′ = −γvΔx/c². Along the train observer’s path x = vt, the same transformation gives elapsed proper time Δτ = Δt/γ."
    case .cloud:
      "aᵣ/ξᵣ = 2GM/r³,   a⊥/ξ⊥ = −GM/r³\nFor initial separation ξ and zero relative velocity, ξ(t) ≈ ξ(0) + ½a(0)t². This local expansion holds for a cloud much smaller than r and times short compared with √(r³/GM)."
    case .clocks:
      "dτ = α(r) dt,   α(r) = √(1 − 2GM/rc²)\nStatic clocks share the same coordinate interval dt. Dividing their elapsed proper times gives α(upper)/α(lower). Each emitted pulse travels the same static path, so the receiver measures the inverse ratio for frequency."
    case .orbit:
      "Gμν = (8πG/c⁴)Tμν\nIn the spherical vacuum exterior, solving this equation yields the Schwarzschild metric. Its equatorial timelike geodesics obey y″ = 1 − y + 3ky², where y = p/r, p = h²/(GM), h is specific angular momentum and k = GM/(pc²). Dropping the last term yields a closed Newtonian ellipse."
    }
  }
  var source: String {
    switch self {
    case .train:
      "Relativity, §§8–12 · The Principle of Relativity, On the Electrodynamics of Moving Bodies, §§1–3"
    case .cloud:
      "The Foundation of the General Theory of Relativity, §§2–4, 12–13 · The Meaning of Relativity, third lecture"
    case .clocks:
      "The Foundation of the General Theory of Relativity, §22 · Relativity, Appendix III"
    case .orbit:
      "The Foundation of the General Theory of Relativity, §§14–16, 21–22 · The Meaning of Relativity, fourth lecture"
    }
  }
}
