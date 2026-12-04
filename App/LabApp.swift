import Combine
import RelativityPhysics
import SwiftUI

enum Mode: String, CaseIterable {
  case guide = "Guided"
  case sandbox = "Sandbox"
  case reader = "Reader"
}
struct Settings {
  var progress = 0.0, beta = 0.5, radius = 7000.0, height = 100.0
  var trainFrame = false, compact = false, reverse = false, overlay = true
  var prediction = "", reveal = false
}
let amber = Color(red: 1, green: 0.74, blue: 0.42)
let aqua = Color(red: 0.40, green: 0.87, blue: 0.85)
func number(_ n: Double, _ digits: Int = 2) -> String {
  n.formatted(.number.precision(.fractionLength(digits)))
}
@main struct LabApp: App {
  var body: some Scene {
    WindowGroup("Relativity Lab") { LabWindow() }.defaultSize(width: 1140, height: 830)
  }
}
struct LabWindow: View {
  @State private var lab: Lab = .train
  @State private var mode: Mode = .guide
  @State private var states = Dictionary(
    uniqueKeysWithValues: Lab.allCases.map { ($0, Settings()) })
  @State private var explanation = false
  @State private var atlas = false
  @State private var atlasTopic = AtlasTopic.equivalence
  @State private var perspective: Perspective?
  @State private var origins = false
  @State private var topic = Origin.measurements
  @State private var playing = false
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  let tick = Timer.publish(every: 1 / 30, on: .main, in: .common).autoconnect()
  var body: some View {
    let state = Binding(get: { states[lab]! }, set: { states[lab] = $0 })
    NavigationSplitView {
      List {
        Section("Reading") {
          Button {
            playing = false
            origins = false
            perspective = nil
            atlas = false
            explanation = true
          } label: {
            Label("Explanation", systemImage: "text.book.closed")
          }.buttonStyle(.plain).foregroundStyle(explanation ? aqua : .primary)
        }
        Section("Concept Atlas") {
          Button {
            explanation = false
            playing = false
            origins = false
            perspective = nil
            atlas = true
          } label: {
            Label("Explore concepts", systemImage: "map")
          }.buttonStyle(.plain).foregroundStyle(atlas ? aqua : .primary)
        }
        Section("Foundations") {
          Button {
            explanation = false
            atlas = false
            perspective = nil
            origins = true
            playing = false
          } label: {
            Label("Origins and Derivations", systemImage: "book.pages")
          }.buttonStyle(.plain).foregroundStyle(origins ? aqua : .primary)
        }
        Section("Field Equation Studio") {
          ForEach(Perspective.allCases, id: \.self) { item in
            Button {
              explanation = false
              playing = false
              origins = false
              atlas = false
              perspective = item
            } label: {
              Label(item.rawValue, systemImage: item.icon)
            }.buttonStyle(.plain).foregroundStyle(perspective == item ? aqua : .primary)
          }
        }
        Section("Experiments") {
          ForEach(Lab.allCases) { item in
            Button {
              explanation = false
              atlas = false
              perspective = nil
              origins = false
              lab = item
              playing = false
            } label: {
              Label(item.rawValue, systemImage: item.icon).frame(
                maxWidth: .infinity, alignment: .leading
              ).padding(.vertical, 7)
            }.buttonStyle(.plain).foregroundStyle(
              !explanation && !atlas && perspective == nil && !origins && item == lab
                ? aqua : .primary)
          }
        }
      }.navigationSplitViewColumnWidth(min: 210, ideal: 230)
    } detail: {
      if explanation {
        ExplanationReader()
      } else if atlas {
        AtlasView(topic: $atlasTopic)
      } else if let perspective {
        Studio(page: perspective)
      } else if origins {
        OriginsReader(topic: $topic) { destination in
          lab = destination
          mode = .sandbox
          origins = false
        }
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            Picker("Workspace", selection: $mode) {
              ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
            }.pickerStyle(.segmented).labelsHidden().frame(width: 280)
            Text(mode == .reader ? lab.chapter : lab.rawValue).font(
              .system(size: 32, weight: .medium, design: .serif))
            if mode == .reader {
              Text(lab.reading).font(.title3).lineSpacing(6)
              Text(lab.equation).font(.body.monospaced()).lineSpacing(5).padding().background(
                .quaternary, in: RoundedRectangle(cornerRadius: 10))
              Text(lab.source).foregroundStyle(.secondary)
              Button("Explore this experiment") { mode = .sandbox }
            } else {
              if mode == .guide {
                Text(lab.question)
                HStack {
                  ForEach(lab.choices, id: \.self) { option in
                    Button(option) { state.wrappedValue.prediction = option }.tint(
                      state.wrappedValue.prediction == option ? aqua : nil
                    ).buttonStyle(.borderedProminent)
                  }
                  Button(state.wrappedValue.reveal ? "Hide explanation" : "Explain") {
                    state.wrappedValue.reveal.toggle()
                  }
                }
                if state.wrappedValue.reveal { Text(lab.explanation).foregroundStyle(aqua) }
              }
              Instrument(lab: lab, s: state)
              HStack {
                Button(playing ? "Pause" : "Play") {
                  if state.wrappedValue.progress >= 1 { state.wrappedValue.progress = 0 }
                  playing.toggle()
                }.keyboardShortcut(.space, modifiers: []).disabled(reduceMotion)
                Button("Step") {
                  playing = false
                  state.wrappedValue.progress = min(
                    1, state.wrappedValue.progress + (lab == .orbit ? 0.125 : 0.025))
                }.keyboardShortcut(.rightArrow, modifiers: [])
                Button("Replay") {
                  state.wrappedValue.progress = 0
                  playing = !reduceMotion
                }
                Slider(value: state.progress, in: 0...1, onEditingChanged: { _ in playing = false })
                  .accessibilityLabel("Experiment progress")
              }
            }
          }.padding(28).frame(maxWidth: 1050, alignment: .leading)
        }.background(Color(red: 0.064, green: 0.085, blue: 0.11))
      }
    }.preferredColorScheme(.dark).frame(minWidth: 890, minHeight: 600)
      .onChange(of: mode) { playing = false }.onChange(of: reduceMotion) { playing = false }
      .onReceive(tick) { _ in
        guard playing else { return }
        states[lab]!.progress = min(1, states[lab]!.progress + 1 / 360)
        if states[lab]!.progress >= 1 { playing = false }
      }
  }
}
