import SwiftUI
import UniformTypeIdentifiers

private struct QueuedIPA: Identifiable, Hashable {
    let id: String
    let name: String
    let sizeBytes: Int64
    let addedAt: Date
    let localURL: URL

    var sizeLabel: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
}

struct ContentView: View {
    @State private var showPicker = false
    @State private var isBusy = false
    @State private var items: [QueuedIPA] = []
    @State private var selectedID: String?
    @State private var statusMessage = "Gata"
    @State private var shareURL: URL?
    @State private var showShare = false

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
                            .disabled(isBusy)

                        Link("OTA", destination: otaURL)
                            .buttonStyle(.bordered)

                        if let activeItem {
                            Button("Share") {
                                shareURL = activeItem.localURL
                                showShare = true
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    HStack(spacing: 8) {
                        if isBusy { ProgressView().controlSize(.small) }
                        Text(statusMessage).font(.footnote).foregroundStyle(.secondary)
                    }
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
                Task { await importFiles(result) }
            }
            .sheet(isPresented: $showShare) {
                if let shareURL { ShareSheet(items: [shareURL]) }
            }
            .task { await reloadQueue() }
        }
        .preferredColorScheme(.dark)
    }

    private static func queueDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("DVDIPAQueue", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func reloadQueue() async {
        isBusy = true
        defer { isBusy = false }

        let loaded = await Task.detached(priority: .utility) {
            let dir = Self.queueDirectory()
            let urls = (try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.fileSizeKey, .creationDateKey],
                options: [.skipsHiddenFiles]
            )) ?? []

            return urls
                .filter { $0.pathExtension.lowercased() == "ipa" }
                .compactMap { url -> QueuedIPA? in
                    let v = try? url.resourceValues(forKeys: [.fileSizeKey, .creationDateKey])
                    return QueuedIPA(
                        id: url.lastPathComponent,
                        name: url.lastPathComponent,
                        sizeBytes: Int64(v?.fileSize ?? 0),
                        addedAt: v?.creationDate ?? .distantPast,
                        localURL: url
                    )
                }
                .sorted { $0.addedAt > $1.addedAt }
        }.value

        items = loaded
        if selectedID == nil || !loaded.contains(where: { $0.id == selectedID }) {
            selectedID = loaded.first?.id
        }
    }

    private func importFiles(_ result: Result<[URL], Error>) async {
        switch result {
        case .failure(let err):
            statusMessage = "Eroare: \(err.localizedDescription)"
        case .success(let urls):
            isBusy = true
            statusMessage = "Copiez..."
            defer { isBusy = false }

            let copied = await Task.detached(priority: .userInitiated) {
                let dir = Self.queueDirectory()
                var count = 0

                for src in urls {
                    let ok = src.startAccessingSecurityScopedResource()
                    defer { if ok { src.stopAccessingSecurityScopedResource() } }
                    guard src.pathExtension.lowercased() == "ipa" else { continue }

                    let base = src.deletingPathExtension().lastPathComponent
                    let dest = dir.appendingPathComponent("\(base)_\(UUID().uuidString.prefix(6)).ipa")
                    if (try? FileManager.default.copyItem(at: src, to: dest)) != nil {
                        count += 1
                    }
                }
                return count
            }.value

            await reloadQueue()
            statusMessage = copied > 0 ? "Importat: \(copied)" : "Nimic importat"
        }
    }

    private func deleteAt(_ offsets: IndexSet) {
        for idx in offsets {
            try? FileManager.default.removeItem(at: items[idx].localURL)
        }
        Task { await reloadQueue() }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
