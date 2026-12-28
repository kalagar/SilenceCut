import AVFoundation

extension Cuts {
    /// Writes the video with the cuts and speed applied as a new MP4, and returns it.
    /// Existing files are never replaced, and nothing is left behind if it fails or is cancelled.
    public func export(
        _ source: URL, speed: Double = 1, settings: ExportSettings = ExportSettings(),
        progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> URL {
        let asset = AVURLAsset(url: source, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        let composition = try await preview(of: asset)
        if speed != 1 {
            let length = composition.duration
            composition.scaleTimeRange(
                CMTimeRange(start: .zero, duration: length),
                toDuration: CMTimeMultiplyByFloat64(length, multiplier: 1 / speed))
        }
        let rate = try await asset.loadTracks(withMediaType: .video).first?.load(.nominalFrameRate) ?? 0

        // Finished files only: it is written to a temporary folder on the same disk, then moved.
        let destination = settings.folder ?? source.deletingLastPathComponent()
        let folder = try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: destination, create: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let partial = folder.appending(path: "export.mp4")

        if let rates = settings.rates {
            let video = try await Self.videoComposition(for: composition, speed: speed, frameRate: rate, standardColor: true)
            try await Self.write(
                composition, video: video, frameRate: rate, codec: settings.codec, rates: rates,
                to: partial, progress: progress)
        } else {
            let video = speed == 1 ? nil : try await Self.videoComposition(for: composition, speed: speed, frameRate: rate)
            try await Self.writeBest(composition, video: video, codec: settings.codec, to: partial, progress: progress)
        }
        try Task.checkCancellation()

        let result = Self.freeName(for: source, in: destination) { FileManager.default.fileExists(atPath: $0.path) }
        try FileManager.default.moveItem(at: partial, to: result)
        return result
    }

    private static func videoComposition(
        for composition: AVComposition, speed: Double, frameRate: Float, standardColor: Bool = false
    ) async throws -> AVVideoComposition {
        var video = try await AVVideoComposition.Configuration(for: composition)
        // It turns upright phone video the right way but leaves the frame sideways, cropping the picture.
        if let track = composition.tracks(withMediaType: .video).first {
            let shown = CGRect(origin: .zero, size: track.naturalSize).applying(track.preferredTransform)
            video.renderSize = CGSize(width: abs(shown.width), height: abs(shown.height))
        }
        // Without this, a 60 fps video at 2× would be saved at 120 fps.
        if speed != 1, frameRate > 0 {
            // Otherwise the sped-up track's own timing wins over `frameDuration`.
            video.sourceTrackIDForFrameTiming = kCMPersistentTrackID_Invalid
            video.frameDuration = CMTime(seconds: 1 / Double(frameRate), preferredTimescale: 120_000)
        }
        if standardColor {
            // Turns HDR into proper standard color instead of washing it out.
            video.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
            video.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
            video.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
        }
        return AVVideoComposition(configuration: video)
    }

    /// Apple's highest quality, with no set bitrate.
    private static func writeBest(
        _ composition: AVComposition, video: AVVideoComposition?, codec: ExportSettings.Codec, to url: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        let preset = codec == .hevc ? AVAssetExportPresetHEVCHighestQuality : AVAssetExportPresetHighestQuality
        guard let session = AVAssetExportSession(asset: composition, presetName: preset)
        else { throw CocoaError(.featureUnsupported) }
        // Keeps voices at their own pitch.
        session.audioTimePitchAlgorithm = .timeDomain
        session.videoComposition = video
        session.shouldOptimizeForNetworkUse = true

        let states = session.states(updateInterval: 0.2)
        let watcher = Task {
            for await state in states {
                if case .exporting(let done) = state { progress(done.fractionCompleted) }
            }
        }
        defer { watcher.cancel() }
        try await session.export(to: url, as: .mp4)
    }

    /// Encodes at the given bitrates, which export sessions can't do.
    private static func write(
        _ composition: AVComposition, video: AVVideoComposition, frameRate: Float, codec: ExportSettings.Codec,
        rates: ExportSettings.Rates, to url: URL, progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        let reader = try AVAssetReader(asset: composition)
        let writer = try AVAssetWriter(url: url, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        let length = composition.duration.seconds

        let pictures = AVAssetReaderVideoCompositionOutput(
            videoTracks: composition.tracks(withMediaType: .video),
            videoSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
            ])
        pictures.videoComposition = video
        pictures.alwaysCopiesSampleData = false
        var compression: [String: Any] = [
            AVVideoAverageBitRateKey: Int(rates.video * 1_000_000),
            AVVideoMaxKeyFrameIntervalDurationKey: 2,
        ]
        if frameRate > 0 { compression[AVVideoExpectedSourceFrameRateKey] = Int(frameRate.rounded()) }
        if codec == .h264 { compression[AVVideoProfileLevelKey] = AVVideoProfileLevelH264HighAutoLevel }
        let pictureInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: codec == .hevc ? AVVideoCodecType.hevc : .h264,
            // Encoders need even sizes.
            AVVideoWidthKey: Int(video.renderSize.width / 2) * 2,
            AVVideoHeightKey: Int(video.renderSize.height / 2) * 2,
            AVVideoCompressionPropertiesKey: compression,
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
            ],
        ])

        // Always stereo: AAC refuses the higher bitrates in mono.
        let sound = AVAssetReaderAudioMixOutput(
            audioTracks: composition.tracks(withMediaType: .audio),
            audioSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rates.sampleRate, AVNumberOfChannelsKey: 2,
            ])
        // Keeps voices at their own pitch.
        sound.audioTimePitchAlgorithm = .timeDomain
        let soundInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rates.sampleRate, AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: Int(rates.audio * 1000),
        ])

        for input in [pictureInput, soundInput] { input.expectsMediaDataInRealTime = false }
        let pictureSource = reader.outputProvider(for: pictures)
        let soundSource = reader.outputProvider(for: sound)
        let pictureTarget = writer.inputReceiver(for: pictureInput)
        let soundTarget = writer.inputReceiver(for: soundInput)

        do {
            try reader.start()
            try writer.start()
            writer.startSession(atSourceTime: .zero)
            let job = Job(reader: reader, writer: writer)
            // Side by side, because the writer interleaves the two and makes one wait for the other.
            async let picturesDone: Void = copy(pictureSource, to: pictureTarget, in: job) {
                progress(min(1, $0 / length))
            }
            async let soundDone: Void = copy(soundSource, to: soundTarget, in: job)
            _ = try await (picturesDone, soundDone)
            try Task.checkCancellation()
            // Changing speed leaves a little extra sound after the last picture.
            writer.endSession(atSourceTime: composition.duration)
            await writer.finishWriting()
            if writer.status != .completed { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        } catch {
            reader.cancelReading()
            if writer.status == .writing { writer.cancelWriting() }
            try Task.checkCancellation()
            throw error
        }
    }

    private typealias Samples = CMReadySampleBuffer<CMSampleBuffer.DynamicContent>

    /// Lets a cancel, which can come from any thread, stop the reader and writer.
    private final class Job: @unchecked Sendable {
        private let lock = NSLock()
        private let reader: AVAssetReader
        private let writer: AVAssetWriter

        init(reader: AVAssetReader, writer: AVAssetWriter) {
            self.reader = reader
            self.writer = writer
        }

        func stop() {
            lock.withLock {
                reader.cancelReading()
                if writer.status == .writing { writer.cancelWriting() }
            }
        }
    }

    private static func copy(
        _ source: sending AVAssetReaderOutput.Provider<Samples>,
        to target: sending AVAssetWriterInput.SampleBufferReceiver,
        in job: Job,
        progress: @Sendable (Double) -> Void = { _ in }
    ) async throws {
        do {
            // If either copy stops early the other would wait forever, so both are stopped.
            try await withTaskCancellationHandler {
                var last = -1.0
                while let samples = try await source.next() {
                    try Task.checkCancellation()
                    let time = samples.presentationTimeStamp.seconds
                    try await target.append(samples)
                    if time > last + 0.5 {
                        last = time
                        progress(time)
                    }
                }
            } onCancel: {
                job.stop()
            }
        } catch {
            job.stop()
            throw error
        }
        target.finish()
    }

    /// `talk-cut.mp4`, or `talk-cut 2.mp4` and so on if that is taken.
    static func freeName(for source: URL, in folder: URL, isTaken: (URL) -> Bool) -> URL {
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
