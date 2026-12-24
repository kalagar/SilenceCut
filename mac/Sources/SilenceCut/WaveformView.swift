import SilenceCore
import SwiftUI

/// Obsidian Gold. The design system is dark only, so the light values are derived from it.
extension Color {
    /// The waveform, sliders and outlines. Bright gold is too faint on white, so light uses a deeper one.
    static let accent = adaptive(light: 0x966800, dark: 0xF8CE5C)
    /// Fill for main buttons in both appearances, always with `onGold` on top.
    static let gold = adaptive(light: 0xF8CE5C, dark: 0xF8CE5C)
    static let onGold = adaptive(light: 0x0B0C10, dark: 0x0B0C10)
    static let ink = adaptive(light: 0x0B0C10, dark: 0xF4F5F8)
    static let supporting = adaptive(light: 0x404658, dark: 0xA8B0C2)
    static let canvas = adaptive(light: 0xF4F5F8, dark: 0x0B0C10)
    static let canvasGlow = adaptive(light: 0xFFFFFF, dark: 0x161A26)
    static let raised = adaptive(light: 0xFFFFFF, dark: 0x161922)

    private static func adaptive(light: Int, dark: Int) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(
                srgbRed: Double(hex >> 16) / 255, green: Double(hex >> 8 & 0xFF) / 255,
                blue: Double(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

/// Bar height for a loudness, 0...1. The curve gives speech more room than background noise.
private enum Scale {
    static let floor = -60.0
    static func height(_ decibels: Double) -> Double {
        pow(min(1, max(0, (decibels - floor) / -floor)), 2)
    }
    static func decibels(_ height: Double) -> Double {
        floor - floor * min(1, max(0, height)).squareRoot()
    }
    static func height(peak: Float) -> Double {
        height(20 * log10(Double(max(peak, 1e-6))))
    }
}

/// The close-up: about 30 seconds of sound, the silence line, and every pause.
struct WaveformView: View {
    let project: Project
    @Environment(\.undoManager) private var undo
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hover: CGPoint?
    @State private var drag: DragKind?
    @State private var spanBeforePinch: Double?

    private enum DragKind { case line, scrub, click }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            TimelineView(.animation(paused: !project.isPlaying)) { _ in
                WaveformCanvas(
                    closed: project.showsCut ? 1 : 0, project: project, now: project.now,
                    hovered: hover.flatMap { pause(at: $0, in: size) }?.id,
                    lineIsActive: drag == .line || hover.map { nearLine($0, in: size) } == true)
            }
            .animation(reduceMotion ? nil : .smooth(duration: 0.55), value: project.showsCut)
            .contentShape(.rect)
            .onContinuousHover { phase in
                if case .active(let point) = phase { hover = point } else { hover = nil }
            }
            .pointerStyle(pointer(in: size))
            .gesture(dragGesture(in: size))
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        let span = spanBeforePinch ?? project.viewSpan
                        spanBeforePinch = span
                        project.zoom(to: span / value.magnification)
                    }
                    .onEnded { _ in spanBeforePinch = nil })
            .background(ScrollReader { delta in
                guard !project.isPlaying else { return }
                let closed = project.showsCut ? 1.0 : 0.0
                project.scroll(
                    toPosition: project.windowStart(closed: closed)
                        - delta / size.width * project.viewSpan)
            })
        }
        .accessibilityElement()
        .accessibilityLabel("Waveform")
        .accessibilityValue(
            "\(project.cuts.removed.count) cuts. "
                + (project.currentPause.map {
                    $0.isKept ? "At a kept pause." : $0.removed == nil ? "At a pause too short to cut." : "At a cut pause."
                } ?? ""))
        .accessibilityHint("Left and right arrows move between pauses. Return keeps or cuts the pause.")
    }

    private func time(at point: CGPoint, in size: CGSize) -> Double {
        let closed = project.showsCut ? 1.0 : 0.0
        let position = project.windowStart(closed: closed) + point.x / size.width * project.viewSpan
        return min(max(0, project.cuts.time(at: position, closed: closed)), project.cuts.duration)
    }

    private func pause(at point: CGPoint, in size: CGSize) -> Cuts.Pause? {
        guard !nearLine(point, in: size) else { return nil }
        let time = time(at: point, in: size)
        return project.cuts.pauses.first { $0.range.contains(time) && project.isShown($0) }
    }

    private func nearLine(_ point: CGPoint, in size: CGSize) -> Bool {
        abs(point.y - size.height * (1 - Scale.height(project.level))) < 7
    }

    private func pointer(in size: CGSize) -> PointerStyle? {
        guard let hover else { return nil }
        if drag == .line || nearLine(hover, in: size) { return .rowResize }
        return pause(at: hover, in: size) == nil ? nil : .link
    }

    private func dragGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if drag == nil { drag = nearLine(value.startLocation, in: size) ? .line : .click }
                if drag == .click, abs(value.translation.width) > 3 { drag = .scrub }
                switch drag {
                case .line:
                    let level = Scale.decibels(1 - value.location.y / size.height)
                    project.level = min(max(Project.levels.lowerBound, level.rounded()), Project.levels.upperBound)
                case .scrub: project.seek(to: time(at: value.location, in: size))
                default: break
                }
            }
            .onEnded { value in
                if drag == .click {
                    if let pause = pause(at: value.location, in: size) {
                        project.toggle(pause, undo: undo)
                    } else {
                        project.seek(to: time(at: value.location, in: size))
                    }
                }
                drag = nil
            }
    }
}

@Animatable
private struct WaveformCanvas: View {
    /// 0 shows every gap; 1 has closed them all. Switching to Cut animates between the two.
    var closed: Double
    @AnimatableIgnored let project: Project
    /// Passed in because a change of input is what makes SwiftUI redraw during playback.
    @AnimatableIgnored let now: Double
    @AnimatableIgnored let hovered: Double?
    @AnimatableIgnored let lineIsActive: Bool

    var body: some View {
        // Read here, not in the drawing closure, so SwiftUI knows when to redraw.
        let cuts = project.cuts
        let loudness = project.loudness
        let start = project.windowStart(closed: closed)
        let span = project.viewSpan
        let level = project.level

        Canvas { context, size in
            guard let loudness else { return }
            let scale = size.width / span
            func x(_ time: Double) -> Double { (cuts.position(of: time, closed: closed) - start) * scale }
            let firstTime = cuts.time(at: start, closed: closed)
            let lastTime = min(cuts.duration, cuts.time(at: start + span, closed: closed))
            let visible = cuts.pauses.filter { $0.range.upperBound > firstTime && $0.range.lowerBound < lastTime }
            let open = 1 - closed

            for pause in visible {
                guard let removed = pause.removed else { continue }
                let left = x(removed.lowerBound)
                let width = x(removed.upperBound) - left
                if open > 0 {
                    context.fill(
                        Path(roundedRect: CGRect(x: left, y: 0, width: width, height: size.height), cornerRadius: min(5, width / 2)),
                        with: .color(.ink.opacity((pause.id == hovered ? 0.13 : 0.07) * open)))
                }
                if closed > 0 {
                    context.fill(
                        Path(CGRect(x: left - 0.5, y: 0, width: 1, height: size.height)),
                        with: .color(.ink.opacity(0.16 * closed)))
                }
            }

            // Bars sit on a fixed grid in the original video, so they never shimmer while scrolling.
            let pitch = 5.0
            let step = pitch / scale
            var speech = Path()
            var quiet = Path()
            for index in Int(firstTime / step)...max(Int(firstTime / step), Int(lastTime / step)) {
                let middle = (Double(index) + 0.5) * step
                guard middle < cuts.duration else { break }
                let removed = cuts.removes(middle)
                if removed && open == 0 { continue }
                var from = Double(index) * step
                var to = from + step
                // A bar on the edge of a pause or cut must not borrow height from the sound beside it.
                if let pause = visible.first(where: { $0.range.contains(middle) }) {
                    let part = removed ? pause.removed ?? pause.range : pause.range
                    from = max(from, part.lowerBound)
                    to = min(to, part.upperBound)
                }
                let height = max(3, Scale.height(peak: loudness.peak(from: from, to: to)) * size.height)
                let bar = CGRect(x: x(middle) - 1.5, y: size.height - height, width: 3, height: height)
                if removed {
                    quiet.addRoundedRect(in: bar, cornerSize: CGSize(width: 1.5, height: 1.5))
                } else {
                    speech.addRoundedRect(in: bar, cornerSize: CGSize(width: 1.5, height: 1.5))
                }
            }
            context.fill(quiet, with: .color(.ink.opacity(0.28 * open)))
            context.fill(speech, with: .color(.accent))

            for pause in visible where pause.isKept {
                let left = x(pause.range.lowerBound)
                let frame = CGRect(x: left, y: 0.75, width: x(pause.range.upperBound) - left, height: size.height - 1.5)
                context.stroke(
                    Path(roundedRect: frame, cornerRadius: min(5, frame.width / 2)),
                    with: .color(.accent), lineWidth: pause.id == hovered ? 2.5 : 1.5)
                let label = context.resolve(Text("Kept").font(.caption.weight(.medium)).foregroundStyle(Color.accent))
                if label.measure(in: size).width + 8 < frame.width {
                    context.draw(label, at: CGPoint(x: frame.midX, y: 14))
                }
            }

            let lineY = size.height * (1 - Scale.height(level))
            var line = Path()
            line.move(to: CGPoint(x: 0, y: lineY))
            line.addLine(to: CGPoint(x: size.width, y: lineY))
            context.stroke(
                line, with: .color(.ink.opacity(lineIsActive ? 0.9 : 0.55)),
                style: StrokeStyle(lineWidth: lineIsActive ? 1.5 : 1, dash: [4, 3]))
            let label = context.resolve(
                Text("\(level, format: .number.precision(.fractionLength(0))) dB")
                    .font(.caption.weight(.medium).monospacedDigit()).foregroundStyle(Color.ink))
            let labelSize = label.measure(in: size)
            let tag = CGRect(
                x: size.width - labelSize.width - 14, y: lineY - labelSize.height / 2 - 3,
                width: labelSize.width + 14, height: labelSize.height + 6)
            let shape = Path(roundedRect: tag, cornerRadius: tag.height / 2)
            context.fill(shape, with: .color(.raised))
            context.stroke(shape, with: .color(.ink.opacity(lineIsActive ? 0.9 : 0.35)), lineWidth: 1)
            context.draw(label, at: CGPoint(x: tag.midX, y: tag.midY))

            let playhead = x(now)
            if (-1...size.width + 1).contains(playhead) {
                context.fill(
                    Path(roundedRect: CGRect(x: playhead - 1, y: 0, width: 2, height: size.height), cornerRadius: 1),
                    with: .color(.ink))
            }
        }
    }
}

/// The whole video in one strip. Dragging it moves the close-up.
struct OverviewView: View {
    let project: Project
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grab: Double?

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(paused: !project.isPlaying)) { _ in
                OverviewCanvas(closed: project.showsCut ? 1 : 0, project: project, now: project.now)
            }
            .animation(reduceMotion ? nil : .smooth(duration: 0.55), value: project.showsCut)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let closed = project.showsCut ? 1.0 : 0.0
                        let total = project.cuts.position(of: project.cuts.duration, closed: closed)
                        let start = project.windowStart(closed: closed)
                        let position = value.location.x / geometry.size.width * total
                        if grab == nil {
                            // Take hold of the frame where it was pressed; elsewhere, center it there.
                            let pressed = value.startLocation.x / geometry.size.width * total
                            let inside = (start...(start + project.viewSpan)).contains(pressed)
                            grab = inside ? pressed - start : project.viewSpan / 2
                            project.pause()
                        }
                        project.scroll(toPosition: position - (grab ?? 0))
                    }
                    .onEnded { _ in grab = nil })
        }
        .accessibilityHidden(true)
    }
}

@Animatable
private struct OverviewCanvas: View {
    var closed: Double
    @AnimatableIgnored let project: Project
    /// Passed in because a change of input is what makes SwiftUI redraw during playback.
    @AnimatableIgnored let now: Double

    var body: some View {
        let cuts = project.cuts
        let loudness = project.loudness
        let start = project.windowStart(closed: closed)
        let span = project.viewSpan

        Canvas { context, size in
            guard let loudness, cuts.duration > 0 else { return }
            let total = max(0.001, cuts.position(of: cuts.duration, closed: closed))
            let scale = size.width / total
            let inset = 4.0
            var bars = Path()
            for x in stride(from: 1.0, to: size.width - 1, by: 3) {
                // A sample of each bar's stretch is enough at this size, and keeps long videos quick.
                let time = cuts.time(at: x / scale, closed: closed)
                let height = max(2, Scale.height(peak: loudness.peak(from: time, to: time + min(1, 3 / scale))) * (size.height - inset * 2))
                bars.addRect(CGRect(x: x, y: size.height - inset - height, width: 2, height: height))
            }
            context.fill(bars, with: .color(.accent.opacity(0.55)))

            // True to scale, but never too small to grab.
            let trueWidth = min(size.width, span * scale)
            let width = max(20, trueWidth)
            let left = min(max(0, start * scale - (width - trueWidth) / 2), size.width - width)
            let frame = Path(
                roundedRect: CGRect(x: left + 0.75, y: 0.75, width: width - 1.5, height: size.height - 1.5),
                cornerRadius: 5)
            context.fill(frame, with: .color(.accent.opacity(0.16)))
            context.stroke(frame, with: .color(.accent), lineWidth: 1.5)

            let playhead = cuts.position(of: now, closed: closed) * scale
            context.fill(
                Path(CGRect(x: min(playhead, size.width - 1), y: 0, width: 1, height: size.height)),
                with: .color(.ink))
        }
        .background(Color.ink.opacity(0.05), in: .rect(cornerRadius: 6))
    }
}

/// Two-finger scrolling over the waveform, which SwiftUI has no gesture for.
private struct ScrollReader: NSViewRepresentable {
    let onScroll: (Double) -> Void

    final class Reader: NSView {
        var onScroll: (Double) -> Void = { _ in }
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, event.window === self.window,
                    self.bounds.contains(self.convert(event.locationInWindow, from: nil))
                else { return event }
                let delta = abs(event.scrollingDeltaX) >= abs(event.scrollingDeltaY)
                    ? event.scrollingDeltaX : event.scrollingDeltaY
                self.onScroll(event.hasPreciseScrollingDeltas ? delta : delta * 12)
                return nil
            }
        }
    }

    func makeNSView(context: Context) -> Reader { Reader() }
    func updateNSView(_ view: Reader, context: Context) { view.onScroll = onScroll }
}
