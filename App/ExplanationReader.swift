import PDFKit
import RelativityPhysics
import SwiftUI
import WebKit

#if os(macOS)
  private typealias PlatformViewRepresentable = NSViewRepresentable
#elseif os(iOS)
  private typealias PlatformViewRepresentable = UIViewRepresentable
#endif

enum ExplanationLevel: String, CaseIterable {
  case overview = "Overview"
  case highSchool = "Undergrad First Semester"
  case undergrad = "Undergrad Second Semester"
  case phd = "PhD"

  var sectionKey: String {
    switch self {
    case .overview: "overview"
    case .highSchool: "highSchool"
    case .undergrad: "undergrad"
    case .phd: "phd"
    }
  }
}

struct ExplanationReader: View {
  let measurement: Double
  let jump: Int
  @Binding var level: ExplanationLevel
  @Binding var levelTick: Int
  let darkMode: Bool
  let expand: () -> Void
  @State private var showPDF = false
  @State private var targetAnchor: String?
  @State private var anchorLevel: ExplanationLevel?
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  private var isCompact: Bool { horizontalSizeClass == .compact }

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
      ZStack {
        FormattedExplanation(
          measurement: measurement, jump: jump, level: level, levelTick: levelTick,
          targetAnchor: anchorLevel == level ? targetAnchor : nil,
          darkMode: darkMode, expand: expand
        ) {
          showPDF = true
        }
        .opacity(level == .overview ? 0 : 1)
        .allowsHitTesting(level != .overview)

        if level == .overview {
          ExplanationOverviewGrid(
            isCompact: isCompact,
            darkMode: darkMode,
            openChapter: { chosenLevel, anchor in
              targetAnchor = anchor
              anchorLevel = chosenLevel
              level = chosenLevel
              levelTick += 1
            }
          )
          .transition(.opacity)
        }
      }
      .onChange(of: jump) { _, newValue in
        if newValue > 0 {
          targetAnchor = "solar-deflection-figure"
          anchorLevel = .undergrad
          level = .undergrad
          levelTick += 1
        }
      }
    }
  }
}

private struct ExplanationOverviewGrid: View {
  let isCompact: Bool
  let darkMode: Bool
  let openChapter: (ExplanationLevel, String?) -> Void

  private struct ChapterItem: Identifiable {
    let number: Int
    let title: String
    let anchor: String
    var id: String { anchor }
  }

  private struct LevelRow: Identifiable {
    let tier: Int
    let level: ExplanationLevel
    let heading: String
    let chapters: [ChapterItem]
    var id: ExplanationLevel { level }
  }

  private let rows: [LevelRow] = [
    LevelRow(
      tier: 1,
      level: .highSchool,
      heading: "Undergrad First Semester",
      chapters: [
        .init(number: 1, title: "Why We Needed a Bigger Theory of Relativity", anchor: "why-we-needed-a-bigger-theory-of-relativity-and-general-covariance"),
        .init(number: 2, title: "A Friendly Guide to Tensor Calculus", anchor: "a-friendly-guide-to-tensor-calculus"),
        .init(number: 3, title: "Building Einstein’s Field Equations", anchor: "building-einsteins-gravitational-field-equations"),
        .init(number: 4, title: "How Gravity Connects to Matter & Light", anchor: "how-gravity-connects-to-matter-and-electromagnetism"),
        .init(number: 5, title: "Matching Newton—and Beating Him", anchor: "matching-newtonand-beating-him-in-three-classic-tests"),
      ]
    ),
    LevelRow(
      tier: 2,
      level: .undergrad,
      heading: "Undergrad Second Semester",
      chapters: [
        .init(number: 1, title: "Physical Motivation & General Covariance", anchor: "physical-motivation-for-extending-relativity-and-general-covariance"),
        .init(number: 2, title: "A Self-Contained Primer on Tensor Calculus", anchor: "a-self-contained-primer-on-tensor-calculus"),
        .init(number: 3, title: "Derivation of the Gravitational Field Equations", anchor: "derivation-of-the-gravitational-field-equations-1"),
        .init(number: 4, title: "Coupling Gravity to Matter & Electromagnetism", anchor: "coupling-gravity-to-matter-and-electromagnetism"),
        .init(number: 5, title: "Newton’s Theory & the Three Classic Tests", anchor: "newtons-theory-as-a-first-approximation-and-the-three-classic-tests"),
      ]
    ),
    LevelRow(
      tier: 3,
      level: .phd,
      heading: "PhD",
      chapters: [
        .init(number: 1, title: "Physical Motivation & General Covariance", anchor: "physical-motivation-for-extending-relativity-and-the-requirement-of-general-covariance"),
        .init(number: 2, title: "Tensor Calculus on Lorentzian Manifolds", anchor: "tensor-calculus-on-lorentzian-manifolds-metric-geodesics-and-curvature"),
        .init(number: 3, title: "Derivation of the Gravitational Field Equations", anchor: "derivation-of-the-gravitational-field-equations"),
        .init(number: 4, title: "Coupling Gravity to Matter & Electromagnetism", anchor: "coupling-gravity-to-matter-and-electromagnetism-maxwells-equations"),
        .init(number: 5, title: "Newtonian Limit & the Three Classic Tests", anchor: "the-newtonian-limit-and-the-three-classic-tests-of-general-relativity"),
      ]
    ),
  ]

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: isCompact ? 20 : 28) {
        // Grouped foundational & core tracks (01 High School + 02 Undergraduate)
        VStack(alignment: .leading, spacing: isCompact ? 20 : 26) {
          ForEach(Array(rows.prefix(2).enumerated()), id: \.element.id) { index, row in
            if index > 0 {
              Divider()
                .overlay(darkMode ? Color.white.opacity(0.10) : Color.black.opacity(0.08))
            }
            trackRow(row, accent: labInk)
          }
        }
        .padding(isCompact ? 16 : 24)
        .background(
          darkMode ? Color.white.opacity(0.03) : Color.black.opacity(0.025),
          in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
          RoundedRectangle(cornerRadius: 24, style: .continuous)
            .strokeBorder(
              darkMode ? Color.white.opacity(0.09) : Color.black.opacity(0.07),
              lineWidth: 1
            )
            .allowsHitTesting(false)
        }

        // Separate advanced track (03 PhD)
        if let phdRow = rows.last {
          trackRow(phdRow, accent: labWarm)
            .padding(isCompact ? 16 : 24)
            .background(
              darkMode ? labWarm.opacity(0.045) : labWarm.opacity(0.035),
              in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay {
              RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(labWarm.opacity(darkMode ? 0.24 : 0.20), lineWidth: 1)
                .allowsHitTesting(false)
            }
        }
      }
      .padding(isCompact ? 16 : 28)
      .frame(maxWidth: 1200, alignment: .leading)
      .frame(maxWidth: .infinity)
    }
    .background(labWindowBackground)
  }

  @ViewBuilder private func trackRow(_ row: LevelRow, accent: Color) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      Button {
        openChapter(row.level, nil)
      } label: {
        HStack(spacing: 12) {
          Text("0\(row.tier)")
            .font(.caption.monospacedDigit().weight(.bold))
            .foregroundStyle(accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(accent.opacity(0.14), in: Capsule())

          Text(row.heading)
            .font(.system(size: isCompact ? 20 : 24, weight: .semibold, design: .default))
            .tracking(-0.3)
            .foregroundStyle(.primary)

          HStack(spacing: 5) {
            ForEach(1...3, id: \.self) { dot in
              Circle()
                .fill(dot <= row.tier ? accent : Color.primary.opacity(0.16))
                .frame(width: 6, height: 6)
            }
          }
          .padding(.leading, 4)

          Spacer()
        }
      }
      .buttonStyle(.plain)

      if isCompact {
        ScrollView(.horizontal) {
          HStack(alignment: .top, spacing: 12) {
            ForEach(row.chapters) { chapter in
              ExplanationChapterTile(chapter: chapter, accent: accent, darkMode: darkMode) {
                openChapter(row.level, chapter.anchor)
              }
              .frame(width: 215)
            }
          }
          .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
      } else {
        HStack(alignment: .top, spacing: 14) {
          ForEach(row.chapters) { chapter in
            ExplanationChapterTile(chapter: chapter, accent: accent, darkMode: darkMode) {
              openChapter(row.level, chapter.anchor)
            }
          }
        }
        .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private struct ExplanationChapterTile: View {
    let chapter: ChapterItem
    let accent: Color
    let darkMode: Bool
    let action: () -> Void
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
      Button(action: action) {
        VStack(alignment: .leading, spacing: 12) {
          Text("Chapter \(chapter.number)")
            .font(.caption.weight(.semibold))
            .foregroundStyle(accent)
          Text(chapter.title)
            .font(.system(size: 16, weight: .semibold, design: .default))
            .tracking(-0.2)
            .foregroundStyle(.primary)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
          Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 138, maxHeight: .infinity, alignment: .topLeading)
        .background(
          darkMode
            ? Color.white.opacity(hovered ? 0.10 : 0.055)
            : Color(red: 0.957, green: 0.969, blue: 0.984).opacity(hovered ? 1.0 : 0.9),
          in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay {
          RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(
              hovered
                ? accent.opacity(0.65)
                : (darkMode ? Color.white.opacity(0.11) : Color.black.opacity(0.08)),
              lineWidth: hovered ? 1.2 : 1
            )
            .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
      }
      .buttonStyle(.plain)
      .scaleEffect(hovered && !reduceMotion ? 1.018 : 1.0)
      .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82), value: hovered)
      .onHover { hovered = $0 }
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
  let level: ExplanationLevel
  let levelTick: Int
  let targetAnchor: String?
  let darkMode: Bool
  let expand: () -> Void

  let unavailable: () -> Void

  final class Coordinator: NSObject, WKNavigationDelegate {
    var parent: FormattedExplanation
    var rendered: Double?
    var handledJump: Int?
    var handledLevelTick: Int?
    var renderedDarkMode: Bool?
    var ready = false
    private var didRetry = false
    init(_ parent: FormattedExplanation) { self.parent = parent }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
      ready = true
      rendered = nil
      renderedDarkMode = nil
      handledLevelTick = nil
      installSectioning(webView)
      updateTheme(webView)
      updateCaption(webView)
      applyLevel(webView)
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

    private func installSectioning(_ view: WKWebView) {
      let script = """
        (() => {
          if (window.__rlSectioned) return;
          window.__rlSectioned = true;
          const body = document.body;
          const main = body.querySelector('main') || body;
          const buckets = { overview: [], phd: [], undergrad: [], highSchool: [] };
          for (const el of Array.from(body.children)) {
            if (el !== main) buckets.overview.push(el);
          }
          let current = 'overview';
          for (const el of Array.from(main.children)) {
            if (el.id === 'part-i-phd-post-graduate-level') current = 'phd';
            else if (el.id === 'part-ii-undergraduate-level') current = 'undergrad';
            else if (el.id === 'part-iii-high-school-level') current = 'highSchool';
            else if (el.tagName === 'HR' && current === 'overview') continue;
            buckets[current].push(el);
          }
          if (main !== body) main.remove();
          window.__rlSections = {};
          for (const [key, nodes] of Object.entries(buckets)) {
            const wrapper = document.createElement('section');
            wrapper.dataset.rlSection = key;
            nodes.forEach(n => wrapper.appendChild(n));
            body.appendChild(wrapper);
            window.__rlSections[key] = wrapper;
          }
          window.__rlShowSection = (key, targetId) => {
            for (const [k, el] of Object.entries(window.__rlSections)) {
              el.style.display = (k === key) ? '' : 'none';
            }
            if (targetId) {
              document.getElementById(targetId)?.scrollIntoView({ behavior: 'smooth', block: 'start' });
            } else {
              window.scrollTo({ top: 0, behavior: 'instant' });
            }
          };
          document.addEventListener('click', (e) => {
            const a = e.target.closest('a[href^="#"]');
            if (!a) return;
            const id = a.getAttribute('href').slice(1);
            const target = document.getElementById(id);
            if (!target) return;
            const sec = target.closest('section[data-rl-section]');
            if (sec) {
              e.preventDefault();
              window.__rlShowSection(sec.dataset.rlSection, id);
            }
          });
        })();
        """
      view.evaluateJavaScript(script)
    }

    func updateTheme(_ view: WKWebView) {
      #if os(macOS)
        view.appearance = NSAppearance(named: parent.darkMode ? .darkAqua : .aqua)
      #elseif os(iOS)
        view.overrideUserInterfaceStyle = parent.darkMode ? .dark : .light
      #endif
      guard ready, renderedDarkMode != parent.darkMode else { return }
      renderedDarkMode = parent.darkMode
      let theme = parent.darkMode ? "dark" : "light"
      view.evaluateJavaScript("document.documentElement.dataset.theme = '\(theme)'")
    }

    func applyLevel(_ view: WKWebView) {
      guard ready else { return }
      let anchor = parent.targetAnchor ?? ""
      let key = "\(parent.level.sectionKey)-\(parent.levelTick)-\(anchor)"
      guard renderedLevelKey != key else { return }
      handledLevelTick = parent.levelTick
      renderedLevelKey = key
      if !anchor.isEmpty {
        view.evaluateJavaScript(
          "window.__rlShowSection && window.__rlShowSection('\(parent.level.sectionKey)', '\(anchor)')"
        )
      } else {
        view.evaluateJavaScript(
          "window.__rlShowSection && window.__rlShowSection('\(parent.level.sectionKey)')"
        )
      }
    }

    var renderedLevelKey: String?

    func jumpToFigure(_ view: WKWebView) {
      guard ready, parent.jump > 0, handledJump != parent.jump else { return }
      handledJump = parent.jump
      view.evaluateJavaScript(
        "window.__rlShowSection && window.__rlShowSection('undergrad', 'solar-deflection-figure')"
      )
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
    context.coordinator.updateTheme(view)
    context.coordinator.updateCaption(view)
    context.coordinator.applyLevel(view)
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
