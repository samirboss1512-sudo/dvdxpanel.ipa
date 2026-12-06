import SwiftUI
import UIKit
import UserNotifications

private struct GlowParticle: Identifiable {
    let id = UUID()
    var xRatio: CGFloat
    var yRatio: CGFloat
    var speed: CGFloat
    var size: CGFloat
    var opacity: Double
    var rotation: Double
    var isRedAccent: Bool
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase

    // Autentificare & Key
    @AppStorage("dc_key_input") private var keyInput = ""
    @AppStorage("dc_active_key") private var activeKey = ""
    @AppStorage("dc_key_expires_at") private var keyExpiresAt: Double = 0

    // Setări Discord & Buclă
    @AppStorage("dc_user_token") private var userToken = ""
    @AppStorage("dc_is_bot_token") private var isBotToken = false
    @AppStorage("dc_channel_id") private var channelID = ""
    @AppStorage("dc_cmd_channel_id") private var cmdChannelID = ""
    @AppStorage("dc_listen_slash_start") private var listenSlashStart = true
    @AppStorage("dc_messages_list") private var messagesList = "Mesaj 1\nMesaj 2\nMesaj 3"
    @AppStorage("dc_delay") private var delayInput = "0.5s"

    @State private var keyError = ""
    @State private var isRunning = false
    @State private var isSendingNow = false
    @State private var sentCount = 0
    @State private var messageIndex = 0
    @State private var nextRunAt: Date? = nil
    @State private var lastSeenMessageID = ""
    @State private var logs: [String] = []
    @State private var tickerTask: Task<Void, Never>? = nil
    @State private var bgTaskID: UIBackgroundTaskIdentifier = .invalid

    // Efecte 3D și particule neon
    @State private var particles: [GlowParticle] = []
    @State private var tilt3D: CGSize = .zero

    private let permanentKey = "gipsiboss"
    private let threeDaysSeconds: Double = 3 * 24 * 60 * 60

    private let neonPurple = Color(red: 0.72, green: 0.18, blue: 0.96)
    private let neonRed = Color(red: 0.96, green: 0.18, blue: 0.36)

    private var normalizedActiveKey: String {
        activeKey.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var isKeyValid: Bool {
        if normalizedActiveKey.isEmpty { return false }
        if normalizedActiveKey == permanentKey { return true }
        return Date().timeIntervalSince1970 < keyExpiresAt
    }

    private var keyStatusLabel: String {
        if normalizedActiveKey.isEmpty { return "Key inactiv" }
        if normalizedActiveKey == permanentKey { return "PERMANENT • gipsiboss" }
        let remaining = keyExpiresAt - Date().timeIntervalSince1970
        if remaining <= 0 { return "Key 3 zile expirat" }
        let hours = max(0, Int(remaining / 3600))
        let mins = max(0, Int((remaining.truncatingRemainder(dividingBy: 3600)) / 60))
        return "3 ZILE (\(normalizedActiveKey)) • \(hours)h \(mins)m"
    }

    private var parsedMessages: [String] {
        let lines = messagesList
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return lines.isEmpty ? ["Salut"] : lines
    }

    private var canRunWithTokenOnly: Bool {
        !cleanedToken.isEmpty
    }

    private var effectiveCommandChannelID: String {
        let custom = cmdChannelID.trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? cleanedChannelID : custom
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.02, blue: 0.14),
                    Color(red: 0.15, green: 0.03, blue: 0.11),
                    Color(red: 0.04, green: 0.01, blue: 0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if scenePhase == .active {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { _ in
                    Canvas { context, size in
                        for p in particles {
                            let px = p.xRatio * size.width
                            let py = p.yRatio * size.height
                            let baseColor = p.isRedAccent ? neonRed : neonPurple

                            var haloCtx = context
                            haloCtx.opacity = min(0.75, p.opacity * 0.28)
                            let haloRect = CGRect(
                                x: px - p.size * 1.2,
                                y: py - p.size * 1.2,
                                width: p.size * 2.4,
                                height: p.size * 2.4
                            )
                            haloCtx.fill(Path(ellipseIn: haloRect), with: .color(baseColor))

                            var coreCtx = context
                            coreCtx.opacity = p.opacity * 0.85
                            coreCtx.translateBy(x: px, y: py)
                            coreCtx.rotate(by: .degrees(p.rotation))
                            let rect = CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size)
                            coreCtx.fill(
                                Path(roundedRect: rect, cornerRadius: p.size * 0.25),
                                with: .color(p.isRedAccent ? Color(red: 1.0, green: 0.58, blue: 0.68) : Color(red: 0.88, green: 0.66, blue: 1.0))
                            )
                        }
                    }
                    .onChange(of: Date()) { _ in
                        updateParticles()
                    }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    header3DCard
                    keyCard

                    if isKeyValid {
                        discordConfigCard
                        loopControlCard
                        compactLogCard
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .onTapGesture {
                dismissKeyboard()
            }
        }
        .onAppear {
            initParticlesIfNeeded()
            repairPermanentKeyIfNeeded()
            ensureWatcherAlive()
            if isRunning {
                ensureTickerAlive()
            }
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                endBackgroundTaskIfNeeded()
                repairPermanentKeyIfNeeded()
                ensureWatcherAlive()
                if isRunning {
                    ensureTickerAlive()
                    Task { @MainActor in
                        await checkAndSendIfDue()
                    }
                }
            } else if newPhase == .background {
                if isRunning {
                    beginBackgroundGraceTask()
                    if let next = nextRunAt {
                        scheduleLocalReminder(at: next)
                    }
                }
            }
        }
    }

    private var header3DCard: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("DVD PANEL")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [neonPurple, neonRed],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Text(isKeyValid ? keyStatusLabel : "/START CMD • 3D")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(isKeyValid ? Color(red: 0.98, green: 0.52, blue: 0.68) : .white.opacity(0.65))
            }

            Spacer()

            HStack(spacing: 5) {
                Circle()
                    .fill(isRunning ? Color.green : Color.white.opacity(0.35))
                    .frame(width: 6, height: 6)
                Text(isRunning ? "RUNNING" : "STANDBY")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(isRunning ? .white : .white.opacity(0.7))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.07))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(glassCardBackground(primary: neonPurple, secondary: neonRed))
        .rotation3DEffect(.degrees(Double(tilt3D.height) * 0.20), axis: (x: 1, y: 0, z: 0))
        .rotation3DEffect(.degrees(Double(-tilt3D.width) * 0.20), axis: (x: 0, y: 1, z: 0))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    withAnimation(.interactiveSpring()) {
                        tilt3D = CGSize(
                            width: max(-20, min(20, value.translation.width)),
                            height: max(-20, min(20, value.translation.height))
                        )
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring()) {
                        tilt3D = .zero
                    }
                }
        )
    }

    private var keyCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("LICENSE KEY")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.60))

            HStack(spacing: 8) {
                TextField("gipsiboss sau key 3 zile", text: $keyInput)
                    .font(.system(size: 12, design: .monospaced))
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(8)

                Button("Activate") {
                    activateKey()
                }
                .font(.system(size: 11, weight: .bold))
                .buttonStyle(.borderedProminent)
                .tint(neonPurple)

                if !activeKey.isEmpty {
                    Button("Lock") {
                        lockPanel()
                    }
                    .font(.system(size: 11, weight: .bold))
                    .buttonStyle(.bordered)
                    .tint(neonRed)
                }
            }

            if !keyError.isEmpty {
                Text(keyError)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(neonRed)
            }
        }
        .padding(11)
        .background(glassCardBackground(primary: neonPurple, secondary: neonRed))
    }

    private var discordConfigCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("DISCORD TOKEN & /START")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.60))

            SecureField("Lipește Discord Token aici", text: $userToken)
                .font(.system(size: 12, design: .monospaced))
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.black.opacity(0.45))
                .cornerRadius(8)

            HStack(spacing: 10) {
                Toggle("Bot Token", isOn: $isBotToken)
                    .font(.system(size: 11, design: .monospaced))
                    .tint(neonPurple)

                Toggle("Ascultă /start", isOn: $listenSlashStart)
                    .font(.system(size: 11, design: .monospaced))
                    .tint(neonRed)
            }

            HStack(spacing: 8) {
                TextField("Target Channel ID", text: $channelID)
                    .font(.system(size: 12, design: .monospaced))
                    .keyboardType(.numberPad)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(8)

                TextField("Delay", text: $delayInput)
                    .font(.system(size: 12, design: .monospaced))
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .frame(width: 76)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(8)
            }

            TextField("Cmd Channel ID (gol = același canal)", text: $cmdChannelID)
                .font(.system(size: 11, design: .monospaced))
                .keyboardType(.numberPad)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.45))
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 3) {
                Text("Texte (câte un mesaj pe linie):")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.white.opacity(0.55))
                TextEditor(text: $messagesList)
                    .font(.system(size: 12, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .frame(height: 64)
                    .padding(6)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(8)
            }

            HStack(spacing: 6) {
                presetButton("0.5s", value: "0.5s")
                presetButton("2s", value: "2s")
                presetButton("10s", value: "10s")
                presetButton("2h", value: "2h")
            }
        }
        .padding(11)
        .background(glassCardBackground(primary: neonRed, secondary: neonPurple))
    }

    private var loopControlCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button(action: { startLoop(source: "manual") }) {
                    Label("START", systemImage: "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                }
                .buttonStyle(.borderedProminent)
                .tint(neonPurple)
                .disabled(isRunning || !canRunWithTokenOnly)

                Button(action: sendOnceNow) {
                    Label("TEST 1X", systemImage: "paperplane.fill")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                }
                .buttonStyle(.bordered)
                .tint(neonPurple)
                .disabled(!canRunWithTokenOnly || isSendingNow)

                Button(action: { stopLoop(source: "manual") }) {
                    Label("STOP", systemImage: "stop.fill")
                        .font(.system(size: 12, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                }
                .buttonStyle(.borderedProminent)
                .tint(neonRed)
                .disabled(!isRunning)
            }

            HStack {
                Text("Sent: \(sentCount) • \(parsedMessages.count) texte")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.90))
                Spacer()
                if let next = nextRunAt, isRunning {
                    Text("Next: \(next.formatted(date: .omitted, time: .standard))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.white.opacity(0.65))
                } else {
                    Text(listenSlashStart ? "Waiting /start" : "Token Ready")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.white.opacity(0.55))
                }
            }
        }
        .padding(11)
        .background(glassCardBackground(primary: neonPurple, secondary: neonRed))
    }

    private var compactLogCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("ACTIVITY LOG")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.60))

            if logs.isEmpty {
                Text("No events yet.")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.white.opacity(0.45))
            } else {
                ForEach(Array(logs.prefix(6).enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(1)
                }
            }
        }
        .padding(11)
        .background(glassCardBackground(primary: neonRed, secondary: neonPurple))
    }

    private func presetButton(_ title: String, value: String) -> some View {
        Button(title) {
            delayInput = value
            syncNextRun()
        }
        .font(.system(size: 10, weight: .bold, design: .monospaced))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.08))
        .cornerRadius(7)
    }

    private func glassCardBackground(primary: Color, secondary: Color) -> some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color.black.opacity(0.52))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [primary.opacity(0.75), secondary.opacity(0.75)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: primary.opacity(0.20), radius: 8)
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func initParticlesIfNeeded() {
        guard particles.isEmpty else { return }
        particles = (0..<42).map { i in
            GlowParticle(
                xRatio: CGFloat.random(in: 0...1),
                yRatio: CGFloat.random(in: 0...1),
                speed: CGFloat.random(in: 0.0015...0.0055),
                size: CGFloat.random(in: 2.0...4.8),
                opacity: Double.random(in: 0.25...0.75),
                rotation: Double.random(in: 0...360),
                isRedAccent: i % 2 == 0
            )
        }
    }

    private func updateParticles() {
        for idx in particles.indices {
            particles[idx].yRatio += particles[idx].speed
            particles[idx].xRatio += CGFloat(tilt3D.width) * 0.00004
            particles[idx].rotation += 1.2
            if particles[idx].xRatio < 0 { particles[idx].xRatio += 1 }
            if particles[idx].xRatio > 1 { particles[idx].xRatio -= 1 }
            if particles[idx].yRatio > 1.05 {
                particles[idx].yRatio = -0.04
                particles[idx].xRatio = CGFloat.random(in: 0...1)
            }
        }
    }

    private func repairPermanentKeyIfNeeded() {
        if normalizedActiveKey == permanentKey && keyExpiresAt != 0 {
            keyExpiresAt = 0
        }
    }

    private func activateKey() {
        dismissKeyboard()
        let cleaned = keyInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleaned.isEmpty else {
            keyError = "Introdu un key."
            return
        }

        keyError = ""
        if cleaned == permanentKey {
            activeKey = permanentKey
            keyExpiresAt = 0
            addLog("Permanent key gipsiboss active")
        } else {
            let now = Date().timeIntervalSince1970
            if cleaned == normalizedActiveKey && now < keyExpiresAt {
                addLog("3-day key already active")
            } else {
                activeKey = cleaned
                keyExpiresAt = now + threeDaysSeconds
                addLog("Key '\(cleaned)' activated (3d)")
            }
        }
    }

    private func lockPanel() {
        stopLoop(source: "lock")
        activeKey = ""
        keyExpiresAt = 0
        keyError = ""
    }

    private var cleanedToken: String {
        userToken.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var authorizationHeaderValue: String {
        let raw = cleanedToken
        if raw.lowercased().hasPrefix("bot ") {
            return raw
        }
        return isBotToken ? "Bot \(raw)" : raw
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
        return max(0.0, Double(s) ?? 0.0)
    }

    private func addLog(_ text: String) {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        logs.insert("[\(df.string(from: Date()))] \(text)", at: 0)
        if logs.count > 50 {
            logs.removeLast(logs.count - 50)
        }
    }

    private func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func scheduleLocalReminder(at date: Date) {
        let interval = date.timeIntervalSinceNow
        guard interval >= 2 else { return }

        let content = UNMutableNotificationContent()
        content.title = "DVD Panel"
        content.body = "Următorul mesaj Discord este programat."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let req = UNNotificationRequest(identifier: "dvd_discord_tick", content: content, trigger: trigger)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["dvd_discord_tick"])
        center.add(req)
    }

    private func beginBackgroundGraceTask() {
        endBackgroundTaskIfNeeded()
        bgTaskID = UIApplication.shared.beginBackgroundTask(withName: "DVD_Discord_Grace") {
            endBackgroundTaskIfNeeded()
        }
    }

    private func endBackgroundTaskIfNeeded() {
        if bgTaskID != .invalid {
            UIApplication.shared.endBackgroundTask(bgTaskID)
            bgTaskID = .invalid
        }
    }

    private func syncNextRun() {
        guard isRunning else { return }
        let wait = parseSeconds(delayInput)
        let target = Date().addingTimeInterval(wait)
        nextRunAt = target
        scheduleLocalReminder(at: target)
    }

    private func ensureWatcherAlive() {
        Task { @MainActor in
            while !Task.isCancelled {
                if listenSlashStart && canRunWithTokenOnly {
                    await pollSlashStartCommands()
                }
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
        }
    }

    @MainActor
    private func pollSlashStartCommands() async {
        let watchID = effectiveCommandChannelID
        guard !watchID.isEmpty else { return }

        guard let url = URL(string: "https://discord.com/api/v10/channels/\(watchID)/messages?limit=8") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue(authorizationHeaderValue, forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 8

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let messages = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                return
            }

            // Discord returnează mesajele de la cel mai nou la cel mai vechi
            let ordered = messages.reversed()
            for msg in ordered {
                guard let id = msg["id"] as? String, !id.isEmpty else { continue }
                if lastSeenMessageID.isEmpty {
                    lastSeenMessageID = id
                    continue
                }
                if id <= lastSeenMessageID { continue }
                lastSeenMessageID = id

                let content = (msg["content"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .lowercased()

                if content == "/start" {
                    startLoop(source: "/start")
                } else if content.hasPrefix("/start ") {
                    let parts = content.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
                    if parts.count >= 2 {
                        channelID = parts[1]
                    }
                    startLoop(source: "/start target")
                } else if content == "/stop" {
                    stopLoop(source: "/stop")
                }
            }
        } catch {}
    }

    private func ensureTickerAlive() {
        guard isRunning else { return }
        if let existing = tickerTask, !existing.isCancelled {
            return
        }
        tickerTask = Task { @MainActor in
            while !Task.isCancelled && isRunning {
                await checkAndSendIfDue()
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    private func startLoop(source: String) {
        guard canRunWithTokenOnly else { return }
        if isRunning { return }
        dismissKeyboard()
        requestNotificationPermissionIfNeeded()
        isRunning = true
        nextRunAt = Date()
        addLog("Loop started (\(source))")
        ensureTickerAlive()
        Task { @MainActor in
            await checkAndSendIfDue()
        }
    }

    private func stopLoop(source: String) {
        tickerTask?.cancel()
        tickerTask = nil
        isRunning = false
        nextRunAt = nil
        endBackgroundTaskIfNeeded()
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dvd_discord_tick"])
        addLog("Loop stopped (\(source))")
    }

    private func sendOnceNow() {
        guard canRunWithTokenOnly, !isSendingNow else { return }
        dismissKeyboard()
        isSendingNow = true
        Task { @MainActor in
            defer { isSendingNow = false }
            await performSingleSend(scheduleNext: false)
        }
    }

    @MainActor
    private func checkAndSendIfDue() async {
        guard isRunning, !isSendingNow, let target = nextRunAt else { return }
        guard Date() >= target else { return }

        isSendingNow = true
        defer { isSendingNow = false }
        await performSingleSend(scheduleNext: true)
    }

    @MainActor
    private func resolveTargetChannelID(authValue: String) async -> String? {
        let manual = cleanedChannelID
        if !manual.isEmpty {
            return manual
        }

        if let dmChannel = await fetchFirstUserChannel(authValue: authValue) {
            channelID = dmChannel
            addLog("Auto-canal găsit: \(dmChannel)")
            return dmChannel
        }

        if let guildChannel = await fetchFirstGuildTextChannel(authValue: authValue) {
            channelID = guildChannel
            addLog("Auto-canal server: \(guildChannel)")
            return guildChannel
        }

        return nil
    }

    private func fetchFirstUserChannel(authValue: String) async -> String? {
        guard let url = URL(string: "https://discord.com/api/v10/users/@me/channels") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue(authValue, forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 10

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let arr = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                return nil
            }
            for item in arr {
                if let id = item["id"] as? String, !id.isEmpty {
                    return id
                }
            }
        } catch {}
        return nil
    }

    private func fetchFirstGuildTextChannel(authValue: String) async -> String? {
        guard let guildsURL = URL(string: "https://discord.com/api/v10/users/@me/guilds") else { return nil }
        var gReq = URLRequest(url: guildsURL)
        gReq.httpMethod = "GET"
        gReq.setValue(authValue, forHTTPHeaderField: "Authorization")
        gReq.timeoutInterval = 10

        do {
            let (gData, gResp) = try await URLSession.shared.data(for: gReq)
            guard let gHttp = gResp as? HTTPURLResponse, (200...299).contains(gHttp.statusCode),
                  let guilds = try JSONSerialization.jsonObject(with: gData) as? [[String: Any]],
                  let firstGuild = guilds.first,
                  let guildID = firstGuild["id"] as? String else {
                return nil
            }

            guard let chURL = URL(string: "https://discord.com/api/v10/guilds/\(guildID)/channels") else { return nil }
            var cReq = URLRequest(url: chURL)
            cReq.httpMethod = "GET"
            cReq.setValue(authValue, forHTTPHeaderField: "Authorization")
            cReq.timeoutInterval = 10

            let (cData, cResp) = try await URLSession.shared.data(for: cReq)
            guard let cHttp = cResp as? HTTPURLResponse, (200...299).contains(cHttp.statusCode),
                  let channels = try JSONSerialization.jsonObject(with: cData) as? [[String: Any]] else {
                return nil
            }

            for ch in channels {
                let type = ch["type"] as? Int ?? -
