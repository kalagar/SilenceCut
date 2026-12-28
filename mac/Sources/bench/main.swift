// Answers the plan's "Test first" questions for one video, without the app's window.
// usage: bench pauses|speed|play VIDEO [seconds]
//        bench export VIDEO [speed] [platform] [quality] [h264|hevc]
import AVFoundation
import SilenceCore

func milliseconds(_ work: () -> Void) -> Double {
    let clock = ContinuousClock()
    let time = clock.measure(work)
    return Double(time.components.attoseconds) / 1e15 + Double(time.components.seconds) * 1000
}

let arguments = CommandLine.arguments
guard arguments.count > 2 else { fatalError("usage: bench pauses|speed|play|export VIDEO [seconds|speed]") }
let asset = AVURLAsset(url: URL(fileURLWithPath: arguments[2]))
let started = ContinuousClock.now
let loudness = try await Loudness.read(asset)
let readTime = ContinuousClock.now - started
let pauses = loudness.pauses(below: -30, lasting: 0.5)
let cuts = Cuts(duration: loudness.duration, pauses: pauses)

switch arguments[1] {
case "pauses":
    for pause in pauses { print(pause.lowerBound, pause.upperBound) }

case "speed":
    print("read \(Int(loudness.duration)) s of sound in \(readTime)")
    var slowest = 0.0
    for level in stride(from: -50.0, through: -10, by: 1) {
        slowest = max(slowest, milliseconds {
            _ = Cuts(duration: loudness.duration, pauses: loudness.pauses(below: level, lasting: 0.5))
        })
    }
    print("slowest slider step: \(slowest) ms, \(pauses.count) pauses at -30 dB")
    let build = ContinuousClock.now
    _ = try await cuts.preview(of: asset)
    print("preview built in \(ContinuousClock.now - build)")

case "play":
    // Plays the cut preview in real time and checks which frames were ready when due.
    let seconds = arguments.count > 3 ? Double(arguments[3])! : 20
    let item = AVPlayerItem(asset: try await cuts.preview(of: asset))
    let output = AVPlayerItemVideoOutput(pixelBufferAttributes: nil)
    item.add(output)
    let player = AVPlayer(playerItem: item)
    player.isMuted = true
    while item.status != .readyToPlay { try await Task.sleep(for: .milliseconds(10)) }
    player.play()
    while player.timeControlStatus != .playing { try await Task.sleep(for: .milliseconds(1)) }
    let begin = ContinuousClock.now
    let origin = item.currentTime().seconds
    var last = ContinuousClock.now
    var frames = 0
    var gaps: [Double] = []
    while ContinuousClock.now - begin < .seconds(seconds) {
        let time = item.currentTime()
        if output.hasNewPixelBuffer(forItemTime: time),
            output.copyPixelBuffer(forItemTime: time, itemTimeForDisplay: nil) != nil {
            let now = ContinuousClock.now
            gaps.append(Double((now - last).components.attoseconds) / 1e15 + Double((now - last).components.seconds) * 1000)
            last = now
            frames += 1
        }
        try await Task.sleep(for: .milliseconds(2))
    }
    let played = item.currentTime().seconds - origin
    let passed = cuts.removed.enumerated().filter { cuts.position(of: $1.lowerBound) < origin + played }.count
    gaps.sort()
    print("played \(played) s in \(seconds) s across \(passed) cuts, \(frames) frames")
    print("time between frames: median \(gaps[gaps.count / 2]) ms, 99% \(gaps[gaps.count * 99 / 100]) ms, longest \(gaps.last!) ms")

case "export":
    let speed = arguments.count > 3 ? Double(arguments[3])! : 1
    var settings = ExportSettings()
    if arguments.count > 4 { settings.target = .init(rawValue: arguments[4])! }
    if arguments.count > 5 { settings.quality = .init(rawValue: arguments[5])! }
    if arguments.count > 6 { settings.codec = .init(rawValue: arguments[6])! }
    let result = try await cuts.export(asset.url, speed: speed, settings: settings)
    print("expected \(cuts.newDuration / speed) s: \(result.path)")

default: fatalError("unknown mode \(arguments[1])")
}
