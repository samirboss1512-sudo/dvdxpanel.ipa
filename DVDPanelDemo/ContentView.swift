import SwiftUI
import UniformTypeIdentifiers
import UIKit

private struct QueuedIPA: Identifiable, Hashable {
    let id: String
    let name: String
    let sizeBytes: Int64
    let localURL: URL

    var sizeLabel: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
}

struct ContentView: View {
    @State private var showPicker = false
    @State private var items: [QueuedIPA] = []
    @State private var selectedID: String?
    @State private var status = "Gata"
    @State private var shareItem: ShareURL?

    private let otaURL = URL(string: "https://samirboss1512-sudo.github.io/dvd-vault/")!

    private var activeItem: QueuedIPA? {
        items.first(where: { $0.id == selectedID }) ?? items.first
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 10) {
                        Button("Importă IPA") { showPicker = true }
                            .buttonStyle(.borderedProminent)

                        Link("OTA", destination: otaURL)
                            .buttonStyle(.bordered)

                        if let activeItem {
                            Button("Share") {
                                shareItem = ShareURL(url: activeItem.localURL)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    Text(status)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Pachete") {
                    ForEach(items) { item in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(item.name).lineLimit(1)
                                Text(item.sizeLabel).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if item.id == activeItem?.id {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { selectedID = item.id }
                    }
                    .onDelete(perform: deleteAt)
                }
            }
            .navigationTitle("DVD Panel")
            .fileImporter(
                isPresented: $showPicker,
                allowedContentTypes: [.data],
                allowsMultipleSelection: true
            ) { result in
                importResult(result)
            }
            .sheet(item: $shareItem) { item in
                ActivityView(url: item.url)
            }
            .onAppear { reload() }
        }
        .preferredColorScheme(.dark)
    }

    private func queueDir() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("DVDIPAQueue", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func reload() {
        let dir = queueDir()
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        items = urls
            .filter { $0.pathExtension.lowercased() == "ipa" }
            .map { url in
                let size = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
                return QueuedIPA(id: url.lastPathComponent, name: url.lastPathComponent, sizeBytes: size, localURL: url)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        if selectedID == nil || !items.contains(where: { $0.id == selectedID }) {
            selectedID = items.first?.id
        }
    }

    private func importResult(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let err):
            status = "Eroare picker: \(err.localizedDescription)"
        case .success(let urls):
            let dir = queueDir()
            var okCount = 0
            var lastError = ""

            for src in urls {
                let scoped = src.startAccessingSecurityScopedResource()
                defer { if scoped { src.stopAccessingSecurityScopedResource() } }

                let base = src.deletingPathExtension().lastPathComponent
                let dest = dir.appendingPathComponent("\(base)_\(UUID().uuidString.prefix(6)).ipa")

                do {
                    if FileManager.default.fileExists(atPath: dest.path) {
                        try FileManager.default.removeItem(at: dest)
                    }
                    try FileManager.default.copyItem(at: src, to: dest)
                    okCount += 1
                } catch {
                    lastError = error.localizedDescription
                }
            }

            reload()
            status = okCount > 0 ? "Importat: \(okCount)" : "Eșuat: \(lastError.isEmpty ? "fără fișier" : lastError)"
        }
    }

    private func deleteAt(_ offsets: IndexSet) {
        for i in offsets {
            try? FileManager.default.removeItem(at: items[i].localURL)
        }
        reload()
    }
}

private struct ShareURL: Identifiable {
    let id = UUID()
    let url: URL
}

private struct ActivityView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
