import RelativityPhysics
import SwiftUI

/// Experiments about motion alone, before gravity enters.
enum MotionLab: String, CaseIterable, Identifiable {
  case doorway = "The couch and the doorway"
  case wire = "The wire and the charge"
  case lamp = "The lamp that loses mass"
  case sky = "The sky at high speed"

  var id: Self { self }

  var icon: String {
    switch self {
    case .doorway: "sofa"
    case .wire: "bolt"
    case .lamp: "lightbulb"
    case .sky: "sparkles"
    }
  }

  var takeaway: String {
    switch self {
    case .doorway: "Length depends on your angle through spacetime"
    case .wire: "Magnetism is electricity seen in motion"
    case .lamp: "Give off light and you weigh less"
    case .sky: "Go fast enough and the stars gather ahead of you"
    }
  }

  /// Names of the picture and diagram in the display selector.
  var displayNames: (scene: String, diagram: String) {
    switch self {
    case .doorway: ("Scene", "Geometry")
    case .wire: ("Scene", "Charge count")
    case .lamp: ("Scene", "Momentum")
    case .sky: ("Window", "Sky map")
    }
  }
}

struct ImmersiveMotion: View {
  let lab: MotionLab
  let display: ExperimentDisplay
  let close: () -> Void

  var body: some View {
    switch lab {
    case .doorway: ImmersiveDoorway(spacetime: display, close: close)
    case .wire: ImmersiveWire(density: display, close: close)
    case .lamp: ImmersiveLamp(momentum: display, close: close)
    case .sky: ImmersiveSky(map: display, close: close)
    }
  }
}
