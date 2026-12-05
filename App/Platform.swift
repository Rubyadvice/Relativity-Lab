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
          return NSColor(red: 0.40, green: 0.87, blue: 0.85, alpha: 1)
        }
        return NSColor(red: 0.06, green: 0.36, blue: 0.38, alpha: 1)
      })
  #elseif os(iOS)
    Color(
      uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
          return UIColor(red: 0.40, green: 0.87, blue: 0.85, alpha: 1)
        }
        return UIColor(red: 0.06, green: 0.36, blue: 0.38, alpha: 1)
      })
  #endif
}()

let labWarm: Color = {
  #if os(macOS)
    Color(
      nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
          return NSColor(red: 1, green: 0.74, blue: 0.42, alpha: 1)
        }
        return NSColor(red: 0.57, green: 0.31, blue: 0.07, alpha: 1)
      })
  #elseif os(iOS)
    Color(
      uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
          return UIColor(red: 1, green: 0.74, blue: 0.42, alpha: 1)
        }
        return UIColor(red: 0.57, green: 0.31, blue: 0.07, alpha: 1)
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
