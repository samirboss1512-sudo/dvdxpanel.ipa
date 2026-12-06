import SwiftUI
import UserNotifications

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase

    // Autentificare & Key
    @AppStorage("dc_key_input") private var keyInput = ""
    @AppStorage("dc_active_key") private var activeKey = ""
    @AppStorage("dc_key_expires_at") private var keyExpiresAt: Double = 0

    // Setări Discord & Buclă
    @AppStorage("dc_bot_token") private var botToken = ""
    @AppStorage("dc_channel_id") private var channelID = ""
    @AppStorage("dc_message") private var messageText = "Status update"
    @AppStorage("dc_delay") private var delayInput = "2h"
    @AppStorage("dc_max_per_min") private var maxPerMinuteInput = "30"

    @State private var keyError = ""
    @State private var isRunning = false
    @State private var sentCount = 0
    @State private var nextRunAt: Date? = nil
    @State private var sendTimestamps: [Date] = []
    @State private var logs: [String] = []
    @State private var tickerTask: Task<Void, Never>? = nil

    private let permanentKey = "gipsiboss"
    private let threeDaysSeconds: Double = 3 * 24 * 60 * 60

    private var isKeyValid: Bool {
        let current = activeKey.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if current.isEmpty { return false }
        if current == permanentKey { return true }
        return Date().timeIntervalSince1970 < keyExpiresAt
    }

    private var keyStatusLabel: String {
        let current = activeKey.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if current.isEmpty { return "Fără cheie activă" }
        if current == permanentKey { return "Cheie permanentă: gipsiboss" }
        let remaining = keyExpiresAt - Date().timeIntervalSince1970
        if remaining <= 0 { return "Cheia de 3 zile a expirat" }
        let hours = Int(remaining / 3600)
        let mins = Int((remaining.truncatingRemainder(dividingBy: 3600)) / 60)
        return "Cheie 3 zile (\(current)) — expiră în \(hours)h \(mins)m"
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Acces Key")) {
                    TextField("Introdu key (ex: gipsiboss sau key 3 zile)", text: $keyInput)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    HStack(spacing: 10) {
                        Button("Activează Key") {
                            activateKey()
                        }
                        .buttonStyle(.borderedProminent)

                        if !activeKey.isEmpty {
                            Button("Deconectează") {
                                lockPanel()
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)
                        }
                    }

                    Text(keyStatusLabel)
                        .font(.caption)
                        .foregroundColor(isKeyValid ? .green : .secondary)

                    if !keyError.isEmpty {
                        Text(keyError)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }

                if isKeyValid {
                    Section(header: Text("Discord Token & Canal")) {
                        SecureField("Lipește Bot Token aici", text: $botToken)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)

                        TextField("Lipește Channel ID aici", text: $channelID)
                            .keyboardType(.numberPad)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                    }

                    Section(header: Text("Mesaj & Delay")) {
                        TextField("Lipește mesajul aici", text: $messageText)

                        HStack {
                            TextField("Delay (ex: 30s, 10m, 2h)", text: $delayInput)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                            Button("30s") { delayInput = "30s"; syncNextRun() }
                            Button("10m") { delayInput = "10m"; syncNextRun() }
                            Button("2h") { delayInput = "2h"; syncNextRun() }
                        }
                        .buttonStyle(.bordered)

                        HStack {
                            Text("Limită / min:")
                            TextField("30", text: $maxPerMinuteInput)
                                .keyboardType(.numberPad)
                        }
                    }

                    Section(header: Text("Control Buclă")) {
                        HStack(spacing: 12) {
                            Button(action: startLoop) {
                                Label("Start", systemImage: "play.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                            .disabled(isRunning || cleanedToken.isEmpty || cleanedChannelID.isEmpty)

                            Button(action: stopLoop) {
                                Label("Stop", systemImage: "stop.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                            .disabled(!isRunning)
                        }

                        Text("Stare: \(isRunning ? "ACTIV" : "OPRIT") | Trimise: \(sentCount)")
                            .font(.footnote)

                        if let next = nextRunAt, isRunning {
                            Text("Următoarea trimitere: \(next.formatted(date: .omitted, time: .standard))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Section(header: Text("Log")) {
                        if logs.isEmpty {
                            Text("Nicio acțiune încă.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(Array(logs.prefix(20).enumerated()), id: \.offset) { _, line in
                                Text(line)
                                    .font(.system(.caption2, design: .monospaced))
                            }
                        }
                    }
                }
            }
            .navigationTitle("DVD Discord Panel")
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                if !isKeyValid && isRunning {
                    stopLoop()
                    addLog("Cheia a expirat — bucla s-a oprit")
                } else if isRunning {
                    Task { await checkAndSendIfDue() }
                }
            }
        }
    }

    private func activateKey() {
        let cleaned = keyInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleaned.isEmpty else {
            keyError = "Introdu o cheie validă."
            return
        }

        keyError = ""
        if cleaned == permanentKey {
            activeKey = permanentKey
            keyExpiresAt = 0
            addLog("Cheia permanentă gipsiboss activată")
        } else {
            let now = Date().timeIntervalSince1970
            if cleaned == activeKey.lowercased() && now < keyExpiresAt {
                addLog("Cheia de 3 zile este deja activă")
            } else {
                activeKey = cleaned
                keyExpiresAt = now + threeDaysSeconds
                addLog("Cheia '\(cleaned)' activată pentru 3 zile")
            }
        }
    }

    private func lockPanel() {
        stopLoop()
        activeKey = ""
        keyExpiresAt = 0
        keyError = ""
    }

    private var cleanedToken: String {
        var t = botToken.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.lowercased().hasPrefix("bot ") {
            t = String(t.dropFirst(4)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return t
    }

    private var cleanedChannelID: String {
        channelID.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func parseSeconds(_ raw: String) -> Double {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: ",", with: ".")
        if s.hasSuffix("h"), let v = Double(s.dropLast()) { return max(0.0, v * 3600) }
        if s.hasSuffix("m"), let v = Double(s.dropLast()) { return max(0.0, v * 60) }
        if s.hasSuffix("s"), let v = Double(s.dropLast()) { return max(0.0, v) }
        return max(0.0, Double(s) ?? 60.0)
    }

    private func maxSendsPerMinute() -> Int {
        max(1, Int(maxPerMinuteInput.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 30)
    }

    private func canSendNow() -> Bool {
        let now = Date()
        sendTimestamps.removeAll { now.timeIntervalSince($0) >= 60.0 }
        return sendTimestamps.count < maxSendsPerMinute()
    }

    private func addLog(_ text: String) {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        logs.insert("[\(df.string(from: Date()))] \(text)", at: 0)
    }

    private func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func scheduleLocalReminder(at date: Date) {
        let interval = date.timeIntervalSinceNow
        guard interval >= 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "DVD Discord Panel"
        content.body = "A ajuns timpul pentru următorul mesaj pe Discord."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let req = UNNotificationRequest(identifier: "dvd_discord_tick", content: content, trigger: trigger)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dvd_discord_tick"])
        UNUserNotificationCenter.current().add(req)
    }

    private func syncNextRun() {
        guard isRunning else { return }
        let wait = parseSeconds(delayInput)
        let target = Date().addingTimeInterval(wait)
        nextRunAt = target
        scheduleLocalReminder(at: target)
    }

    private func startLoop() {
        guard !isRunning, isKeyValid else { return }
        requestNotificationPermissionIfNeeded()
        isRunning = true
        nextRunAt = Date()
        addLog("Buclă pornită")

        tickerTask = Task {
            await checkAndSendIfDue()
            while !Task.isCancelled && isRunning {
                try? await Task.sleep(nanoseconds: 250_000_000)
                await checkAndSendIfDue()
            }
        }
    }

    private func stopLoop() {
        tickerTask?.cancel()
        tickerTask = nil
        isRunning = false
        nextRunAt = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dvd_discord_tick"])
        addLog("Buclă oprită")
    }

    private func checkAndSendIfDue() async {
        guard isRunning, isKeyValid, let target = nextRunAt else {
            if isRunning && !isKeyValid { stopLoop() }
            return
        }
        guard Date() >= target else { return }

        guard canSendNow() else {
            addLog("Limită / min atinsă, aștept fereastra de 60s")
            return
        }

        sendTimestamps.append(Date())
        let status = await sendDiscordMessage(token: cleanedToken, channelID: cleanedChannelID, text: messageText)
        if status == .ok {
            sentCount += 1
            addLog("Trimis pe Discord (#\(sentCount))")
        } else if status == .rateLimited {
            addLog("Rate limit Discord (429)")
        } else {
            addLog("Eroare trimitere (verifică token / channel ID)")
        }

        let wait = parseSeconds(delayInput)
        let next = Date().addingTimeInterval(wait)
        nextRunAt = next
        scheduleLocalReminder(at: next)
    }

    private enum SendResult {
        case ok
        case rateLimited
        case failed
    }

    private func sendDiscordMessage(token: String, channelID: String, text: String) async -> SendResult {
        guard let url = URL(string: "https://discord.com/api/v10/channels/\(channelID)/messages") else {
            return .failed
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bot \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = ["content": text]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        do {
            let (_, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else { return .failed }
            if (200...299).contains(http.statusCode) { return .ok }
            if http.statusCode == 429 { return .rateLimited }
            return .failed
        } catch {
            return .failed
        }
    }
}
