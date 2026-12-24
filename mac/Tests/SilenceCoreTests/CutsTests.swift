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
