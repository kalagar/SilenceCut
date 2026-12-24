import AVKit
import SilenceCore
import SwiftUI
import UniformTypeIdentifiers

@main
struct SilenceCutApp: App {
    @State private var project = Project()
    @State private var isChoosing = false

    var body: some Scene {
        Window("SilenceCut", id: "main") {
            ContentView(project: project, isChoosing: $isChoosing)
                .frame(minWidth: 760, minHeight: 560)
                .foregroundStyle(Color.ink)
                .tint(.accent)
        }
        .defaultSize(width: 1100, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open Video…") { isChoosing = true }.keyboardShortcut("o")
            }
            // For comparing the two looks; the finished app should just follow the system.
            CommandGroup(before: .toolbar) {
                Menu("Appearance") {
                    Button("System") { NSApp.appearance = nil }
                    Button("Light") { NSApp.appearance = NSAppearance(named: .aqua) }
                    Button("Dark") { NSApp.appearance = NSAppearance(named: .darkAqua) }
                }
            }
        }
    }
}

struct ContentView: View {
    private static let videoTypes = [.mpeg4Movie, .quickTimeMovie] + [UTType("com.apple.m4v-video")].compactMap(\.self)

    let project: Project
    @Binding var isChoosing: Bool
    @State private var isTargeted = false
    @FocusState private var isFocused: Bool
    @Environment(\.undoManager) private var undo

    var body: some View {
        Group {
            switch project.phase {
            case .empty: welcome
            case .reading(let progress): reading(progress)
            case .failed(let message): failed(message)
            case .ready: editor
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            EllipticalGradient(colors: [.canvasGlow, .canvas], center: .top, endRadiusFraction: 0.7).ignoresSafeArea()
            if isTargeted {
                RoundedRectangle(cornerRadius: 14).strokeBorder(.tint, lineWidth: 3).padding(8)
            }
        }
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .navigationTitle(project.name.isEmpty ? "SilenceCut" : project.name)
        .toolbar {
            if project.phase == .ready {
                Button("Open Video…", systemImage: "folder") { isChoosing = true }
                    .help("Open another video")
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            open(url)
            return true
        } isTargeted: { isTargeted = $0 }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: Self.videoTypes) { result in
            if case .success(let url) = result { open(url) }
        }
        .onOpenURL(perform: open)
        .focusable()
        .focusEffectDisabled()
        .focused($isFocused)
        .onKeyPress(.space) { act { project.togglePlay() } }
        .onKeyPress(.leftArrow) { act { project.jump(forward: false) } }
        .onKeyPress(.rightArrow) { act { project.jump(forward: true) } }
        .onKeyPress(.return) {
            guard let pause = project.currentPause else { return .ignored }
            return act { project.toggle(pause, undo: undo) }
        }
    }

    private func open(_ url: URL) {
        undo?.removeAllActions(withTarget: project)
        project.open(url)
        isFocused = true
    }

    private func act(_ action: () -> Void) -> KeyPress.Result {
        guard project.phase == .ready else { return .ignored }
        action()
        return .handled
    }

    // MARK: Before a video is ready

    private var welcome: some View {
        VStack(spacing: 14) {
            Image(systemName: "waveform").font(.system(size: 44, weight: .light)).foregroundStyle(Color.accent)
                .accessibilityHidden(true)
            Text("Drop a video to find its pauses").font(.title2.weight(.semibold))
            Text("Videos stay on your Mac.").foregroundStyle(Color.supporting)
            Button { isChoosing = true } label: { Text("Open Video…").foregroundStyle(Color.onGold) }
                .buttonStyle(.glassProminent).tint(.gold).controlSize(.large).padding(.top, 6)
        }
    }

    private func reading(_ progress: Double) -> some View {
        VStack(spacing: 12) {
            Text("Listening for pauses…").font(.title3.weight(.medium))
            ProgressView(value: progress).frame(width: 260)
        }
    }

    private func failed(_ message: String) -> some View {
        VStack(spacing: 14) {
            Text(message).font(.title3).multilineTextAlignment(.center).frame(maxWidth: 420)
            Button("Choose Another Video…") { isChoosing = true }.controlSize(.large)
        }
    }

    // MARK: Editor

    private var editor: some View {
        VStack(spacing: 16) {
            ZStack {
                PlayerView(player: project.originalPlayer).opacity(project.showsCut ? 0 : 1)
                PlayerView(player: project.cutPlayer).opacity(project.showsCut ? 1 : 0)
            }
            .aspectRatio(project.aspectRatio, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 10))
            .frame(maxWidth: .infinity, minHeight: 140, maxHeight: .infinity)
            .accessibilityLabel("Video preview")
            controls
        }
        .padding(20)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            transport
            WaveformView(project: project).frame(minHeight: 110, idealHeight: 180, maxHeight: 180)
            OverviewView(project: project).frame(height: 30)
            tuning
        }
        .padding(18)
        // Not glass: glass drops its tint and turns gray whenever the window is inactive.
        .background(Color.raised, in: .rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Color.ink.opacity(0.14)) }
        .layoutPriority(1)
    }

    private var transport: some View {
        HStack(spacing: 14) {
            Button { project.togglePlay() } label: {
                Label(project.isPlaying ? "Pause" : "Play", systemImage: project.isPlaying ? "pause.fill" : "play.fill")
                    .foregroundStyle(Color.onGold)
            }
            .labelStyle(.iconOnly).buttonStyle(.glassProminent).tint(.gold).buttonBorderShape(.circle).controlSize(.large)
            .contentTransition(.symbolEffect(.replace))

            TimelineView(.animation(minimumInterval: 0.1, paused: !project.isPlaying)) { _ in
                let now = project.showsCut ? project.cuts.position(of: project.now) : project.now
                let length = project.showsCut ? project.cuts.newDuration : project.cuts.duration
                Text("\(clock(now)) / \(clock(length))").monospacedDigit().foregroundStyle(Color.supporting)
            }

            Picker("Preview", selection: Binding(get: { project.showsCut }, set: { project.show(cut: $0) })) {
                Text("Original").tag(false)
                Text("Cut").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
            .disabled(project.isAllSilent)

            Spacer()
            result
        }
    }

    @ViewBuilder private var result: some View {
        if project.isAllSilent {
            Text("The whole video is below the silence line.").foregroundStyle(Color.supporting)
        } else if project.cuts.pauses.isEmpty {
            Text("No pauses at these settings.").foregroundStyle(Color.supporting)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(clock(project.cuts.newDuration))
                    .font(.system(size: 40, weight: .light)).monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.2), value: clock(project.cuts.newDuration))
                VStack(alignment: .leading, spacing: 1) {
                    Text("from \(clock(project.cuts.duration))")
                    Text("\(clock(project.cuts.removedTime)) removed · \(project.cuts.removed.count) cuts")
                }
                .font(.callout).monospacedDigit().foregroundStyle(Color.supporting)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var tuning: some View {
        // In a narrow window the titles move above the sliders, which would otherwise be too short to use.
        ViewThatFits(in: .horizontal) {
            settings(in: AnyLayout(HStackLayout(spacing: 10)))
            settings(in: AnyLayout(VStackLayout(alignment: .leading, spacing: 4)))
        }
    }

    private func settings(in layout: AnyLayout) -> some View {
        @Bindable var project = project
        return HStack(spacing: 32) {
            setting("Silence below", unit: "dB", value: $project.level, range: Project.levels, step: 1, in: layout)
            setting("Longer than", unit: "s", value: $project.length, range: Project.lengths, step: 0.1, in: layout)
            setting("Breathing room", unit: "s", value: $project.margin, range: Project.margins, step: 0.05, in: layout)
        }
    }

    private func setting(
        _ title: String, unit: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double,
        in layout: AnyLayout
    ) -> some View {
        // Rounding here avoids the tick marks a stepped slider draws.
        let rounded = Binding(
            get: { value.wrappedValue },
            set: { value.wrappedValue = min(max(range.lowerBound, ($0 / step).rounded() * step), range.upperBound) })
        let digits = step < 0.1 ? 2 : step < 1 ? 1 : 0
        return layout {
            Text(title).fixedSize()
            HStack(spacing: 10) {
                Slider(value: rounded, in: range) { Text(title) }.labelsHidden().frame(minWidth: 80, idealWidth: 80)
                TextField(title, value: rounded, format: .number.precision(.fractionLength(digits)))
                    .labelsHidden().multilineTextAlignment(.trailing).monospacedDigit().frame(width: 48)
                    .onSubmit { isFocused = true }
                Text(unit).foregroundStyle(Color.supporting)
            }
        }
    }

    private func clock(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        let tail = String(format: "%02d", total % 60)
        return total < 3600
            ? "\(total / 60):\(tail)"
            : "\(total / 3600):\(String(format: "%02d", total / 60 % 60)):\(tail)"
    }
}

private struct PlayerView: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.player = player
        view.controlsStyle = .none
        view.videoGravity = .resizeAspect
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {}
}
