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

  private var isCompact: Bool { horizontalSizeClass == .compact }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: isCompact ? 18 : 24) {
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
          VStack(alignment: .leading, spacing: 8) {
            Text("Relativity Lab").font(.system(size: isCompact ? 34 : 46, weight: .bold))
              .accessibilityAddTraits(.isHeader)
            Text("Explore how motion and gravity change what clocks, light, and orbits reveal.")
              .font(isCompact ? .callout : .title3).foregroundStyle(.secondary)
          }.padding(.vertical, isCompact ? 4 : 12)
          if showModuleShortcuts {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: isCompact ? 155 : 205), spacing: 10)], spacing: 10) {
              module("Explanation", "text.book.closed", .explanation)
              module("Origins and Derivations", "book.pages", .foundations)
              module("Explore concepts", "map", .atlas)
              module("Field Equation Studio", "function", .studio(.intuition))
            }
          }
          Text("Immersive Experiments").font(.title2.bold()).accessibilityAddTraits(.isHeader)
        }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: isCompact ? 260 : 240), spacing: isCompact ? 14 : 18)], spacing: isCompact ? 14 : 18) {
          tile(
            "Light bending", icon: "sun.horizon", artwork: EclipseArtwork.image, action: openEclipse
          )
          ForEach(Lab.allCases) { item in
            tile(galleryTitle(for: item), icon: item.icon, artwork: artwork(for: item)) {
              openExperiment(item)
            }
          }
        }
        if close == nil {
          DisclosureGroup("Guided Labs Archive") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: isCompact ? 155 : 225), spacing: 10)], spacing: 10) {
              ForEach(Lab.allCases) { item in
                module(item.rawValue, item.icon, .lab(item))
              }
            }.padding(.top, 10)
          }
        }
      }.padding(isCompact ? 16 : 32).frame(maxWidth: 1120).frame(maxWidth: .infinity)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(labWindowBackground)
    .accessibilityElement(children: .contain)
  }

  private func module(_ title: String, _ icon: String, _ workspace: Workspace) -> some View {
    Button { openWorkspace(workspace) } label: {
      Label(title, systemImage: icon).font(.headline)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .padding(.horizontal, 14)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }.buttonStyle(.plain)
  }

  private func tile(_ title: String, icon: String, artwork: Image?, action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 0) {
        GeometryReader { imageArea in
          ZStack {
            Color(red: 0.035, green: 0.055, blue: 0.085)
            if let artwork {
              artwork.resizable().scaledToFill()
                .frame(width: imageArea.size.width, height: imageArea.size.height)
            }
          }.clipped()
        }.aspectRatio(1.9, contentMode: .fit).accessibilityHidden(true)
        HStack(spacing: 10) {
          Image(systemName: icon).foregroundStyle(labInk)
          Text(title).font(.headline)
          Spacer(minLength: 4)
          Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
        }.padding(14)
      }.background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 18))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay {
          RoundedRectangle(cornerRadius: 18).strokeBorder(.quaternary, lineWidth: 1)
            .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: 18))
    }.buttonStyle(.plain).accessibilityLabel(title)
  }

  private func artwork(for item: Lab) -> Image? {
    switch item {
    case .train: TrainArtwork.image
    case .cloud: CabinArtwork.image
    case .clocks: RedshiftArtwork.image
    case .orbit: MercuryArtwork.image
    }
  }
}
