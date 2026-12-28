import SilenceCore
import SwiftUI

struct ExportSettingsView: View {
    @Bindable var project: Project
    /// Seconds the exported video will last.
    let length: Double
    @State private var isChoosingFolder = false

    private var settings: ExportSettings { project.exportSettings }

    var body: some View {
        Form {
            Picker("Export for", selection: $project.exportSettings.target) {
                Text(ExportSettings.Target.best.name).tag(ExportSettings.Target.best)
                Divider()
                ForEach(ExportSettings.Target.allCases.filter(\.isPlatform), id: \.self) { Text($0.name).tag($0) }
                Divider()
                Text(ExportSettings.Target.custom.name).tag(ExportSettings.Target.custom)
            }
            if settings.target.isPlatform {
                Picker("Quality", selection: $project.exportSettings.quality) {
                    ForEach(ExportSettings.Quality.allCases, id: \.self) { Text($0.name).tag($0) }
                }
            }
            if settings.target == .custom {
                LabeledContent("Video bitrate") {
                    HStack {
                        TextField("Video bitrate", value: bitrate, format: .number.precision(.fractionLength(0...1)))
                            .labelsHidden().multilineTextAlignment(.trailing).monospacedDigit().frame(width: 60)
                        Text("Mbps").foregroundStyle(Color.supporting)
                    }
                }
            }
            Picker("Format", selection: $project.exportSettings.codec) {
                ForEach(ExportSettings.Codec.allCases, id: \.self) { Text($0.name).tag($0) }
            }
            .help("H.264 plays everywhere. HEVC looks better at the same size, but some older devices can’t play it.")
            LabeledContent("Save to") {
                Menu(settings.folder?.lastPathComponent ?? "Same Folder as Video") {
                    Button("Same Folder as Video") { project.exportSettings.folder = nil }
                    Button("Choose Folder…") { isChoosingFolder = true }
                }
                .help(settings.folder?.path ?? "Next to the original video")
            }
            LabeledContent("Estimated size") {
                Text(settings.estimatedBytes(seconds: length).map { "About \($0.formatted(.byteCount(style: .file)))" }
                    ?? "Depends on the video")
                    .monospacedDigit().foregroundStyle(Color.supporting)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
        .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { project.exportSettings.folder = url }
        }
    }

    private var bitrate: Binding<Double> {
        Binding(
            get: { settings.customVideo },
            set: {
                let range = ExportSettings.customRange
                project.exportSettings.customVideo = min(max(range.lowerBound, $0), range.upperBound)
            })
    }
}
