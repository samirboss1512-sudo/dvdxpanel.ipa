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
    @State private var items: [QueuedIPA] = []
    @State private var selectedID: String?
    @State private var searchText = ""
    @State private var statusMessage = "Gata • Alege un .ipa din Fișiere"
    @State private var toastColor: Color = .cyan
    @State private var shareURL: URL?
    @State private var showShare = false

    private let otaURL = URL(string: "https://samirboss1512-sudo.github.io/dvd-vault/")!

    private var filteredItems: [QueuedIPA] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return items }
        return items.filter { $0.name.lowercased().contains(q) }
    }

    private var activeItem: QueuedIPA? {
        items.first(where: { $0.id == selectedID }) ?? filteredItems.first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.05, blue: 0.09),
                        Color(red: 0.09, green: 0.06, blue: 0.16),
                        .black
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        headerCard
                        quickActionsBar
                        statusBanner
                        ipaListSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("DVD PANEL 2026")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .searchable(text: $searchText, prompt: "Caută .ipa în listă")
            .fileImporter(
                isPresented: $showPicker,
                allowedContentTypes: [.data, .item],
                allowsMultipleSelection: true
            ) { result in
                handleImport(result)
            }
            .sheet(isPresented: $showShare) {
                if let shareURL {
                    ShareSheet(items: [shareURL])
                }
            }
            .task {
                loadExistingQueue()
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.cyan, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                    Image(systemName: "bolt.shield.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("DVD VAULT • STUDIO")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.cyan)
                    Text("Fast IPA Manager")
                        .font(.title3.weight(.black))
                        .foregroundStyle(.white)
                }

                Spacer()

                Text("\(items.count) IPA")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.1), in: Capsule())
            }

            if let active = activeItem {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(active.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("Mărime: \(active.sizeLabel)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    Spacer()
                    Button("Share") {
                        shareURL = active.localURL
                        showShare = true
                    }
                    .buttonStyle(.bordered)
                    .tint(.cyan)
                }
                .padding(12)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.14), lineWidth: 1)
        )
    }

    private var quickActionsBar: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            Button {
                showPicker = true
            } label: {
                Label("Importă IPA", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.cyan)

            Link(destination: otaURL) {
                Label("Deschide OTA", systemImage: "safari.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)

            Button {
                triggerInstallCheck()
            } label: {
                Label("Verifică Install", systemImage: "checkmark.seal.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .tint(.mint)
            .disabled(activeItem == nil)

            Button(role: .destructive) {
                clearQueue()
            } label: {
                Label("Curăță Lista", systemImage: "trash.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .disabled(items.isEmpty)
        }
    }

    private var statusBanner: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(toastColor)
                .frame(width: 9, height: 9)
            Text(statusMessage)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var ipaListSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pachete pregătite")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)

            if filteredItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.5))
                    Text("Niciun .ipa în coadă")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.75))
                    Text("Apasă „Importă IPA” ca să copiezi fișierele rapid și în siguranță.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                ForEach(filteredItems) { item in
                    let isSelected = item.id == activeItem?.id
                    HStack(spacing: 12) {
                        Image(systemName: "app.badge.checkmark")
                            .font(.title3)
                            .foregroundStyle(isSelected ? .cyan : .white.opacity(0.7))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(item.sizeLabel)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                        }

                        Spacer()

                        Button {
                            shareURL = item.localURL
                            showShare = true
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .buttonStyle(.borderless)
                        .tint(.cyan)

                        Button(role: .destructive) {
                            deleteItem(item)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isSelected ? Color.cyan.opacity(0.14) : Color.white.opacity(0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isSelected ? Color.cyan.opacity(0.55) : .white.opacity(0.08), lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedID = item.id
                            statusMessage = "Selectat: \(item.name)"
                            toastColor = .cyan
                        }
                    }
                }
            }
        }
    }

    private func queueDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("DVDIPAQueue", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func loadExistingQueue() {
        let dir = queueDirectory()
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.fileSizeKey, .creationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        let loaded: [QueuedIPA] = urls
            .filter { $0.pathExtension.lowercased() == "ipa" }
            .compactMap { url in
                let values = try? url.resourceValues(forKeys: [.fileSizeKey, .creationDateKey])
                let size = Int64(values?.fileSize ?? 0)
                let date = values?.creationDate ?? .now
                return QueuedIPA(
                    id: url.lastPathComponent,
                    name: url.lastPathComponent,
                    sizeBytes: size,
                    addedAt: date,
                    localURL: url
                )
            }
            .sorted { $0.addedAt > $1.addedAt }

        items = loaded
        selectedID = loaded.first?.id
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            statusMessage = "Import oprit: \(error.localizedDescription)"
            toastColor = .orange
        case .success(let urls):
            let dir = queueDirectory()
            var addedCount = 0

            for src in urls {
                let accessed = src.startAccessingSecurityScopedResource()
                defer { if accessed { src.stopAccessingSecurityScopedResource() } }

                guard src.pathExtension.lowercased() == "ipa" else { continue }

                let stamp = UUID().uuidString.prefix(6)
                let base = src.deletingPathExtension().lastPathComponent
                let destName = "\(base)_\(stamp).ipa"
                let destURL = dir.appendingPathComponent(destName)

                do {
                    if FileManager.default.fileExists(atPath: destURL.path) {
                        try FileManager.default.removeItem(at: destURL)
                    }
                    try FileManager.default.copyItem(at: src, to: destURL)
                    addedCount += 1
                } catch {
                    continue
                }
            }

            loadExistingQueue()
            if addedCount > 0 {
                statusMessage = "Adăugat \(addedCount) fișier(e) .ipa fără crash."
                toastColor = .mint
            } else {
                statusMessage = "Niciun .ipa valid importat."
                toastColor = .orange
            }
        }
    }

    private func triggerInstallCheck() {
        guard let item = activeItem else { return }
        if item.sizeBytes <= 0 {
            statusMessage = "\(item.name) pare gol (0 bytes). Reîncarcă fișierul."
            toastColor = .red
            return
        }
        statusMessage = "\(item.name) e valid (\(item.sizeLabel)). Pe iOS stock, instalarea finală se face prin Share -> signer-ul tău sau OTA."
        toastColor = .mint
    }

    private func deleteItem(_ item: QueuedIPA) {
        try? FileManager.default.removeItem(at: item.localURL)
        loadExistingQueue()
        statusMessage = "Șters: \(item.name)"
        toastColor = .yellow
    }

    private func clearQueue() {
        let dir = queueDirectory()
        try? FileManager.default.removeItem(at: dir)
        items = []
        selectedID = nil
        statusMessage = "Coada a fost curățată."
        toastColor = .yellow
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
