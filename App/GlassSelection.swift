import SwiftUI

/// A short, mutually exclusive set of choices. Long lists still use standard menus.
struct GlassSelection<Value: Hashable>: View {
  let title: String
  @Binding var selection: Value
  let options: [Value]
  let label: (Value) -> String

  @Namespace private var indicator
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.colorScheme) private var colorScheme
  #if os(iOS)
    @Environment(\.horizontalSizeClass) private var widthClass
    private var isNarrow: Bool { widthClass == .compact }
  #else
    private let isNarrow = false
  #endif

  init(
    _ title: String, selection: Binding<Value>, options: [Value], label: @escaping (Value) -> String
  ) {
    self.title = title
    self._selection = selection
    self.options = options
    self.label = label
  }

  var body: some View {
    if #available(iOS 26, macOS 26, *), !reduceTransparency {
      HStack(spacing: 2) {
        ForEach(options, id: \.self) { value in
          Button {
            selection = value
          } label: {
            Text(label(value))
              .font(.callout.weight(.medium))
              .lineLimit(1)
              .minimumScaleFactor(isNarrow ? 0.75 : 1)
              .padding(.horizontal, isNarrow ? 8 : 12)
              .frame(minHeight: 28)
              .contentShape(Capsule())
              .background {
                if value == selection {
                  Capsule()
                    .fill(.primary.opacity(colorScheme == .dark ? 0.17 : 0.11))
                    .overlay {
                      Capsule().strokeBorder(.primary.opacity(0.11))
                    }
                    .matchedGeometryEffect(id: "selection", in: indicator)
                }
              }
          }.buttonStyle(.plain)
            .accessibilityAddTraits(value == selection ? .isSelected : [])
        }
      }
      .padding(4)
      .glassEffect(.regular, in: Capsule())
      .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: selection)
      .accessibilityElement(children: .contain)
      .accessibilityLabel(title)
    } else {
      nativePicker
    }
  }

  private var nativePicker: some View {
    Picker(title, selection: $selection) {
      ForEach(options, id: \.self) { value in
        Text(label(value)).tag(value)
      }
    }.pickerStyle(.segmented).labelsHidden()
  }
}
