import Observation
import SwiftUI

/// Shortens views along their on-screen motion, as length contraction does.
enum LorentzMotion {
  /// Screen speed, in points per second, that stands in for the speed of light.
  static let light = 2600.0
  /// Keeps moving content recognizable.
  static let shortest = 0.72

  /// The contraction 1/γ. Treating screen speed as momentum per mass (γv) means that no finger
  /// can move fast enough to flatten a view completely.
  static func contraction(_ speed: Double) -> Double {
    max(shortest, 1 / sqrt(1 + pow(speed / light, 2)))
  }
}

/// Scales a view about its center along one direction and shifts it.
private struct LorentzEffect: GeometryEffect {
  var velocity: CGSize
  var offset: CGSize

  var animatableData: AnimatablePair<CGSize.AnimatableData, CGSize.AnimatableData> {
    get { .init(velocity.animatableData, offset.animatableData) }
    set {
      velocity.animatableData = newValue.first
      offset.animatableData = newValue.second
    }
  }

  func effectValue(size: CGSize) -> ProjectionTransform {
    let angle = atan2(velocity.height, velocity.width)
    let factor = LorentzMotion.contraction(hypot(velocity.width, velocity.height))
    return ProjectionTransform(
      CGAffineTransform(
        translationX: size.width / 2 + offset.width, y: size.height / 2 + offset.height
      )
      .rotated(by: angle)
      .scaledBy(x: factor, y: 1)
      .rotated(by: -angle)
      .translatedBy(x: -size.width / 2, y: -size.height / 2))
  }
}

struct LorentzPull: Equatable {
  var offset = CGSize.zero
  var velocity = CGSize.zero
  var isPulled = false
  /// Keeps the view above its neighbors until it has sprung back.
  var isRaised = false
}

private struct LorentzPullModifier: ViewModifier {
  @Binding var pull: LorentzPull
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var settle: Task<Void, Never>?

  func body(content: Content) -> some View {
    let moved = content.modifier(LorentzEffect(velocity: pull.velocity, offset: pull.offset))
      .onDisappear { settle?.cancel() }
    #if os(iOS)
      // Vertical drags belong to scrolling.
      moved.gesture(
        AxisDrag(axis: .horizontal, isEnabled: !reduceMotion) { translation, velocity in
          move(
            by: CGSize(width: translation.x, height: 0),
            velocity: CGSize(width: velocity.x, height: 0))
        } ended: {
          release()
        })
    #else
      moved.simultaneousGesture(
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
          .onChanged { move(by: $0.translation, velocity: $0.velocity) }
          .onEnded { _ in release() },
        including: reduceMotion ? .subviews : .all)
    #endif
  }

  private func move(by translation: CGSize, velocity: CGSize) {
    pull.isPulled = true
    pull.isRaised = true
    withAnimation(.easeOut(duration: 0.1)) {
      pull.offset = CGSize(width: translation.width * 0.35, height: translation.height * 0.35)
      pull.velocity = velocity
    }
    // A finger held still sends no more updates, so return to full length by ourselves.
    settle?.cancel()
    settle = Task {
      try? await Task.sleep(for: .milliseconds(80))
      guard !Task.isCancelled else { return }
      withAnimation(.easeOut(duration: 0.2)) { pull.velocity = .zero }
    }
  }

  private func release() {
    settle?.cancel()
    withAnimation(.spring(response: 0.38, dampingFraction: 0.68)) {
      pull.offset = .zero
      pull.velocity = .zero
    }
    // Let the button's own tap handling finish before it can open again.
    settle = Task {
      try? await Task.sleep(for: .milliseconds(60))
      guard !Task.isCancelled else { return }
      pull.isPulled = false
      try? await Task.sleep(for: .milliseconds(500))
      guard !Task.isCancelled else { return }
      pull.isRaised = false
    }
  }
}

/// Horizontal speed of a paged scroll view, shared without rebuilding its pages.
@MainActor @Observable final class PageMotion {
  fileprivate(set) var speed = 0.0
  /// Off while a page is put in place without visible motion, as when an experiment opens.
  @ObservationIgnored fileprivate var isScrolling = false
  @ObservationIgnored private var last: (position: Double, time: ContinuousClock.Instant)?
  @ObservationIgnored private var settle: Task<Void, Never>?

  fileprivate func moved(to position: Double) {
    guard isScrolling else {
      last = nil
      return
    }
    let now = ContinuousClock.now
    if let last {
      let elapsed = (now - last.time) / .seconds(1)
      if elapsed > 0.004, elapsed < 0.1 {
        // Smooth out uneven frame times.
        speed += 0.4 * (abs(position - last.position) / elapsed - speed)
      } else if elapsed <= 0.004 {
        return
      }
    }
    last = (position, now)
    settle?.cancel()
    settle = Task {
      try? await Task.sleep(for: .milliseconds(70))
      guard !Task.isCancelled else { return }
      last = nil
      withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { speed = 0 }
    }
  }
}

private struct PageContraction: ViewModifier {
  let motion: PageMotion
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content.scaleEffect(x: reduceMotion ? 1 : LorentzMotion.contraction(motion.speed), y: 1)
  }
}

extension View {
  func lorentzPull(_ pull: Binding<LorentzPull>) -> some View {
    modifier(LorentzPullModifier(pull: pull))
  }

  func lorentzContraction(_ motion: PageMotion) -> some View {
    modifier(PageContraction(motion: motion))
  }

  @ViewBuilder func trackPageMotion(_ motion: PageMotion) -> some View {
    if #available(iOS 18, macOS 15, *) {
      onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.x } action: { _, position in
        motion.moved(to: position)
      }
      .onScrollPhaseChange { _, phase in motion.isScrolling = phase != .idle }
    } else {
      self
    }
  }
}
