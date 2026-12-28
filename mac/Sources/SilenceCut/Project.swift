import AVFoundation
import Observation
import SilenceCore

/// One open video: its sound, its cuts and its playback.
/// All times are moments in the original video unless a name says otherwise.
@MainActor @Observable
final class Project {
    enum Phase: Equatable {
        case empty
        case reading(Double)
        case ready
        case failed(String)
    }

    enum Export: Equatable {
        case none
        case running(Double)
        case done(URL)
        case failed(String)
    }

    static let speeds = [1, 1.1, 1.25, 1.5, 1.75, 2]
    static let levels = -60.0 ... -6.0
    static let lengths = 0.1...3.0
    static let margins = 0.0...0.5

    private(set) var phase = Phase.empty
    private(set) var name = ""
    private(set) var loudness: Loudness?
    /// Width divided by height, as shown.
    private(set) var aspectRatio = 16.0 / 9.0
    private(set) var cuts = Cuts(duration: 0, pauses: [])
    private var kept: [Range<Double>] = []

    var level = -30.0 { didSet { if level != oldValue { retune() } } }
    var length = 0.5 { didSet { if length != oldValue { retune() } } }
    /// Seconds of a pause left at each side of its cut.
    var margin = 0.1 { didSet { if margin != oldValue { retune() } } }

    /// How fast both previews play, and how fast the exported video is.
    var speed = 1.0 {
        didSet {
            for player in [originalPlayer, cutPlayer] { player.defaultRate = Float(speed) }
            if isPlaying { player.rate = Float(speed) }
        }
    }
    private(set) var export = Export.none
    /// Remembered between launches.
    var exportSettings = Project.savedExportSettings() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(exportSettings), forKey: "exportSettings") }
    }

    private static func savedExportSettings() -> ExportSettings {
        UserDefaults.standard.data(forKey: "exportSettings")
            .flatMap { try? JSONDecoder().decode(ExportSettings.self, from: $0) } ?? ExportSettings()
    }

    private(set) var showsCut = false
    private(set) var isPlaying = false
    /// Where playback is while paused. While playing, ask `now`.
    private(set) var playhead = 0.0
    /// The first moment and the number of seconds the close-up shows.
    var viewStart = 0.0
    var viewSpan = 30.0

    // Both versions stay loaded, so switching between them never shows an empty frame.
    let originalPlayer = AVPlayer()
    let cutPlayer = AVPlayer()

    private var asset: AVURLAsset?
    /// The cuts the preview was built with. During a drag it is a moment behind `cuts`.
    private var previewCuts: Cuts?
    private var openTask: Task<Void, Never>?
    private var previewTask: Task<Void, Never>?
    private var exportTask: Task<Void, Never>?
    private var seeks = 0

    init() {
        for player in [originalPlayer, cutPlayer] {
            player.actionAtItemEnd = .pause
        }
        NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification, object: nil, queue: .main
        ) { [weak self] note in
            let item = note.object as? AVPlayerItem
            MainActor.assumeIsolated {
                guard let self, item === self.player.currentItem else { return }
                self.isPlaying = false
                self.playhead = self.cuts.duration
            }
        }
    }

    private var player: AVPlayer { showsCut ? cutPlayer : originalPlayer }

    var isAllSilent: Bool { cuts.duration > 0 && cuts.segments.isEmpty }

    var now: Double {
        guard isPlaying, seeks == 0 else { return playhead }
        let time = player.currentTime().seconds
        guard time.isFinite else { return playhead }
        return min(cuts.duration, showsCut ? (previewCuts ?? cuts).time(at: time) : time)
    }

    // MARK: Opening

    func open(_ url: URL) {
        openTask?.cancel()
        previewTask?.cancel()
        pause()
        originalPlayer.replaceCurrentItem(with: nil)
        cutPlayer.replaceCurrentItem(with: nil)
        let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        self.asset = asset
        name = url.lastPathComponent
        loudness = nil
        previewCuts = nil
        kept = []
        cuts = Cuts(duration: 0, pauses: [])
        showsCut = false
        playhead = 0
        viewStart = 0
        phase = .reading(0)
        // A running export carries on; a finished one belongs to the previous video.
        if case .running = export {} else { export = .none }

        openTask = Task {
            do {
                let loudness = try await Loudness.read(asset) { progress in
                    Task { @MainActor in
                        guard self.asset === asset, case .reading = self.phase else { return }
                        self.phase = .reading(progress)
                    }
                }
                let aspectRatio = try await Self.aspectRatio(of: asset)
                guard !Task.isCancelled else { return }
                self.aspectRatio = aspectRatio
                originalPlayer.replaceCurrentItem(with: AVPlayerItem(asset: asset))
                self.loudness = loudness
                viewSpan = min(30, loudness.duration)
                phase = .ready
                retune()
            } catch {
                guard !Task.isCancelled else { return }
                phase = .failed(error.localizedDescription)
            }
        }
    }

    private static func aspectRatio(of asset: AVURLAsset) async throws -> Double {
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw VideoError.noVideo }
        let (size, transform) = try await track.load(.naturalSize, .preferredTransform)
        // Phones store upright video sideways, with a rotation.
        let shown = CGRect(origin: .zero, size: size).applying(transform)
        return shown.height > 0 ? shown.width / shown.height : 16 / 9
    }

    // MARK: Cuts

    private func retune() {
        guard let loudness else { return }
        let position = now
        cuts = Cuts(
            duration: loudness.duration,
            pauses: loudness.pauses(below: level, lasting: length),
            kept: kept,
            margin: margin)
        if !isPlaying { playhead = position }
        buildPreview()
    }

    func toggle(_ pause: Cuts.Pause, undo: UndoManager?) {
        setKept(
            pause.isKept ? kept.filter { !$0.overlaps(pause.range) } : kept + [pause.range],
            undo: undo, name: pause.isKept ? "Cut Pause" : "Keep Pause")
    }

    private func setKept(_ ranges: [Range<Double>], undo: UndoManager?, name: String) {
        let previous = kept
        undo?.registerUndo(withTarget: self) { project in
            MainActor.assumeIsolated { project.setKept(previous, undo: undo, name: name) }
        }
        undo?.setActionName(name)
        kept = ranges
        retune()
    }

    /// Rebuilding waits for a short rest, so dragging a slider doesn't restart playback on every step.
    private func buildPreview() {
        previewTask?.cancel()
        guard let asset else { return }
        let cuts = cuts
        previewTask = Task {
            if previewCuts != nil { try? await Task.sleep(for: .milliseconds(150)) }
            guard !Task.isCancelled else { return }
            guard !cuts.segments.isEmpty, let preview = try? await cuts.preview(of: asset),
                !Task.isCancelled
            else {
                if !Task.isCancelled, showsCut { show(cut: false) }
                return
            }
            let position = now
            previewCuts = cuts
            cutPlayer.replaceCurrentItem(with: AVPlayerItem(asset: preview))
            if showsCut {
                seek(to: position)
                if isPlaying { cutPlayer.play() }
            } else {
                await cutPlayer.seek(to: cutTime(position), toleranceBefore: .zero, toleranceAfter: .zero)
            }
        }
    }

    // MARK: Export

    var canExport: Bool {
        if case .running = export { return false }
        return phase == .ready && !isAllSilent
    }

    /// Uses the settings of this moment; later changes don't affect a running export.
    func startExport() {
        guard canExport, let source = asset?.url else { return }
        let (cuts, speed, settings) = (cuts, speed, exportSettings)
        export = .running(0)
        exportTask = Task {
            do {
                let result = try await cuts.export(source, speed: speed, settings: settings) { progress in
                    Task { @MainActor in
                        if case .running = self.export { self.export = .running(progress) }
                    }
                }
                export = .done(result)
            } catch {
                export = Task.isCancelled ? .none : .failed(error.localizedDescription)
            }
        }
    }

    func cancelExport() { exportTask?.cancel() }

    func dismissExport() { export = .none }

    // MARK: Playback

    private func cutTime(_ time: Double) -> CMTime {
        CMTime(seconds: (previewCuts ?? cuts).position(of: time), preferredTimescale: 48_000)
    }

    func show(cut: Bool) {
        guard cut != showsCut, !cut || (previewCuts != nil && !isAllSilent) else { return }
        let position = now
        let wasPlaying = isPlaying
        player.pause()
        showsCut = cut
        seek(to: position)
        if wasPlaying { player.play() }
    }

    func togglePlay() {
        if isPlaying { pause() } else { play() }
    }

    private func play() {
        guard phase == .ready else { return }
        let atEnd = showsCut
            ? cuts.position(of: playhead) >= cuts.newDuration - 0.05
            : playhead >= cuts.duration - 0.05
        if atEnd { seek(to: 0) }
        isPlaying = true
        player.play()
    }

    func pause() {
        guard isPlaying else { return }
        playhead = now
        viewStart = windowStart(closed: showsCut ? 1 : 0)
        isPlaying = false
        player.pause()
    }

    func seek(to time: Double) {
        playhead = min(max(0, time), cuts.duration)
        seeks += 1
        let target = showsCut ? cutTime(playhead) : CMTime(seconds: playhead, preferredTimescale: 48_000)
        player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            Task { @MainActor in self?.seeks -= 1 }
        }
    }

    /// Moves to the start of the next or previous pause and brings it into view.
    func jump(forward: Bool) {
        let position = now
        // While playing back, "previous" shouldn't keep landing on the pause just reached.
        let slack = isPlaying ? 0.5 : 0.001
        let target = forward
            ? cuts.pauses.first { $0.range.lowerBound > position + 0.001 && isShown($0) }
            : cuts.pauses.last { $0.range.lowerBound < position - slack && isShown($0) }
        guard let target else { return }
        seek(to: target.range.lowerBound)
        reveal(target.range.lowerBound)
    }

    /// With the gaps closed, a cut pause has nowhere to be seen.
    func isShown(_ pause: Cuts.Pause) -> Bool { !showsCut || pause.removed == nil }

    /// The pause at the playhead, which Return keeps or cuts.
    var currentPause: Cuts.Pause? {
        let position = now
        return cuts.pauses.first { $0.range.contains(position + 0.0005) && isShown($0) }
    }

    // MARK: What the close-up shows

    /// The drawn position at the left edge of the close-up. It follows the playhead during playback.
    func windowStart(closed: Double) -> Double {
        let total = cuts.position(of: cuts.duration, closed: closed)
        var start = cuts.position(of: viewStart, closed: closed)
        if isPlaying {
            let playhead = cuts.position(of: now, closed: closed)
            if playhead < start || playhead > start + viewSpan * 2 { start = playhead - viewSpan * 0.1 }
            start = max(start, playhead - viewSpan * 0.75)
        }
        return min(max(0, start), max(0, total - viewSpan))
    }

    func scroll(toPosition position: Double) {
        let closed = showsCut ? 1.0 : 0.0
        let total = cuts.position(of: cuts.duration, closed: closed)
        viewStart = cuts.time(at: min(max(0, position), max(0, total - viewSpan)), closed: closed)
    }

    private func reveal(_ time: Double) {
        let closed = showsCut ? 1.0 : 0.0
        let position = cuts.position(of: time, closed: closed)
        let start = windowStart(closed: closed)
        if position < start + viewSpan * 0.05 || position > start + viewSpan * 0.9 {
            scroll(toPosition: position - viewSpan * 0.3)
        }
    }

    /// Zooms around the playhead when it is visible, otherwise around the middle.
    func zoom(to span: Double) {
        let closed = showsCut ? 1.0 : 0.0
        let start = windowStart(closed: closed)
        let playhead = cuts.position(of: now, closed: closed)
        let anchor = (start...(start + viewSpan)).contains(playhead) ? playhead : start + viewSpan / 2
        let fraction = (anchor - start) / viewSpan
        viewSpan = min(max(4, span), max(4, cuts.duration))
        scroll(toPosition: anchor - fraction * viewSpan)
    }

    func zoomIn() { zoom(to: viewSpan / 1.5) }
    func zoomOut() { zoom(to: viewSpan * 1.5) }
    func zoomToFit() { zoom(to: showsCut ? cuts.newDuration : cuts.duration) }
}
