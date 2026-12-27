import SwiftUI

#if os(macOS)
  import AppKit
#endif

struct ExperimentInfoTile: View {
  struct LegendEntry {
    let label: String
    let icon: String
    let color: Color
  }

  let subtitle: String
  var scrollHint = isTouchPlatform ? "Drag vertically to scrub time." : "Scroll to scrub time."
  let note: String
  var legend: [LegendEntry] = []
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @State private var expanded = false

  private var isCompact: Bool { horizontalSizeClass == .compact }

  var body: some View {
    surface
      .padding(.horizontal, isCompact ? 12 : 20)
      .padding(.top, isCompact ? 8 : 14)
      .padding(.bottom, isCompact ? 4 : 8)
      .allowsHitTesting(isCompact)
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack(alignment: .top, spacing: 8) {
        Text(subtitle)
          .font(isCompact ? .caption.weight(.medium) : .callout.weight(.medium))
          .lineLimit(isCompact && !expanded ? 2 : nil)
        if isCompact {
          Spacer(minLength: 4)
          Button {
            withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
          } label: {
            Image(systemName: expanded ? "chevron.up.circle.fill" : "info.circle")
              .foregroundStyle(.secondary)
          }
          .buttonStyle(.plain)
          .accessibilityLabel(expanded ? "Hide details" : "Show details")
        }
      }
      if !isCompact || expanded {
        Text(scrollHint).font(.caption).foregroundStyle(.secondary)
        Text(note).font(.caption).foregroundStyle(.secondary)
        if !legend.isEmpty {
          ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { legendLabels }
            VStack(alignment: .leading, spacing: 4) { legendLabels }
          }.font(.caption)
        }
      }
    }
    .frame(maxWidth: 520, alignment: .leading)
    .fixedSize(horizontal: false, vertical: true)
    .padding(.horizontal, isCompact ? 12 : 14)
    .padding(.vertical, isCompact ? 8 : 10)
    .accessibilityElement(children: isCompact ? .contain : .combine)
  }

  private var legendLabels: some View {
    ForEach(legend, id: \.label) { entry in
      Label(entry.label, systemImage: entry.icon).foregroundStyle(entry.color)
    }
  }

  @ViewBuilder private var surface: some View {
    let shape = RoundedRectangle(cornerRadius: 16)
    if #available(iOS 26, macOS 26, *), !reduceTransparency {
      content.glassEffect(.regular, in: shape)
    } else if reduceTransparency {
      content.background(labWindowBackground, in: shape)
    } else {
      content.background(.regularMaterial, in: shape)
    }
  }
}

extension View {
  @ViewBuilder func glassNavigationButton() -> some View {
    if #available(iOS 26, macOS 26, *) {
      self.buttonStyle(.glass)
    } else {
      self.buttonStyle(.bordered)
    }
  }
}

struct SteppedExperimentSlider: View {
  let title: String
  @Binding var value: Double
  let range: ClosedRange<Double>
  let step: Double

  private var sliderValue: Binding<Double> {
    Binding(
      get: { value },
      set: { proposed in
        let steps = ((proposed - range.lowerBound) / step).rounded()
        value = min(range.upperBound, max(range.lowerBound, range.lowerBound + steps * step))
      }
    )
  }

  var body: some View {
    // The native stepped slider draws ticks even with a nil tick provider.
    Slider(value: sliderValue, in: range) { Text(title) }
      .labelsHidden()
      .accessibilityLabel(title)
      .accessibilityAdjustableAction { direction in
        switch direction {
        case .increment: sliderValue.wrappedValue += step
        case .decrement: sliderValue.wrappedValue -= step
        @unknown default: break
        }
      }
  }
}

struct ExperimentPlayback: View {
  let playing: Bool
  var playTitle = "Play"
  var pauseTitle = "Pause"
  var stepTitle = "Step"
  var resetTitle = "Reset"
  let togglePlayback: () -> Void
  let step: () -> Void
  var reset: (() -> Void)?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    if #available(iOS 26, macOS 26, *) {
      GlassEffectContainer(spacing: 6) {
        buttons.buttonStyle(.glass)
      }
    } else {
      buttons.buttonStyle(.bordered)
    }
  }

  private var buttons: some View {
    HStack(spacing: 8) {
      let playbackTitle = playing ? pauseTitle : playTitle
      Button(action: togglePlayback) {
        Label(playbackTitle, systemImage: playing ? "pause.fill" : "play.fill")
      }
      .platformHelp(playbackTitle)
      .keyboardShortcut(.space, modifiers: [])
      .disabled(reduceMotion)

      Button(action: step) {
        Label(stepTitle, systemImage: "forward.frame.fill")
      }
      .platformHelp(stepTitle)
      .keyboardShortcut(.rightArrow, modifiers: [])

      if let reset {
        Button(action: reset) {
          Label(resetTitle, systemImage: "arrow.counterclockwise")
        }.platformHelp(resetTitle)
      }
    }
    .labelStyle(.iconOnly)
  }
}

private struct ExperimentShelfBounds: PreferenceKey {
  static var defaultValue: Anchor<CGRect>? { nil }

  static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
    if let bounds = nextValue() { value = bounds }
  }
}

extension View {
  func experimentShelf(active: Bool) -> some View {
    modifier(ExperimentShelfModifier(active: active))
  }
}

private struct ExperimentShelfModifier: ViewModifier {
  let active: Bool
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  func body(content: Content) -> some View {
    let compact = horizontalSizeClass == .compact
    content
      .padding(.horizontal, compact ? 14 : 22)
      .padding(.vertical, compact ? 10 : 14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .anchorPreference(key: ExperimentShelfBounds.self, value: .bounds) { active ? $0 : nil }
  }
}

enum SpaceArtwork {
  static let starfield = bundledArtwork("MercuryStarfield")
}

struct ImmersiveBackdrop: View {
  let artwork: Image?
  var artworkFrame: ((CGSize) -> CGRect)?

  var body: some View {
    GeometryReader { bounds in
      ZStack {
        Color(red: 0.022, green: 0.032, blue: 0.047)
        if let artwork, let frame = artworkFrame?(bounds.size) {
          artwork.resizable()
            .frame(width: frame.width, height: frame.height)
            .position(x: frame.midX, y: frame.midY)
        } else {
          artwork?.resizable().scaledToFill()
        }
        LinearGradient(
          stops: [
            .init(color: .black.opacity(0.64), location: 0),
            .init(color: .black.opacity(0.19), location: 0.32),
            .init(color: .black.opacity(0.19), location: 0.65),
            .init(color: .black.opacity(0.48), location: 1)
          ],
          startPoint: .top, endPoint: .bottom
        )
      }
      .frame(width: bounds.size.width, height: bounds.size.height)
      .clipped()
    }
    .modifier(ArtworkExtension())
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private struct ArtworkExtension: ViewModifier {
    func body(content: Content) -> some View {
      if #available(iOS 26, macOS 26, *) {
        content.backgroundExtensionEffect()
      } else {
        content
      }
    }
  }
}

enum ExperimentDisplay: CaseIterable {
  case scene, diagram, combined
}

struct ExperimentComparison<Panel: View>: View {
  let display: ExperimentDisplay
  let sceneTitle: String
  let diagramTitle: String
  @ViewBuilder let panel: (Bool) -> Panel
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.verticalSizeClass) private var verticalSizeClass

  private var stackVertically: Bool {
    horizontalSizeClass == .compact && verticalSizeClass == .regular
  }

  var body: some View {
    if display == .combined {
      if stackVertically {
        VStack(spacing: 0) {
          labeledPanel(false, sceneTitle)
          Divider()
          labeledPanel(true, diagramTitle)
        }
      } else {
        HStack(spacing: 0) {
          labeledPanel(false, sceneTitle)
          Divider()
          labeledPanel(true, diagramTitle)
        }
      }
    } else {
      panel(display == .diagram)
    }
  }

  private func labeledPanel(_ diagram: Bool, _ title: String) -> some View {
    VStack(spacing: 0) {
      Text(title).font(.caption.weight(.semibold))
        .frame(maxWidth: .infinity).padding(.vertical, 5)
        .background(.black.opacity(0.55))
      panel(diagram)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }
  }
}

extension View {
  /// Runs `tick` with elapsed seconds while `active` is true, cancelling automatically when paused or inactive.
  func playbackLoop(active: Bool, fps: Double = 30, tick: @escaping (Double) -> Void) -> some View {
    task(id: active) {
      guard active else { return }
      let clock = ContinuousClock()
      let interval = Duration.seconds(1.0 / fps)
      var last = clock.now
      while !Task.isCancelled {
        try? await clock.sleep(for: interval)
        guard !Task.isCancelled else { break }
        let now = clock.now
        let elapsed = last.duration(to: now)
        last = now
        let dt =
          Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        tick(min(dt, 0.1))
      }
    }
  }

  func sceneScroll(active: Bool, _ scrub: @escaping (Double) -> Void) -> some View {
    #if os(macOS)
      background(ExperimentScrollRegion { event in
        let delta = -event.scrollingDeltaY
        guard active, delta != 0, abs(delta) >= abs(event.scrollingDeltaX) else { return false }
        let fraction = event.hasPreciseScrollingDeltas ? delta / 600 : delta / 24
        scrub(min(0.2, max(-0.2, fraction)))
        return true
      }.allowsHitTesting(false))
    #else
      modifier(TouchVerticalScrub(active: active, scrub: scrub))
    #endif
  }
}

extension GraphicsContext {
  func drawLine(
    from start: CGPoint, to end: CGPoint, color: Color,
    width: Double = 1.5, dash: [CGFloat] = []
  ) {
    var path = Path()
    path.move(to: start)
    path.addLine(to: end)
    stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, dash: dash))
  }

  func drawDot(
    at center: CGPoint, radius: Double, color: Color, outline: Color? = nil
  ) {
    let shape = Path(
      ellipseIn: CGRect(
        x: center.x - radius, y: center.y - radius,
        width: 2 * radius, height: 2 * radius))
    fill(shape, with: .color(color))
    if let outline { stroke(shape, with: .color(outline)) }
  }

  func drawLabel(
    _ text: String, at point: CGPoint, color: Color = .white,
    font: Font = .caption.weight(.semibold), anchor: UnitPoint = .leading
  ) {
    draw(Text(text).font(font).foregroundStyle(color), at: point, anchor: anchor)
  }
}

struct ExperimentPages<Page: Hashable, Panel: View>: View {
  @Binding var selection: Page
  let pages: [Page]
  let label: (Page) -> String
  @ViewBuilder let panel: (Page, Bool) -> Panel
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @State private var visiblePage: Page?
  @State private var pageMotion = PageMotion()

  private var scrollPosition: Binding<Page?> {
    Binding(get: { visiblePage ?? selection }, set: { visiblePage = $0 })
  }

  var body: some View {
    VStack(spacing: 0) {
      if #available(iOS 18, macOS 15, *) {
        scroller.onScrollPhaseChange { _, phase in
          if phase == .idle, let visiblePage, selection != visiblePage {
            selection = visiblePage
          }
        }
      } else {
        scroller.onChange(of: visiblePage) { _, page in
          if let page, selection != page { selection = page }
        }
      }

      VStack(spacing: 0) {
        Text(label(selection))
          .font(.caption.weight(.medium))
          .foregroundStyle(.primary)
        HStack(spacing: 8) {
          ForEach(pages, id: \.self) { page in
            Button {
              if page == selection {
                selection = page
              } else {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
                  selection = page
                  visiblePage = page
                }
              }
            } label: {
              Circle()
                .fill(selection == page ? Color.primary : Color.secondary.opacity(0.5))
                .frame(width: 7, height: 7)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .platformHelp(label(page))
            .accessibilityLabel(label(page))
            .accessibilityAddTraits(selection == page ? .isSelected : [])
          }
        }
      }
      .frame(maxWidth: .infinity)
      .padding(.vertical, 4)
    }
    .backgroundPreferenceValue(ExperimentShelfBounds.self) { bounds in
      GeometryReader { viewport in
        if let bounds {
          let shelfTop = max(0, viewport[bounds].minY)
          VStack(spacing: 0) {
            Color.clear.frame(height: shelfTop)
            Rectangle()
              .fill(reduceTransparency
                ? AnyShapeStyle(labWindowBackground)
                : AnyShapeStyle(.ultraThinMaterial))
              .overlay(alignment: .top) { Divider() }
          }
        }
      }.allowsHitTesting(false)
    }
  }

  private var scroller: some View {
    GeometryReader { viewport in
      ScrollViewReader { reader in
        ScrollView(.horizontal) {
          LazyHStack(spacing: 0) {
            ForEach(pages, id: \.self) { page in
              let active = page == selection
              panel(page, active)
                .frame(width: viewport.size.width, height: viewport.size.height)
                .clipped()
                .lorentzContraction(pageMotion)
                .allowsHitTesting(active)
                .accessibilityHidden(!active)
                .id(page)
            }
          }.scrollTargetLayout()
        }
        .scrollContentBackground(.hidden)
        .scrollIndicators(.never, axes: .horizontal)
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: scrollPosition)
        .trackPageMotion(pageMotion)
        .onAppear { visiblePage = selection }
        // A remembered page is only reachable once the pages have a width.
        .onChange(of: viewport.size.width, initial: true) { _, width in
          guard width > 0 else { return }
          let page = selection
          Task { reader.scrollTo(page, anchor: .leading) }
        }
      }
    }
  }
}

#if os(macOS)
  private struct ExperimentScrollRegion: NSViewRepresentable {
    let handle: (NSEvent) -> Bool

    func makeNSView(context: Context) -> Region { Region() }
    func updateNSView(_ view: Region, context: Context) { view.handle = handle }

    final class Region: NSView {
      var handle: ((NSEvent) -> Bool)?
      private var monitor: Any?

      deinit {
        if let monitor { NSEvent.removeMonitor(monitor) }
      }

      override func viewWillMove(toWindow newWindow: NSWindow?) {
        if let monitor {
          NSEvent.removeMonitor(monitor)
          self.monitor = nil
        }
        super.viewWillMove(toWindow: newWindow)
      }

      override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let monitor {
          NSEvent.removeMonitor(monitor)
          self.monitor = nil
        }
        guard window != nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
          guard let self, event.window === window,
            visibleRect.contains(convert(event.locationInWindow, from: nil))
          else { return event }

          return handle?(event) == true ? nil : event
        }
      }
    }
  }
#else
  private struct TouchVerticalScrub: ViewModifier {
    let active: Bool
    let scrub: (Double) -> Void
    @State private var lastTranslationY: CGFloat = 0

    func body(content: Content) -> some View {
      content.gesture(
        AxisDrag(axis: .vertical, isEnabled: active) { translation, _ in
          let delta = translation.y - lastTranslationY
          lastTranslationY = translation.y
          scrub(min(0.2, max(-0.2, Double(-delta) / 320)))
        } ended: {
          lastTranslationY = 0
        }
      )
    }
  }
#endif
