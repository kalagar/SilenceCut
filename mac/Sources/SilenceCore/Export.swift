import AVFoundation

extension Cuts {
    /// Writes the video with the cuts and speed applied as a new MP4 beside `source`, and returns it.
    /// Existing files are never replaced, and nothing is left behind if it fails or is cancelled.
    public func export(
        _ source: URL, speed: Double = 1, progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> URL {
        let asset = AVURLAsset(url: source, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        let composition = try await preview(of: asset)
        // ponytail: Apple's best H.264 preset; platform bitrates need an AVAssetWriter.
        guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality)
        else { throw CocoaError(.featureUnsupported) }

        if speed != 1 {
            let length = composition.duration
            composition.scaleTimeRange(
                CMTimeRange(start: .zero, duration: length),
                toDuration: CMTimeMultiplyByFloat64(length, multiplier: 1 / speed))
            // Keeps voices at their own pitch.
            session.audioTimePitchAlgorithm = .timeDomain
            // Without this, a 60 fps video at 2× would be saved at 120 fps.
            let rate = try await asset.loadTracks(withMediaType: .video).first?.load(.nominalFrameRate) ?? 0
            var video = try await AVVideoComposition.Configuration(for: composition)
            if rate > 0 {
                // Otherwise the sped-up track's own timing wins over `frameDuration`.
                video.sourceTrackIDForFrameTiming = kCMPersistentTrackID_Invalid
                video.frameDuration = CMTime(seconds: 1 / Double(rate), preferredTimescale: 120_000)
            }
            session.videoComposition = AVVideoComposition(configuration: video)
        }
        session.shouldOptimizeForNetworkUse = true

        // Finished files only: it is written to a temporary folder on the same disk, then moved.
        let folder = try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: source, create: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let partial = folder.appending(path: "export.mp4")

        let states = session.states(updateInterval: 0.2)
        let watcher = Task {
            for await state in states {
                if case .exporting(let done) = state { progress(done.fractionCompleted) }
            }
        }
        defer { watcher.cancel() }
        try await session.export(to: partial, as: .mp4)
        try Task.checkCancellation()

        let result = Self.freeName(for: source) { FileManager.default.fileExists(atPath: $0.path) }
        try FileManager.default.moveItem(at: partial, to: result)
        return result
    }

    /// `talk-cut.mp4`, or `talk-cut 2.mp4` and so on if that is taken.
    static func freeName(for source: URL, isTaken: (URL) -> Bool) -> URL {
        let folder = source.deletingLastPathComponent()
        let name = source.deletingPathExtension().lastPathComponent + "-cut"
        var result = folder.appending(path: name + ".mp4")
        var number = 2
        while isTaken(result) {
            result = folder.appending(path: "\(name) \(number).mp4")
            number += 1
        }
        return result
    }
}
