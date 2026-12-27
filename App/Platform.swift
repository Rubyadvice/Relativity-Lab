import SwiftUI

#if os(macOS)
  import AppKit
#elseif os(iOS)
  import UIKit
#endif

let isTouchPlatform: Bool = {
  #if os(iOS)
    true
  #else
    false
  #endif
}()

func bundledArtwork(_ name: String) -> Image? {
  guard let url = Bundle.main.url(forResource: name, withExtension: "png") else { return nil }
  #if os(macOS)
    guard let bitmap = NSImage(contentsOf: url) else { return nil }
    return Image(nsImage: bitmap)
  #elseif os(iOS)
    guard let bitmap = UIImage(contentsOfFile: url.path) else { return nil }
    return Image(uiImage: bitmap)
  #endif
}

/// Accent for text and thin diagrams on both light and dark reading surfaces.
let labInk: Color = {
  #if os(macOS)
    Color(
      nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
          return NSColor(red: 0.56, green: 0.78, blue: 1.0, alpha: 1)
        }
        return NSColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1)
      })
  #elseif os(iOS)
    Color(
      uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
          return UIColor(red: 0.56, green: 0.78, blue: 1.0, alpha: 1)
        }
        return UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1)
      })
  #endif
}()

let labWarm: Color = {
  #if os(macOS)
    Color(
      nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
          return NSColor(red: 1.0, green: 0.52, blue: 0.52, alpha: 1)
        }
        return NSColor(red: 0.78, green: 0.16, blue: 0.18, alpha: 1)
      })
  #elseif os(iOS)
    Color(
      uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
          return UIColor(red: 1.0, green: 0.52, blue: 0.52, alpha: 1)
        }
        return UIColor(red: 0.78, green: 0.16, blue: 0.18, alpha: 1)
      })
  #endif
}()

let labWindowBackground: Color = {
  #if os(macOS)
    Color(nsColor: .windowBackgroundColor)
  #elseif os(iOS)
    Color(uiColor: .systemBackground)
  #endif
}()

func openExternalURL(_ url: URL) {
  #if os(macOS)
    NSWorkspace.shared.open(url)
  #elseif os(iOS)
    UIApplication.shared.open(url)
  #endif
}

extension View {
  @ViewBuilder func platformExitCommand(perform action: @escaping () -> Void) -> some View {
    #if os(macOS)
      self.onExitCommand(perform: action)
    #else
      self
    #endif
  }

  @ViewBuilder func platformHelp(_ text: String) -> some View {
    #if os(macOS)
      self.help(text)
    #else
      self
    #endif
  }
}

#if os(iOS)
  /// A one-finger drag that begins only along `axis`, so an enclosing scroll view keeps the other
  /// direction. SwiftUI's `DragGesture` takes both and stops the scroll view.
  struct AxisDrag: UIGestureRecognizerRepresentable {
    let axis: Axis
    var isEnabled = true
    let changed: (_ translation: CGPoint, _ velocity: CGPoint) -> Void
    let ended: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
      var axis = Axis.horizontal

      func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
        let velocity = pan.velocity(in: pan.view)
        return axis == .vertical
          ? abs(velocity.y) > abs(velocity.x) * 1.25 : abs(velocity.x) > abs(velocity.y) * 1.25
      }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
      let pan = UIPanGestureRecognizer()
      pan.maximumNumberOfTouches = 1
      pan.delegate = context.coordinator
      context.coordinator.axis = axis
      pan.isEnabled = isEnabled
      return pan
    }

    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
      context.coordinator.axis = axis
      pan.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
      switch pan.state {
      case .began, .changed: changed(pan.translation(in: pan.view), pan.velocity(in: pan.view))
      case .ended, .cancelled, .failed: ended()
      default: break
      }
    }
  }
#endif
