import SwiftUI

func galleryTitle(for experiment: Lab) -> String {
  switch experiment {
  case .cloud: "The Falling Cabin"
  case .clocks: "Gravitational redshift"
  default: experiment.rawValue
  }
}

struct ExperimentGallery: View {
  var close: (() -> Void)? = nil
  let openEclipse: () -> Void
  let openExperiment: (Lab) -> Void
  let openWorkspace: (Workspace) -> Void
  var showModuleShortcuts = true
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var selectedChapter = 0
  @State private var scrollProgress = 0.0
  @State private var scrollVelocity = 0.0
  @State private var pointerLocation: CGPoint?

  private var isCompact: Bool { horizontalSizeClass == .compact }

  private struct ChapterPrinciple: Identifiable {
    let id: String
    let title: String
    let quote: String
    let icon: String
    let destination: Workspace
  }

  private struct ChapterOverview: Identifiable {
    let number: Int
    let shortTitle: String
    let title: String
    let summary: String
    let principles: [ChapterPrinciple]

    var id: Int { number }
  }

  private var chapters: [ChapterOverview] {
    [
      ChapterOverview(
        number: 1,
        shortTitle: "1 · Motion",
        title: "Chapter 1: Space and Time Trade Places",
        summary: "Starts before gravity, with observers who simply move. Light keeps one speed for all of them, so their rulers, clocks and sense of “now” have to give way instead.",
        principles: [
          ChapterPrinciple(
            id: "exchange-rate",
            title: "The Exchange Rate",
            quote: "The speed of light is less a speed limit than an exchange rate: how much space one second is worth.",
            icon: "arrow.left.arrow.right",
            destination: .atlasTopic(.intervals)
          ),
          ChapterPrinciple(
            id: "chasing-light",
            title: "Chasing Light",
            quote: "Run after a light beam as fast as you like; it still leaves you behind at the full speed of light.",
            icon: "figure.run",
            destination: .atlasTopic(.chase)
          ),
          ChapterPrinciple(
            id: "turning-in-spacetime",
            title: "Turning in Spacetime",
            quote: "Turn a couch and it fits the doorway. Change speed and you turn through time, so lengths shrink with nothing crushed.",
            icon: "sofa",
            destination: .motion(.doorway)
          ),
          ChapterPrinciple(
            id: "proper-time",
            title: "Proper Time",
            quote: "Mass gives objects a timeline. Light has a beginning and an end, with no time of its own between them.",
            icon: "clock",
            destination: .atlasTopic(.minkowski)
          ),
        ]
      ),
      ChapterOverview(
        number: 2,
        shortTitle: "2 · Equivalence",
        title: "Chapter 2: The Equivalence Leap",
        summary: "Starts with Galileo’s falling-object puzzle and builds to Einstein’s breakthrough: gravity and acceleration are locally identical, leaving no observer with a privileged seat.",
        principles: [
          ChapterPrinciple(
            id: "weak-equivalence",
            title: "Weak Equivalence",
            quote: "A boulder has a thousand times more reason to fall than a feather—and a thousand times more reason not to budge.",
            icon: "lightbulb",
            destination: .studio(.intuition)
          ),
          ChapterPrinciple(
            id: "einstein-equivalence",
            title: "Einstein Equivalence",
            quote: "To escape the weight of the world, simply let go of the floor.",
            icon: "arrow.down.circle",
            destination: .atlasTopic(.equivalence)
          ),
          ChapterPrinciple(
            id: "general-relativity",
            title: "General Relativity",
            quote: "Motion has no referee—even a spinning seat can claim to be still and blame a force.",
            icon: "clock.arrow.circlepath",
            destination: .atlasTopic(.disk)
          ),
        ]
      ),
      ChapterOverview(
        number: 3,
        shortTitle: "3 · Geometry",
        title: "Chapter 3: The Geometry of Spacetime",
        summary: "Follows the consequences of equivalence: if gravity warps rulers and clocks, flat geometry breaks down, coordinates become arbitrary labels, and spacetime itself becomes a dynamic participant.",
        principles: [
          ChapterPrinciple(
            id: "curved-spacetime",
            title: "Curved Spacetime",
            quote: "Gravity breaks the oldest promise in geometry: draw a circle around a star, and the rim outmeasures π.",
            icon: "triangle",
            destination: .atlasTopic(.geometry)
          ),
          ChapterPrinciple(
            id: "metric-tensor",
            title: "Metric Tensor",
            quote: "Gravity does not tug on rulers and clocks; it is the hidden ink that marks their ticks.",
            icon: "ruler",
            destination: .atlasTopic(.metric)
          ),
          ChapterPrinciple(
            id: "general-covariance",
            title: "General Covariance",
            quote: "Coordinates are only the handwriting; nature’s laws read the same no matter how you slant the page.",
            icon: "grid",
            destination: .atlasTopic(.coordinates)
          ),
          ChapterPrinciple(
            id: "background-independence",
            title: "Background Independence",
            quote: "Spacetime isn’t a rigid box holding the universe; the contents decide the shape of the walls.",
            icon: "book.pages",
            destination: .origin(.geometry)
          ),
        ]
      ),
      ChapterOverview(
        number: 4,
        shortTitle: "4 · Curvature",
        title: "Chapter 4: Motion, Light, and True Curvature",
        summary: "Shows how planets, light beams, and the rest of physics behave inside curved spacetime—and how to tell genuine curvature apart from a mere change of coordinates.",
        principles: [
          ChapterPrinciple(
            id: "geodesic-principle",
            title: "Geodesic Principle",
            quote: "Earth has been flying dead straight for four billion years—and somehow keeps arriving back where it started.",
            icon: "point.topleft.down.to.point.bottomright.curvepath",
            destination: .atlasTopic(.geodesic)
          ),
          ChapterPrinciple(
            id: "light-speed",
            title: "Light Speed",
            quote: "Gravity can bend a sunbeam’s road, but never its speedometer.",
            icon: "sun.horizon",
            destination: .atlasTopic(.bending)
          ),
          ChapterPrinciple(
            id: "intrinsic-curvature",
            title: "Intrinsic Curvature",
            quote: "Carry an arrow around a closed loop in curved spacetime without turning it once, and it still comes home pointing the wrong way.",
            icon: "globe",
            destination: .atlasTopic(.curvature)
          ),
          ChapterPrinciple(
            id: "minimal-coupling",
            title: "Minimal Coupling",
            quote: "Gravity doesn’t rewrite the rest of physics; it just hands the old equations a curved ruler.",
            icon: "chart.bar.doc.horizontal",
            destination: .atlasTopic(.tensors)
          ),
        ]
      ),
      ChapterOverview(
        number: 5,
        shortTitle: "5 · Field Equations",
        title: "Chapter 5: The Field Equations and the Return to Newton",
        summary: "Closes the loop by asking what bends spacetime in the first place, how Einstein’s equations lock in conservation automatically, and how everyday Newtonian gravity emerges from warped time.",
        principles: [
          ChapterPrinciple(
            id: "universal-coupling",
            title: "Universal Coupling",
            quote: "Everything that carries energy has weight—even light, and even the pressure holding a star apart.",
            icon: "bolt.horizontal",
            destination: .atlasTopic(.radiation)
          ),
          ChapterPrinciple(
            id: "field-equations",
            title: "Field Equations",
            quote: "Matter tells spacetime how to curve, and the curve itself carries enough energy to bend it further.",
            icon: "function",
            destination: .studio(.overview)
          ),
          ChapterPrinciple(
            id: "energy-conservation",
            title: "Energy Conservation",
            quote: "Energy is not conserved by a separate decree; the geometry of spacetime leaves nowhere for it to leak.",
            icon: "pencil.and.outline",
            destination: .studio(.derivation)
          ),
          ChapterPrinciple(
            id: "correspondence",
            title: "Correspondence",
            quote: "Everyday gravity feels like a pull through space, yet it is mostly the quiet slope of slower time.",
            icon: "arrow.down.to.line",
            destination: .atlasTopic(.field)
          ),
        ]
      ),
    ]
  }

  private struct ExperimentCard: Identifiable {
    let title: String
    let takeaway: String
    let action: () -> Void

    var id: String { title }
  }

  private var motionCards: [ExperimentCard] {
    [
      ExperimentCard(
        title: galleryTitle(for: .train),
        takeaway: "There is no such thing as universal “now”",
        action: { openExperiment(.train) }
      )
    ]
      + MotionLab.allCases.map { lab in
        ExperimentCard(
          title: lab.rawValue, takeaway: lab.takeaway, action: { openWorkspace(.motion(lab)) })
      }
  }

  private var gravityCards: [ExperimentCard] {
    [
      ExperimentCard(
        title: galleryTitle(for: .cloud),
        takeaway: "Gravity isn’t a force — it’s a shape",
        action: { openExperiment(.cloud) }
      ),
      ExperimentCard(
        title: "Light bending",
        takeaway: "Space and time bend light equally",
        action: openEclipse
      ),
      ExperimentCard(
        title: galleryTitle(for: .clocks),
        takeaway: "Time dilation is the color red",
        action: { openExperiment(.clocks) }
      ),
      ExperimentCard(
        title: galleryTitle(for: .orbit),
        takeaway: "Even orbits can orbit",
        action: { openExperiment(.orbit) }
      ),
    ]
  }

  var body: some View {
    ZStack {
      CosmicBackdrop(
        mode: .warp,
        scrollProgress: scrollProgress,
        scrollVelocity: scrollVelocity,
        pointerLocation: pointerLocation,
        intensity: 0.90
      )

      ScrollView {
        VStack(alignment: .leading, spacing: isCompact ? 20 : 28) {
          if let close {
            HStack {
              Text("All experiments").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
              Spacer()
              Button(action: close) { Label("Close gallery", systemImage: "xmark") }
                .labelStyle(.iconOnly)
                .glassNavigationButton()
                .keyboardShortcut(.escape, modifiers: [])
            }
          } else {
            VStack(alignment: .leading, spacing: 10) {
              Text("Relativity Lab")
                .font(.system(size: isCompact ? 36 : 48, weight: .semibold, design: .default))
                .tracking(-0.8)
                .accessibilityAddTraits(.isHeader)
              Text("Explore how motion and gravity change what clocks, light, and orbits reveal.")
                .font(isCompact ? .callout : .title3)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, isCompact ? 4 : 10)

            if showModuleShortcuts {
              LazyVGrid(
                columns: [GridItem(.adaptive(minimum: isCompact ? 155 : 205), spacing: 12)],
                spacing: 12
              ) {
                module("Explanation", "text.book.closed", .explanation)
                module("Origins and Derivations", "book.pages", .foundations)
                module("Explore concepts", "map", .atlas)
                module("Field Equation Studio", "function", .studio(.intuition))
              }
            }

            VStack(alignment: .leading, spacing: 6) {
              Text("Immersive Experiments")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
              if !reduceMotion {
                Text("Pull a card and it shortens along its motion, as fast things do.")
                  .font(.callout)
                  .foregroundStyle(.secondary)
              }
            }
          }

          cardGroup("Motion", motionCards, firstRow: 3)
          cardGroup("Gravity", gravityCards, firstRow: 2)

          if close == nil {
            conceptualRoadmap
          }
        }
        .padding(isCompact ? 16 : 32)
        .frame(maxWidth: 1120)
        .frame(maxWidth: .infinity)
      }
      .scrollContentBackground(.hidden)
      .trackCosmicScroll(progress: $scrollProgress, velocity: $scrollVelocity)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onContinuousHover { phase in
      switch phase {
      case .active(let location): pointerLocation = location
      case .ended: pointerLocation = nil
      }
    }
    .environment(\.colorScheme, .dark)
    .accessibilityElement(children: .contain)
  }

  @ViewBuilder private func cardGroup(
    _ title: String, _ cards: [ExperimentCard], firstRow: Int
  ) -> some View {
    VStack(alignment: .leading, spacing: isCompact ? 14 : 16) {
      Text(title)
        .font(.headline)
        .foregroundStyle(.secondary)
        .accessibilityAddTraits(.isHeader)
      if isCompact {
        VStack(spacing: 16) {
          ForEach(cards) { ExperimentTileView(card: $0) }
        }
      } else {
        VStack(spacing: 18) {
          ForEach([cards.prefix(firstRow), cards.dropFirst(firstRow)], id: \.startIndex) { row in
            HStack(alignment: .top, spacing: 18) {
              ForEach(row) { ExperimentTileView(card: $0, featured: row.count < 3) }
            }
            .fixedSize(horizontal: false, vertical: true)
          }
        }
      }
    }
  }

  private func module(_ title: String, _ icon: String, _ workspace: Workspace) -> some View {
    LiquidGlassModuleButton(title: title, icon: icon) {
      openWorkspace(workspace)
    }
  }

  private var conceptualRoadmap: some View {
    let chapter = chapters[selectedChapter]
    return VStack(alignment: .leading, spacing: 18) {
      VStack(alignment: .leading, spacing: 6) {
        Text("The Road to General Relativity")
          .font(.system(size: isCompact ? 26 : 34, weight: .semibold, design: .default))
          .tracking(-0.5)
          .accessibilityAddTraits(.isHeader)
        Text("Five chapters of ideas — select any principle to jump straight to its interactive section.")
          .font(isCompact ? .callout : .body)
          .foregroundStyle(.white.opacity(0.72))
      }

      ScrollView(.horizontal) {
        GlassSelection(
          "Chapters", selection: $selectedChapter, options: Array(chapters.indices)
        ) { chapters[$0].shortTitle }
      }
      .scrollIndicators(.hidden)

      VStack(alignment: .leading, spacing: 22) {
        VStack(alignment: .leading, spacing: 10) {
          Text(chapter.title)
            .font(.system(size: isCompact ? 22 : 28, weight: .semibold, design: .default))
            .tracking(-0.4)
            .foregroundStyle(.white)
          Text(chapter.summary)
            .font(.system(size: isCompact ? 15 : 17, weight: .regular, design: .default))
            .foregroundStyle(.white.opacity(0.78))
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
        }

        Divider().overlay(.white.opacity(0.14))

        if isCompact {
          LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 14)], spacing: 14) {
            ForEach(chapter.principles) { principle in
              PrincipleTileView(principle: principle, compact: true) {
                openWorkspace(principle.destination)
              }
            }
          }
        } else {
          HStack(alignment: .top, spacing: 16) {
            ForEach(chapter.principles) { principle in
              PrincipleTileView(principle: principle, compact: false) {
                openWorkspace(principle.destination)
              }
            }
          }
          .fixedSize(horizontal: false, vertical: true)
        }
      }
      .id(selectedChapter)
      .transition(.opacity)
      .padding(isCompact ? 20 : 30)
      .liquidGlassCard(cornerRadius: 26)
      .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.86), value: selectedChapter)
    }
    .padding(.top, 10)
  }

  private struct PrincipleTileView: View {
    let principle: ChapterPrinciple
    let compact: Bool
    let action: () -> Void
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
      Button(action: action) {
        VStack(alignment: .leading, spacing: 14) {
          Text(principle.title)
            .font(.system(size: compact ? 18 : 21, weight: .semibold, design: .default))
            .tracking(-0.3)
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)

          Text(principle.quote)
            .font(.system(size: compact ? 14 : 15.5, weight: .regular, design: .default))
            .foregroundStyle(.white.opacity(0.80))
            .lineSpacing(4.5)
            .fixedSize(horizontal: false, vertical: true)

          Spacer(minLength: 0)
        }
        .padding(compact ? 18 : 24)
        .frame(maxWidth: .infinity, minHeight: compact ? 152 : 204, maxHeight: .infinity, alignment: .topLeading)
        .background(
          .white.opacity(hovered ? 0.10 : 0.055),
          in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay {
          RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(
              hovered ? labInk.opacity(0.55) : .white.opacity(0.12),
              lineWidth: hovered ? 1.15 : 0.75
            )
            .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
      }
      .buttonStyle(.plain)
      .scaleEffect(hovered && !reduceMotion ? 1.018 : 1.0)
      .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82), value: hovered)
      .onHover { hovered = $0 }
    }
  }

  private struct LiquidGlassModuleButton: View {
    let title: String
    let icon: String
    let action: () -> Void
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
      Button(action: action) {
        Label(title, systemImage: icon)
          .font(.headline)
          .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
          .padding(.horizontal, 14)
          .liquidGlassCard(cornerRadius: 14, hovered: hovered)
          .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
      }
      .buttonStyle(.plain)
      .scaleEffect(hovered && !reduceMotion ? 1.015 : 1.0)
      .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82), value: hovered)
      .onHover { hovered = $0 }
    }
  }

  private struct ExperimentTileView: View {
    let card: ExperimentCard
    var featured = false
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var pull = LorentzPull()

    var body: some View {
      Button {
        // A pull that ends over the card should not also open it.
        if !pull.isPulled { card.action() }
      } label: {
        VStack(alignment: .leading, spacing: 10) {
          Text(card.title)
            .font(.system(size: featured ? 26 : 23, weight: .semibold, design: .default))
            .tracking(-0.5)
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)

          Text(card.takeaway)
            .font(.system(size: featured ? 17 : 16, weight: .medium, design: .default))
            .foregroundStyle(labInk)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(featured ? 28 : 26)
        .frame(
          maxWidth: .infinity,
          minHeight: featured ? 148 : 156,
          maxHeight: .infinity,
          alignment: .leading
        )
        .liquidGlassCard(cornerRadius: 24, hovered: hovered)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
      }
      .buttonStyle(.plain)
      .scaleEffect(hovered && !reduceMotion ? 1.015 : 1.0)
      .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.82), value: hovered)
      .onHover { hovered = $0 }
      .lorentzPull($pull)
      .zIndex(pull.isRaised ? 1 : 0)
      .accessibilityLabel(card.title)
      .accessibilityHint(card.takeaway)
    }
  }
}
