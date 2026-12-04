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
        Text(title).font(.system(size: 48, design: .serif)).accessibilityAddTraits(.isHeader)
        Text(subtitle).foregroundStyle(.secondary)
      }
      Spacer()
      Button(fromReader ? "Back to reading" : "All experiments", action: close)
        .focusable().focused($closeFocused)
    }
    .onAppear { closeFocused = fromReader }
  }
}
