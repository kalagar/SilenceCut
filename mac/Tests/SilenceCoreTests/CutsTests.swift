import Foundation
import Testing

@testable import SilenceCore

/// 10 s with pauses at 2–3 s and 5–7 s.
private let cuts = Cuts(duration: 10, pauses: [2..<3, 5..<7])

@Test func measuresWhatStays() {
    #expect(cuts.newDuration == 7)
    #expect(cuts.segments == [0..<2, 3..<5, 7..<10])
    #expect(cuts.removes(2.5) && !cuts.removes(3) && !cuts.removes(1))
}

@Test func mapsTimesBothWays() {
    #expect(cuts.position(of: 1) == 1)
    #expect(cuts.position(of: 2.5) == 2)
    #expect(cuts.position(of: 4) == 3)
    #expect(cuts.position(of: 10) == 7)
    for closed in [0, 0.3, 0.9] {
        for time in stride(from: 0.0, through: 10, by: 0.25) {
            #expect(abs(cuts.time(at: cuts.position(of: time, closed: closed), closed: closed) - time) < 1e-9)
        }
    }
    #expect(cuts.time(at: 3) == 4)
    #expect(cuts.time(at: 7) == 10)
}

@Test func keptPausesSurviveNewSettings() {
    let retuned = Cuts(duration: 10, pauses: [1.8..<3.1, 5..<7], kept: [2..<3])
    #expect(retuned.pauses.map(\.isKept) == [true, false])
    #expect(retuned.newDuration == 8)
}

@Test func marginLeavesSoundAroundCuts() {
    let roomy = Cuts(duration: 10, pauses: [2..<3, 5..<7], margin: 0.25)
    #expect(roomy.removed == [2.25..<2.75, 5.25..<6.75])
    #expect(roomy.removedTime == 2 && roomy.newDuration == 8)
    #expect(roomy.segments == [0..<2.25, 2.75..<5.25, 6.75..<10])
    #expect(!roomy.removes(2.1) && roomy.removes(2.5) && !roomy.removes(2.9))
    #expect(roomy.position(of: 4) == 3.5 && roomy.time(at: 3.5) == 4)
    #expect(roomy.pauses.map(\.range) == [2..<3, 5..<7])
    #expect(Cuts(duration: 10, pauses: [2..<3, 5..<7], margin: 0) == cuts)
    #expect(cuts.removed == [2..<3, 5..<7])
}

@Test func marginCanUseUpAPause() {
    // 1.1..<1.3 is a hair longer than two margins in floating point; that isn't a cut.
    let short = Cuts(duration: 10, pauses: [1.1..<1.3, 4..<4.15, 5..<7], margin: 0.1)
    #expect(short.removed == [5.1..<6.9])
    #expect(short.pauses.map { $0.removed == nil } == [true, true, false])
    #expect(short.pauses.allSatisfy { !$0.isKept })
}

@Test func noMarginAtTheEndsOfTheVideo() {
    let ends = Cuts(duration: 10, pauses: [0..<1, 9..<10], margin: 0.25)
    #expect(ends.removed == [0..<0.75, 9.25..<10])
    #expect(Cuts(duration: 5, pauses: [0..<5], margin: 0.5).segments.isEmpty)
}

@Test func keptPausesSurviveMarginChanges() {
    // Kept while the margins used it up, and still kept once they are gone.
    for margin in [0, 0.1, 0.5] {
        let retuned = Cuts(duration: 10, pauses: [2..<3, 5..<7], kept: [2..<3], margin: margin)
        #expect(retuned.pauses.map(\.isKept) == [true, false])
        #expect(retuned.removed == [5 + margin..<7 - margin])
    }
}

@Test func findsPausesInLoudness() {
    // 1 s loud, 0.5 s quiet, 0.2 s loud, 0.3 s quiet to the end; the video runs on to 2.1 s.
    let peaks = [(100, 0.5), (50, 0.01), (20, 0.5), (30, 0.01)].flatMap { Array(repeating: Float($1), count: $0) }
    let loudness = Loudness(step: 0.01, peaks: peaks, duration: 2.1)
    #expect(loudness.pauses(below: -30, lasting: 0.5) == [1.0..<1.5])
    #expect(loudness.pauses(below: -30, lasting: 0.3).last?.upperBound == 2.1)
    #expect(loudness.pauses(below: -50, lasting: 0.1).isEmpty)
}

@Test func handlesSilentAndUncutVideos() {
    let silent = Cuts(duration: 5, pauses: [0..<5])
    #expect(silent.segments.isEmpty && silent.newDuration == 0)
    #expect(Cuts(duration: 5, pauses: []).segments == [0..<5])
}

@Test func exportNamesNeverCollide() {
    let source = URL(fileURLWithPath: "/videos/talk.one.mov")
    let folder = URL(fileURLWithPath: "/exports")
    var taken: Set<String> = []
    for expected in ["talk.one-cut.mp4", "talk.one-cut 2.mp4", "talk.one-cut 3.mp4"] {
        let name = Cuts.freeName(for: source, in: folder) { taken.contains($0.path) }.path
        #expect(name == "/exports/" + expected)
        taken.insert(name)
    }
}

@Test func exportSettingsPickBitrates() throws {
    var settings = ExportSettings()
    #expect(settings.rates == nil && settings.estimatedBytes(seconds: 60) == nil)
    settings.target = .youtube
    #expect(settings.rates == .init(video: 8, audio: 192, sampleRate: 48_000))
    #expect(settings.estimatedBytes(seconds: 10) == 10_240_000)
    settings.quality = .ultra
    #expect(settings.rates?.video == 35)
    settings.target = .custom
    settings.customVideo = 9999
    #expect(settings.rates?.video == 200)
    #expect(try JSONDecoder().decode(ExportSettings.self, from: JSONEncoder().encode(settings)) == settings)
}
