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
            CommandGroup(replacing: .saveItem) {
                Button("Export") { project.startExport() }.keyboardShortcut("e").disabled(!project.canExport)
            }
            CommandGroup(before: .toolbar) {
                Group {
                    Button("Zoom In") { project.zoomIn() }.keyboardShortcut("+")
                    Button("Zoom Out") { project.zoomOut() }.keyboardShortcut("-")
                    Button("Show Whole Video") { project.zoomToFit() }.keyboardShortcut("0")
                }
                .disabled(project.phase != .ready)
                Divider()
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
    @State private var showsExportSettings = false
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
                ToolbarItem {
                    Button("Open Video…", systemImage: "folder") { isChoosing = true }
                        .help("Open another video")
                }
            }
            exportItems
        }
        .alert("The video couldn’t be exported", isPresented: exportFailed) {
            Button("Try Again") { project.startExport() }
            Button("Cancel", role: .cancel) {}
        } message: {
            if case .failed(let message) = project.export { Text(message) }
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

    // MARK: Export

    private var exportFailed: Binding<Bool> {
        Binding(
            get: { if case .failed = project.export { true } else { false } },
            set: { if !$0, case .failed = project.export { project.dismissExport() } })
    }

    @ToolbarContentBuilder private var exportItems: some ToolbarContent {
        if case .running(let progress) = project.export {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 10) {
                    ProgressView(value: progress).frame(width: 90).accessibilityLabel("Exporting")
                    Text(progress, format: .percent.precision(.fractionLength(0))).monospacedDigit()
                }
                .fixedSize().padding(.horizontal, 10)
            }
            ToolbarSpacer(.fixed, placement: .primaryAction)
            ToolbarItem(placement: .primaryAction) {
                Button("Cancel") { project.cancelExport() }.help("Stop exporting")
            }
        } else {
            if case .done(let url) = project.export {
                ToolbarItem(placement: .primaryAction) {
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                        .help("Saved as \(url.lastPathComponent)")
                }
                ToolbarSpacer(.fixed, placement: .primaryAction)
            }
            if project.phase == .ready {
                ToolbarItem(placement: .primaryAction) {
                    Button(exportSummary) { showsExportSettings = true }
                        .help("Choose the quality, format and folder of the exported video")
                        .popover(isPresented: $showsExportSettings, arrowEdge: .bottom) {
                            ExportSettingsView(project: project, length: newLength)
                        }
                }
                ToolbarSpacer(.fixed, placement: .primaryAction)
                ToolbarItem(placement: .primaryAction) {
                    Button { project.startExport() } label: { Text("Export").foregroundStyle(Color.onGold) }
                        .buttonStyle(.glassProminent).tint(.gold).disabled(!project.canExport)
                        .help("Save the cut video as a new file")
                }
            }
        }
    }

    private var exportSummary: String {
        let settings = project.exportSettings
        if settings.target.isPlatform { return "\(settings.target.name) · \(settings.quality.name)" }
        guard settings.target == .custom, let rates = settings.rates else { return settings.target.name }
        return "\(rates.video.formatted()) Mbps"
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
            HStack(spacing: 8) {
                OverviewView(project: project).frame(height: 30)
                Group {
                    Button("Zoom Out", systemImage: "minus.magnifyingglass") { project.zoomOut() }.help("Zoom out (⌘−)")
                    Button("Zoom In", systemImage: "plus.magnifyingglass") { project.zoomIn() }.help("Zoom in (⌘+)")
                    Button("Show Whole Video", systemImage: "arrow.left.and.right") { project.zoomToFit() }
                        .help("Show the whole video (⌘0)")
                }
                .labelStyle(.iconOnly).buttonStyle(.borderless).imageScale(.large)
            }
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
                let now = project.showsCut ? project.cuts.position(of: project.now) / project.speed : project.now
                let length = project.showsCut ? newLength : project.cuts.duration
                Text("\(clock(now)) / \(clock(length))").monospacedDigit().foregroundStyle(Color.supporting)
            }

            Picker("Preview", selection: Binding(get: { project.showsCut }, set: { project.show(cut: $0) })) {
                Text("Original").tag(false)
                Text("Cut").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
            .disabled(project.isAllSilent)

            Picker("Speed", selection: Binding(get: { project.speed }, set: { project.speed = $0 })) {
                ForEach(Project.speeds, id: \.self) { Text("\($0.formatted())×").tag($0) }
            }
            .labelsHidden().fixedSize().help("Speed of the preview and the exported video")

            Spacer()
            result
        }
    }

    /// How long the exported video will be.
    private var newLength: Double { project.cuts.newDuration / project.speed }

    @ViewBuilder private var result: some View {
        if project.isAllSilent {
            Text("The whole video is below the silence line.").foregroundStyle(Color.supporting)
        } else if project.cuts.pauses.isEmpty && project.speed == 1 {
            Text("No pauses at these settings.").foregroundStyle(Color.supporting)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(clock(newLength))
                    .font(.system(size: 40, weight: .light)).monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.2), value: clock(newLength))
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
