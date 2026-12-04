import SwiftUI
import WebKit

struct ExplanationReader: NSViewRepresentable {
  func makeNSView(context: Context) -> WKWebView {
    let view = WKWebView()
    if let guide = Bundle.main.url(forResource: "Explanation", withExtension: "html") {
      view.loadFileURL(guide, allowingReadAccessTo: guide)
    }
    return view
  }

  func updateNSView(_ view: WKWebView, context: Context) {}
}
