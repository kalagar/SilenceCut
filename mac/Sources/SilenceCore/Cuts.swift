import AVFoundation

/// What is removed from a video, and where every moment lands once it is.
public struct Cuts: Sendable, Equatable {
    public struct Pause: Sendable, Equatable, Identifiable {
        /// The whole detected pause.
        public let range: Range<Double>
        public let isKept: Bool
        /// The part that is cut, if any. A kept pause loses nothing, nor does one the margins use up.
        public let removed: Range<Double>?
        public var id: Double { range.lowerBound }
    }

    public let duration: Double
    public let pauses: [Pause]
    /// The parts that are cut, in order.
    public let removed: [Range<Double>]
    /// `before[i]` is the time removed by the cuts ahead of cut `i`.
    private let before: [Double]
    public let removedTime: Double

    /// `kept` holds the pauses the user chose to keep. They survive a change of settings:
    /// any pause that overlaps one of them stays. `margin` is how many seconds of a pause
    /// are left at each side of its cut.
    public init(duration: Double, pauses: [Range<Double>], kept: [Range<Double>] = [], margin: Double = 0) {
        self.duration = duration
        self.pauses = pauses.map { pause in
            let isKept = kept.contains { $0.overlaps(pause) }
            // No speech touches the start or end of the video, so no margin is needed there.
            let start = pause.lowerBound <= 0 ? pause.lowerBound : pause.lowerBound + margin
            let end = pause.upperBound >= duration ? pause.upperBound : pause.upperBound - margin
            // The tiny allowance stops floating point from leaving a sliver of a used-up pause.
            return Pause(range: pause, isKept: isKept, removed: isKept || end - start < 1e-6 ? nil : start..<end)
        }
        removed = self.pauses.compactMap(\.removed)
        var total = 0.0
        before = removed.map { cut in
            defer { total += cut.upperBound - cut.lowerBound }
            return total
        }
        removedTime = total
    }

    public var newDuration: Double { max(0, duration - removedTime) }

    /// The parts that stay, in order.
    public var segments: [Range<Double>] {
        var result: [Range<Double>] = []
        var position = 0.0
        for cut in removed {
            if cut.lowerBound > position { result.append(position..<cut.lowerBound) }
            position = cut.upperBound
        }
        if position < duration { result.append(position..<duration) }
        return result
    }

    /// Number of ranges in `removed` that start at or before `time`.
    private func cutsStarted(by time: Double) -> Int {
        var low = 0
        var high = removed.count
        while low < high {
            let middle = (low + high) / 2
            if removed[middle].lowerBound <= time { low = middle + 1 } else { high = middle }
        }
        return low
    }

    /// Whether `time` falls inside a cut.
    public func removes(_ time: Double) -> Bool {
        let started = cutsStarted(by: time)
        return started > 0 && time < removed[started - 1].upperBound
    }

    /// Where a moment is drawn. `closed` runs from 0, with every gap open, to 1, with all closed.
    public func position(of time: Double, closed: Double = 1) -> Double {
        let started = cutsStarted(by: time)
        guard started > 0 else { return time }
        let cut = removed[started - 1]
        let gone = before[started - 1] + min(time, cut.upperBound) - cut.lowerBound
        return time - gone * closed
    }

    /// The moment drawn at `position`: the reverse of `position(of:closed:)`.
    public func time(at position: Double, closed: Double = 1) -> Double {
        var low = 0
        var high = removed.count
        while low < high {
            let middle = (low + high) / 2
            if removed[middle].lowerBound - before[middle] * closed <= position {
                low = middle + 1
            } else {
                high = middle
            }
        }
        guard low > 0 else { return position }
        let cut = removed[low - 1]
        let start = cut.lowerBound - before[low - 1] * closed
        let shown = (cut.upperBound - cut.lowerBound) * (1 - closed)
        // Inside a gap that is only partly closed, time runs faster than position.
        if position - start < shown { return cut.lowerBound + (position - start) / (1 - closed) }
        return cut.upperBound + (position - start - shown)
    }

    /// The video with the cuts applied, ready to play. Nothing is written to disk.
    public func preview(of asset: AVURLAsset) async throws -> AVMutableComposition {
        let composition = AVMutableComposition()
        let tracks = try await asset.load(.tracks)
        let scale: CMTimeScale = 48_000
        for type in [AVMediaType.video, .audio] {
            guard let source = tracks.first(where: { $0.mediaType == type }),
                let target = composition.addMutableTrack(
                    withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid)
            else { continue }
            if type == .video { target.preferredTransform = try await source.load(.preferredTransform) }
            let available = try await source.load(.timeRange)
            var position = CMTime.zero
            for segment in segments {
                let wanted = CMTimeRange(
                    start: CMTime(seconds: segment.lowerBound, preferredTimescale: scale),
                    end: CMTime(seconds: segment.upperBound, preferredTimescale: scale))
                // One track can be shorter than the other; the gap keeps them in sync.
                let range = wanted.intersection(available)
                if range.duration > .zero {
                    try target.insertTimeRange(range, of: source, at: position + (range.start - wanted.start))
                }
                position = position + wanted.duration
            }
        }
        return composition
    }
}
