import SwiftUI

func galleryTitle(for experiment: Lab) -> String {
  switch experiment {
  case .cloud: "The Falling Cabin"
  case .clocks: "Gravitational redshift"
  default: experiment.rawValue
  }
}

struct ExperimentGallery: View {
  let close: () -> Void
  let openEclipse: () -> Void
  let openExperiment: (Lab) -> Void
  let openWorkspace: (Workspace) -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        HStack {
          Text("All experiments")
            .font(.system(size: 36, weight: .medium, design: .serif))
            .accessibilityAddTraits(.isHeader)
          Spacer()
          Button(action: close) { Label("Close gallery", systemImage: "xmark") }
            .labelStyle(.iconOnly)
            .glassNavigationButton()
            .keyboardShortcut(.escape, modifiers: [])
        }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 18)], spacing: 18) {
          tile(
            "Light bending", icon: "sun.horizon", artwork: EclipseArtwork.image, action: openEclipse
          )
          ForEach(Lab.allCases) { item in
            tile(galleryTitle(for: item), icon: item.icon, artwork: artwork(for: item)) {
              openExperiment(item)
            }
          }
        }
        HStack(spacing: 16) {
          Button("Explanation") { openWorkspace(.explanation) }
          Button("Origins and Derivations") { openWorkspace(.foundations) }
          Button("Explore concepts") { openWorkspace(.atlas) }
          Button("Field Equation Studio") { openWorkspace(.studio(.intuition)) }
        }.buttonStyle(.link)
      }.padding(32).frame(maxWidth: 1120).frame(maxWidth: .infinity)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(nsColor: .windowBackgroundColor))
    .accessibilityElement(children: .contain)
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
