import AppKit
import SwiftUI

func bundledArtwork(_ name: String) -> Image? {
  guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
    let bitmap = NSImage(contentsOf: url)
  else { return nil }
  return Image(nsImage: bitmap)
}

struct ExperimentHeader: View {
  let title: String
  let subtitle: String
  let fromReader: Bool
  let close: () -> Void
  @FocusState private var closeFocused: Bool

  var body: some View {
    HStack(alignment: .top) {
      VStack(alignment: .leading, spacing: 6) {
        Text(title).font(.system(size: 48, design: .serif))
          .lineLimit(2).minimumScaleFactor(0.72).accessibilityAddTraits(.isHeader)
        Text(subtitle).foregroundStyle(.secondary)
      }
      Spacer(minLength: 12)
      Button(fromReader ? "Back to reading" : "All experiments", action: close)
        .glassNavigationButton()
        .fixedSize(horizontal: true, vertical: false)
        .focusable().focused($closeFocused)
    }
    .onAppear { closeFocused = fromReader }
  }
}

/// Accent for text and thin diagrams on both light and dark reading surfaces.
let labInk = Color(
  nsColor: NSColor(name: nil) { appearance in
    if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
      return NSColor(red: 0.40, green: 0.87, blue: 0.85, alpha: 1)
    }
    return NSColor(red: 0.06, green: 0.36, blue: 0.38, alpha: 1)
  })

extension View {
  @ViewBuilder func glassNavigationButton() -> some View {
    if #available(macOS 26, *) {
      self.buttonStyle(.glass)
    } else {
      self.buttonStyle(.bordered)
    }
  }
}

let labWarm = Color(
  nsColor: NSColor(name: nil) { appearance in
    if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
      return NSColor(red: 1, green: 0.74, blue: 0.42, alpha: 1)
    }
    return NSColor(red: 0.57, green: 0.31, blue: 0.07, alpha: 1)
  })

extension View {
  func experimentShelf() -> some View {
    padding(.horizontal, 22)
      .padding(.vertical, 14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(.ultraThinMaterial)
  }
}

struct ImmersiveBackdrop: View {
  let artwork: Image?

  var body: some View {
    GeometryReader { bounds in
      ZStack {
        Color.black
        artwork?.resizable().scaledToFill()
      }
      .frame(width: bounds.size.width, height: bounds.size.height)
      .clipped()
    }
    .modifier(ArtworkExtension())
    .ignoresSafeArea()
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private struct ArtworkExtension: ViewModifier {
    func body(content: Content) -> some View {
      if #available(macOS 26, *) {
        content.backgroundExtensionEffect()
      } else {
        content
      }
    }
  }
}
