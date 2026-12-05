import RelativityPhysics
import SwiftUI
import WebKit

struct ExplanationReader: View {
  let measurement: Double
  let jump: Int
  let expand: () -> Void
  @State private var showSource = false

  var body: some View {
    if showSource {
      ScrollView {
        Text(Self.source ?? "The Explanation chapter could not be loaded.")
          .textSelection(.enabled)
          .frame(maxWidth: 760, alignment: .leading)
          .padding(28)
          .frame(maxWidth: .infinity)
      }
    } else {
      FormattedExplanation(measurement: measurement, jump: jump, expand: expand) {
        showSource = true
      }
    }
  }

  private static let source = Bundle.main.url(forResource: "Explanation", withExtension: "md")
    .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
}

private struct FormattedExplanation: NSViewRepresentable {
  let measurement: Double
  let jump: Int
  let expand: () -> Void

  let unavailable: () -> Void

  private static let chapter: String? = {
    guard let guide = Bundle.main.url(forResource: "Explanation", withExtension: "html"),
      let html = try? String(contentsOf: guide, encoding: .utf8)
    else { return nil }

    // Give WebKit a self-contained document, including the figure artwork.
    guard let eclipse = Bundle.main.url(forResource: "Eclipse", withExtension: "png"),
      let image = try? Data(contentsOf: eclipse)
    else { return html }
    return html.replacingOccurrences(
      of: "src=\"Eclipse.png\"",
      with: "src=\"data:image/png;base64," + image.base64EncodedString() + "\"")
  }()

  final class Coordinator: NSObject, WKNavigationDelegate {
    var parent: FormattedExplanation
    var rendered: Double?
    var handledJump: Int?
    var ready = false
    init(_ parent: FormattedExplanation) { self.parent = parent }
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
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
      showSource(after: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
      showSource(after: error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
      parent.unavailable()
    }

    private func showSource(after error: Error) {
      let failure = error as NSError
      if failure.domain == NSURLErrorDomain && failure.code == NSURLErrorCancelled { return }
      parent.unavailable()
    }

    func jumpToFigure(_ view: WKWebView) {
      guard ready, parent.jump > 0, handledJump != parent.jump else { return }
      handledJump = parent.jump
      view.evaluateJavaScript("document.getElementById('solar-deflection-figure').scrollIntoView()")
    }
    func updateCaption(_ view: WKWebView) {
      guard ready else { return }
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
    if let chapter = Self.chapter {
      view.loadHTMLString(chapter, baseURL: nil)
    } else {
      DispatchQueue.main.async { context.coordinator.parent.unavailable() }
    }
    return view
  }
  func updateNSView(_ view: WKWebView, context: Context) {
    context.coordinator.parent = self
    context.coordinator.updateCaption(view)
    context.coordinator.jumpToFigure(view)
  }
}
