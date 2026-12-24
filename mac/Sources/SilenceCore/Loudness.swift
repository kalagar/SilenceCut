import AVFoundation
import Accelerate

public enum VideoError: LocalizedError {
    case unsupported(String)
    case noAudio
    case noVideo

    public var errorDescription: String? {
        switch self {
        case .unsupported(let name): "SilenceCut can’t open “\(name)”. It opens MP4, MOV and M4V videos."
        case .noAudio: "This video has no sound, so there are no pauses to find."
        case .noVideo: "This file has no picture. SilenceCut opens MP4, MOV and M4V videos."
        }
    }
}

/// The loudest sample in each millisecond or so of a video's sound. Reading the file
/// is slow and happens once; every slider change is answered from this.
public struct Loudness: Sendable {
    /// Seconds covered by one peak.
    public let step: Double
    /// Linear amplitude, 1 = full scale.
    public let peaks: [Float]
    /// Length of the whole video, which can outlast its sound.
    public let duration: Double

    public init(step: Double, peaks: [Float], duration: Double) {
        self.step = step
        self.peaks = peaks
        self.duration = duration
    }

    public static func read(
        _ asset: AVURLAsset, progress: @Sendable (Double) -> Void = { _ in }
    ) async throws -> Loudness {
        let name = asset.url.lastPathComponent
        guard let tracks = try? await asset.load(.tracks), !tracks.isEmpty else {
            throw VideoError.unsupported(name)
        }
        guard tracks.contains(where: { $0.mediaType == .video }) else { throw VideoError.noVideo }
        guard let track = tracks.first(where: { $0.mediaType == .audio }) else { throw VideoError.noAudio }

        let duration = try await asset.load(.duration).seconds
        guard duration.isFinite, duration > 0 else { throw VideoError.unsupported(name) }
        guard let format = try await track.load(.formatDescriptions).first,
            let description = format.audioStreamBasicDescription, description.mSampleRate > 0
        else { throw VideoError.noAudio }
        let rate = description.mSampleRate

        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false,
            AVSampleRateKey: rate,
        ])
        output.alwaysCopiesSampleData = false
        reader.add(output)
        guard reader.startReading() else { throw reader.error ?? VideoError.unsupported(name) }

        let framesPerPeak = max(1, Int((rate / 1000).rounded()))
        let step = Double(framesPerPeak) / rate
        var peaks = [Float](repeating: 0, count: Int((duration / step).rounded(.up)))
        var lastReport = 0.0

        while let buffer = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            guard let block = CMSampleBufferGetDataBuffer(buffer) else { continue }
            let frames = CMSampleBufferGetNumSamples(buffer)
            guard frames > 0 else { continue }
            let time = CMSampleBufferGetPresentationTimeStamp(buffer).seconds
            // Placing each buffer by its own time keeps late-starting sound in line with the picture.
            var frame = Int((time * rate).rounded())
            let channels = CMBlockBufferGetDataLength(block) / MemoryLayout<Float>.size / frames

            try block.withContiguousStorage { raw in
                let samples = raw.bindMemory(to: Float.self)
                var index = 0
                while index < frames {
                    // Sound before the video starts isn't part of it.
                    if frame < 0 {
                        let skipped = min(-frame, frames - index)
                        frame += skipped
                        index += skipped
                        continue
                    }
                    let slot = frame / framesPerPeak
                    let count = min(framesPerPeak - frame % framesPerPeak, frames - index)
                    if slot < peaks.count, let base = samples.baseAddress {
                        var peak: Float = 0
                        vDSP_maxmgv(base + index * channels, 1, &peak, vDSP_Length(count * channels))
                        peaks[slot] = max(peaks[slot], peak)
                    }
                    frame += count
                    index += count
                }
            }
            if time / duration > lastReport + 0.01 {
                lastReport = time / duration
                progress(min(1, lastReport))
            }
        }
        if reader.status == .failed { throw reader.error ?? VideoError.unsupported(name) }
        return Loudness(step: step, peaks: peaks, duration: duration)
    }

    /// The loudest sample between two times.
    public func peak(from start: Double, to end: Double) -> Float {
        let first = max(0, Int(start / step))
        let last = min(peaks.count, max(first + 1, Int((end / step).rounded(.up))))
        guard first < last else { return 0 }
        return peaks.withUnsafeBufferPointer { vDSP.maximum($0[first..<last]) }
    }

    /// Stretches quieter than `decibels` that last at least `minimum` seconds.
    public func pauses(below decibels: Double, lasting minimum: Double) -> [Range<Double>] {
        let threshold = Float(pow(10, decibels / 20))
        // Rounded so that floating point can't make an exact fit fail.
        let needed = max(1, Int((minimum / step - 1e-6).rounded(.up)))
        var found: [Range<Double>] = []
        peaks.withUnsafeBufferPointer { peaks in
            var start = -1
            for index in 0...peaks.count {
                let quiet = index < peaks.count && peaks[index] < threshold
                if quiet {
                    if start < 0 { start = index }
                } else if start >= 0 {
                    if index - start >= needed {
                        let end = index == peaks.count ? duration : Double(index) * step
                        found.append(Double(start) * step..<max(end, Double(start) * step))
                    }
                    start = -1
                }
            }
        }
        return found
    }
}

extension CMBlockBuffer {
    fileprivate func withContiguousStorage(_ body: (UnsafeRawBufferPointer) throws -> Void) throws {
        var block = self
        if !CMBlockBufferIsRangeContiguous(self, atOffset: 0, length: 0) {
            var copy: CMBlockBuffer?
            CMBlockBufferCreateContiguous(
                allocator: nil, sourceBuffer: self, blockAllocator: nil, customBlockSource: nil,
                offsetToData: 0, dataLength: 0, flags: 0, blockBufferOut: &copy)
            if let copy { block = copy }
        }
        var length = 0
        var pointer: UnsafeMutablePointer<CChar>?
        let status = CMBlockBufferGetDataPointer(
            block, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: &length, dataPointerOut: &pointer)
        guard status == noErr, let pointer else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        try body(UnsafeRawBufferPointer(start: pointer, count: length))
    }
}
