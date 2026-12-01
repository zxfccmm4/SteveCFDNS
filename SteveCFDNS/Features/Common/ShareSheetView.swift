import SwiftUI
#if canImport(UIKit)
import UIKit

struct ShareSheetView: UIViewControllerRepresentable {

    let items: [Any]
    var activities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: activities)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#else
struct ShareSheetView: View {

    @Environment(\.dismiss) private var dismiss

    let items: [Any]

    var body: some View {
        NavigationStack {
            Group {
                if let url = items.first as? URL {
                    VStack(spacing: 16) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.title.weight(.semibold))
                            .foregroundStyle(.tint)

                        Text(url.lastPathComponent)
                            .font(.headline)
                            .multilineTextAlignment(.center)

                        Text(url.path)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .multilineTextAlignment(.center)

                        ShareLink(item: url) {
                            Label("Share Export File", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Done") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: 420)
                    .padding(24)
                } else {
                    ContentUnavailableView(
                        "Unsupported Share Content",
                        systemImage: "exclamationmark.triangle"
                    )
                    .padding(24)
                }
            }
            .navigationTitle("Share")
        }
    }
}
#endif
