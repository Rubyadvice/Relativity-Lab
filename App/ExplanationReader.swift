import RelativityPhysics
import SwiftUI
import WebKit

struct ExplanationReader: NSViewRepresentable {
  let measurement: Double
  let jump: Int
  let expand: () -> Void

  final class Coordinator: NSObject, WKNavigationDelegate {
    var parent: ExplanationReader
    var rendered: Double?
    var handledJump: Int?
    var ready = false
    init(_ parent: ExplanationReader) { self.parent = parent }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
      ready = true
      rendered = nil
      updateCaption(webView)
      jumpToFigure(webView)
    }
    func webView(
      _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
      decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
      if action.request.url?.absoluteString == "relativity:light-bending" {
        decisionHandler(.cancel)
        parent.expand()
      } else {
        decisionHandler(.allow)
      }
    }
    func jumpToFigure(_ view: WKWebView) {
      guard ready, parent.jump > 0, handledJump != parent.jump else { return }
      handledJump = parent.jump
      view.evaluateJavaScript("document.getElementById('solar-deflection-figure').scrollIntoView()")
    }
    func updateCaption(_ view: WKWebView) {
      let b = parent.measurement
      guard rendered != b else { return }
      rendered = b
      let caption =
        b > 0
        ? "Your measurement · " + number(b, 2) + " R☉ · "
          + number(Field.solarDeflection(impactRadii: b), 2) + "″" : ""
      view.callAsyncJavaScript(
        "document.querySelectorAll('.ray-measurement').forEach(e => e.textContent = caption)",
        arguments: ["caption": caption], in: nil, in: .page, completionHandler: nil)
    }
  }
  func makeCoordinator() -> Coordinator { Coordinator(self) }
  func makeNSView(context: Context) -> WKWebView {
    let view = WKWebView()
    view.navigationDelegate = context.coordinator
    if let guide = Bundle.main.url(forResource: "Explanation", withExtension: "html") {
      view.loadFileURL(guide, allowingReadAccessTo: guide.deletingLastPathComponent())
    }
    return view
  }
  func updateNSView(_ view: WKWebView, context: Context) {
    context.coordinator.parent = self
    context.coordinator.updateCaption(view)
    context.coordinator.jumpToFigure(view)
  }
}
