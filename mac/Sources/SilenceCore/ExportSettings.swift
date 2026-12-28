import Foundation

/// How an exported video is encoded and where it is saved.
public struct ExportSettings: Codable, Equatable, Sendable {
    public enum Target: String, Codable, CaseIterable, Sendable {
        /// Apple's highest quality, whatever the size.
        case best
        case youtube, instagram, tiktok, facebook, x, linkedin
        /// The user's own bitrate.
        case custom

        public var name: String {
            switch self {
            case .best: "Best Quality"
            case .youtube: "YouTube"
            case .instagram: "Instagram"
            case .tiktok: "TikTok"
            case .facebook: "Facebook"
            case .x: "X"
            case .linkedin: "LinkedIn"
            case .custom: "Custom"
            }
        }

        public var isPlatform: Bool { self != .best && self != .custom }
    }

    public enum Quality: String, Codable, CaseIterable, Sendable {
        case low, medium, high, ultra
        public var name: String { rawValue.capitalized }
    }

    public enum Codec: String, Codable, CaseIterable, Sendable {
        case h264, hevc
        public var name: String { self == .h264 ? "H.264" : "HEVC (H.265)" }
    }

    public struct Rates: Equatable, Sendable {
        /// Megabits per second.
        public let video: Double
        /// Kilobits per second.
        public let audio: Double
        public let sampleRate: Double
    }

    public static let customRange = 0.5...200.0

    public var target = Target.best
    public var quality = Quality.medium
    public var codec = Codec.h264
    /// Megabits per second, for `custom`.
    public var customVideo = 8.0
    /// Nil saves next to the original.
    public var folder: URL?

    public init() {}

    /// Nil when there is no set bitrate to aim for.
    public var rates: Rates? {
        let table: [(Double, Double, Double)]
        switch target {
        case .best: return nil
        case .custom:
            let video = min(max(Self.customRange.lowerBound, customVideo), Self.customRange.upperBound)
            return Rates(video: video, audio: 192, sampleRate: 48_000)
        case .youtube: table = [(2, 128, 44_100), (8, 192, 48_000), (16, 256, 48_000), (35, 320, 48_000)]
        case .instagram: table = [(1, 128, 44_100), (3, 128, 44_100), (5, 192, 48_000), (8, 256, 48_000)]
        case .tiktok: table = [(1.5, 128, 44_100), (3, 128, 48_000), (5, 192, 48_000), (8, 256, 48_000)]
        case .facebook: table = [(1, 128, 44_100), (2, 128, 48_000), (4, 192, 48_000), (8, 256, 48_000)]
        case .x: table = [(1, 128, 44_100), (2, 128, 48_000), (4, 192, 48_000), (6, 256, 48_000)]
        case .linkedin: table = [(1.5, 128, 44_100), (3, 192, 48_000), (6, 256, 48_000), (12, 320, 48_000)]
        }
        let (video, audio, sampleRate) = table[Quality.allCases.firstIndex(of: quality)!]
        return Rates(video: video, audio: audio, sampleRate: sampleRate)
    }

    /// Roughly how big the file will be, or nil when that can't be known beforehand.
    public func estimatedBytes(seconds: Double) -> Int64? {
        rates.map { Int64(($0.video * 1_000_000 + $0.audio * 1000) * seconds / 8) }
    }
}
