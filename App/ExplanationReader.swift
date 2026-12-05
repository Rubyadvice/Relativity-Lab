import PDFKit
import RelativityPhysics
import SwiftUI
import WebKit

#if os(macOS)
  private typealias PlatformViewRepresentable = NSViewRepresentable
#elseif os(iOS)
  private typealias PlatformViewRepresentable = UIViewRepresentable
#endif

struct ExplanationReader: View {
  let measurement: Double
  let jump: Int
  let expand: () -> Void
  @State private var showPDF = false

  var body: some View {
    if showPDF {
      if let pdf = Bundle.main.url(forResource: "Explanation", withExtension: "pdf") {
        OfflineExplanation(url: pdf, jump: jump, expand: expand)
          .safeAreaInset(edge: .bottom, spacing: 0) {
            if let caption = explanationMeasurement(measurement) {
              Text(caption).font(.callout)
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(.regularMaterial)
            }
          }
      } else {
        ContentUnavailableView("Explanation unavailable", systemImage: "book.closed")
      }
    } else {
      FormattedExplanation(measurement: measurement, jump: jump, expand: expand) {
        showPDF = true
      }
    }
  }
}

private func explanationMeasurement(_ impact: Double) -> String? {
  guard impact > 0 else { return nil }
  return "Your measurement · " + number(impact, 2) + " R☉ · "
    + number(Field.solarDeflection(impactRadii: impact), 2) + "″"
}

private struct OfflineExplanation: PlatformViewRepresentable {
  let url: URL
  let jump: Int
  let expand: () -> Void

  final class Coordinator: NSObject, PDFViewDelegate {
    var expand: () -> Void
    var handledJump: Int?
    var figureDestination: PDFDestination?

    init(expand: @escaping () -> Void) { self.expand = expand }

    func pdfViewWillClick(onLink sender: PDFView, with url: URL) {
      if url.absoluteString == "relativity:light-bending" { expand() }
    }
  }

  func makeCoordinator() -> Coordinator { Coordinator(expand: expand) }

  #if os(macOS)
    private final class ZoomedPDFView: PDFView {
      static let defaultScale: CGFloat = 1.35
      private var didApplyInitialScale = false

      override func layout() {
        super.layout()
        guard !didApplyInitialScale, bounds.width > 0, document != nil else { return }
        didApplyInitialScale = true
        let fitScale = scaleFactorForSizeToFit
        scaleFactor = fitScale > 0 ? min(Self.defaultScale, fitScale) : Self.defaultScale
      }
    }

    func makeNSView(context: Context) -> PDFView { makePDFView(context: context) }
    func updateNSView(_ view: PDFView, context: Context) { updatePDFView(view, context: context) }
  #elseif os(iOS)
    func makeUIView(context: Context) -> PDFView { makePDFView(context: context) }
    func updateUIView(_ view: PDFView, context: Context) { updatePDFView(view, context: context) }
  #endif

  private func makePDFView(context: Context) -> PDFView {
    #if os(macOS)
      let view: PDFView = ZoomedPDFView()
      view.autoScales = false
    #else
      let view = PDFView()
      view.autoScales = true
    #endif
    view.delegate = context.coordinator
    view.displayMode = .singlePageContinuous
    view.displayDirection = .vertical
    guard let document = PDFDocument(url: url) else { return view }
    view.document = document
    // The first page's last contents link leads to the undergraduate figure.
    context.coordinator.figureDestination = document.page(at: 0)?.annotations
      .compactMap { ($0.action as? PDFActionGoTo)?.destination ?? $0.destination }
      .last
    return view
  }

  private func updatePDFView(_ view: PDFView, context: Context) {
    let coordinator = context.coordinator
    coordinator.expand = expand
    if jump > 0, coordinator.handledJump != jump, let destination = coordinator.figureDestination {
      coordinator.handledJump = jump
      DispatchQueue.main.async { view.go(to: destination) }
    }
  }
}

private struct FormattedExplanation: PlatformViewRepresentable {
  let measurement: Double
  let jump: Int
  let expand: () -> Void

  let unavailable: () -> Void

  final class Coordinator: NSObject, WKNavigationDelegate {
    var parent: FormattedExplanation
    var rendered: Double?
    var handledJump: Int?
    var ready = false
    private var didRetry = false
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
      guard let url = action.request.url else {
        decisionHandler(.cancel)
        return
      }
      if url.absoluteString == "relativity:light-bending" {
        decisionHandler(.cancel)
        parent.expand()
      } else if url.scheme == ExplanationResources.scheme {
        decisionHandler(.allow)
      } else if url.scheme == "http" || url.scheme == "https" {
        decisionHandler(.cancel)
        openExternalURL(url)
      } else {
        decisionHandler(.cancel)
      }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
      showPDF(after: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
      showPDF(after: error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
      if didRetry {
        parent.unavailable()
      } else {
        didRetry = true
        ready = false
        handledJump = nil
        webView.load(URLRequest(url: ExplanationResources.chapterURL))
      }
    }

    private func showPDF(after error: Error) {
      let failure = error as NSError
      if failure.domain == NSURLErrorDomain && failure.code == NSURLErrorCancelled { return }
      parent.unavailable()
    }

    func jumpToFigure(_ view: WKWebView) {
      guard ready, parent.jump > 0, handledJump != parent.jump else { return }
      handledJump = parent.jump
      view.evaluateJavaScript("document.getElementById('solar-deflection-figure')?.scrollIntoView()")
    }
    func updateCaption(_ view: WKWebView) {
      guard ready else { return }
      let b = parent.measurement
      guard rendered != b else { return }
      rendered = b
      let caption = explanationMeasurement(b) ?? ""
      view.callAsyncJavaScript(
        "document.querySelectorAll('.ray-measurement').forEach(e => e.textContent = caption)",
        arguments: ["caption": caption], in: nil, in: .page, completionHandler: nil)
    }
  }
  func makeCoordinator() -> Coordinator { Coordinator(self) }

  #if os(macOS)
    func makeNSView(context: Context) -> WKWebView { makeWebView(context: context) }
    func updateNSView(_ view: WKWebView, context: Context) { updateWebView(view, context: context) }
  #elseif os(iOS)
    func makeUIView(context: Context) -> WKWebView { makeWebView(context: context) }
    func updateUIView(_ view: WKWebView, context: Context) { updateWebView(view, context: context) }
  #endif

  private func makeWebView(context: Context) -> WKWebView {
    let configuration = WKWebViewConfiguration()
    configuration.setURLSchemeHandler(ExplanationResources(), forURLScheme: ExplanationResources.scheme)
    let view = WKWebView(frame: .zero, configuration: configuration)
    view.navigationDelegate = context.coordinator
    view.load(URLRequest(url: ExplanationResources.chapterURL))
    return view
  }

  private func updateWebView(_ view: WKWebView, context: Context) {
    context.coordinator.parent = self
    context.coordinator.updateCaption(view)
    context.coordinator.jumpToFigure(view)
  }
}

// Serve the bundled chapter and its illustration directly to WebKit with explicit content types.
// A stable document URL also lets the contents links navigate by fragment.
private final class ExplanationResources: NSObject, WKURLSchemeHandler {
  static let scheme = "relativity-reader"
  static let chapterURL = URL(string: "\(scheme)://chapter/Explanation.html")!

  func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
    guard let url = task.request.url, url.host == "chapter" else {
      task.didFailWithError(URLError(.resourceUnavailable))
      return
    }

    let resource: String
    let fileExtension: String
    let mimeType: String
    switch url.path {
    case "/Explanation.html":
      (resource, fileExtension, mimeType) = ("Explanation", "html", "text/html")
    case "/Eclipse.png":
      (resource, fileExtension, mimeType) = ("Eclipse", "png", "image/png")
    default:
      task.didFailWithError(URLError(.resourceUnavailable))
      return
    }

    guard let file = Bundle.main.url(forResource: resource, withExtension: fileExtension),
      let data = try? Data(contentsOf: file)
    else {
      task.didFailWithError(URLError(.fileDoesNotExist))
      return
    }

    task.didReceive(URLResponse(
      url: url, mimeType: mimeType, expectedContentLength: data.count,
      textEncodingName: fileExtension == "html" ? "utf-8" : nil))
    task.didReceive(data)
    task.didFinish()
  }

  func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
