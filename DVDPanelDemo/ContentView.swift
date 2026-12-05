import SwiftUI
import AVFoundation

struct ContentView: View {
    private let validKeys: Set<String> = {
        var set = Set<String>(["dvdsefu"])
        for i in 1...100 {
            set.insert(String(format: "dvd%03d", i))
        }
        return set
    }()

    private let keyList: [String] = {
        (1...100).map { String(format: "dvd%03d", i) }
    }()

    private let synthesizer = AVSpeechSynthesizer()

    @State private var keyInput: String = ""
    @State private var selectedKey: String = "dvd001"
    @State private var isUnlocked: Bool = false
    @State private var statusMessage: String = "LOCKED • ENTER DVD KEY"

    // Patch-uri
    @State private var aimDrag: Bool = false
    @State private var aimNeck: Bool = false
    @State private var antenna: Bool = false
    @State private var fps144: Bool = false
    @State private var aimBody: Bool = false
    @State private var modSkin: Bool = false
    @State private var magic: Bool = false

    // Animație și jurnal
    @State private var starOffset: CGFloat = 0
    @State private var logs: [String] = [
        "[BOOT] DVD EXTERNAL ready (100 dvd keys)",
        "[LOCK] Enter dvd001..dvd100 or dvdsefu"
    ]

    private let tickTimer = Timer.publish(every: 0.08, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.05, blue: 0.07)
                .ignoresSafeArea()

            fallingStarsLayer
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    headerView
                    deviceStatusCard
                    keyAuthCard
                    keyQuickSelectCard
                    patchOptionsGrid
                    launchAndActionButtons
                    consoleCard
                }
                .padding(14)
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(tickTimer) { _ in
            starOffset += 3.5
            if starOffset > 280 {
                starOffset = 0
            }
        }
    }

    private var fallingStarsLayer: some View {
        GeometryReader { geo in
            ForEach(0..<30, id: \.self) { idx in
                let xPos = CGFloat((idx * 53) % max(Int(geo.size.width), 120))
                let baseY = CGFloat((idx * 41) % 280)
                let yPos = (baseY + starOffset).truncatingRemainder(dividingBy: max(geo.size.height, 240))
                Circle()
                    .fill(idx % 4 == 0 ? Color(red: 0.0, green: 0.8, blue: 1.0).opacity(0.7) : Color.white.opacity(0.5))
                    .frame(width: idx % 3 == 0 ? 3 : 1.5, height: idx % 3 == 0 ? 3 : 1.5)
                    .position(x: xPos, y: yPos)
            }
        }
        .allowsHitTesting(false)
    }

    private var headerView: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 58, height: 58)
                Text("DVD")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundColor(Color(red: 0.0, green: 0.8, blue: 1.0))
            }
            .overlay(Circle().stroke(Color(red: 0.0, green: 0.8, blue: 1.0), lineWidth: 2))

            VStack(alignment: .leading, spacing: 2) {
                Text("DVD EXTERNAL")
                    .font(.system(size: 20, weight: .black))
                    .foregroundColor(.white)
                Text("PATCH CONTROL CENTER")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(Color(red: 0.0, green: 0.8, blue: 1.0))
                Text("@dvdbous")
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }

            Spacer()

            Button(action: {
                triggerFeedback()
                speak("Settings")
                appendLog("ui.settings() => OK")
            }) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundColor(Color(red: 0.0, green: 0.8, blue: 1.0))
                    .padding(10)
                    .background(Color.blue.opacity(0.15))
                    .clipShape(Circle())
            }
        }
    }

    private var deviceStatusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🛡️ DEVICE STATUS")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(Color(red: 0.0, green: 0.8, blue: 1.0))
                .padding(.bottom, 4)

            HStack {
                Image(systemName: "applelogo")
                    .foregroundColor(.white)
                Text("iOS")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("27.2.0")
                    .font(.system(size: 13, design: .monospaced))
            }

            HStack {
                Image(systemName: "iphone")
                    .foregroundColor(.white)
                Text("Device")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("For All iOS")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(Color(red: 0.0, green: 0.8, blue: 1.0))
            }

            HStack {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(isUnlocked ? .green : .red)
                Text("Support")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(isUnlocked ? "ACTIVE" : "LOCK")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(isUnlocked ? .green : .red)
            }
        }
        .padding(12)
        .background(Color(red: 0.06, green: 0.09, blue: 0.12).opacity(0.9))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.0, green: 0.6, blue: 0.8).opacity(0.4), lineWidth: 1))
    }

    private var keyAuthCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("KEY ACCESS (100 DVD KEYS)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.gray)
                Spacer()
                Text(isUnlocked ? "UNLOCKED" : "LOCKED")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(isUnlocked ? .green : .red)
            }

            HStack(spacing: 8) {
                TextField("ex: dvd001 or dvdsefu", text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 13, design: .monospaced))
                    .padding(10)
                    .background(Color.black.opacity(0.5))
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.3), lineWidth: 1))

                Button(action: verifyAndToggleKey) {
                    Text(isUnlocked ? "Lock" : "Activate")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isUnlocked ? Color.gray.opacity(0.4) : Color(red: 0.0, green: 0.6, blue: 0.8))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.06, green: 0.09, blue: 0.12).opacity(0.9))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.0, green: 0.6, blue: 0.8).opacity(0.3), lineWidth: 1))
    }

    private var keyQuickSelectCard: some View {
        HStack(spacing: 8) {
            Picker("DVD Key", selection: $selectedKey) {
                ForEach(keyList, id: \.self) { k in
                    Text(k).tag(k)
                }
            }
            .pickerStyle(.menu)
            .tint(.white)

            Spacer()

            Button(action: {
                triggerFeedback()
                keyInput = selectedKey
                UIPasteboard.general.string = selectedKey
                speak("Key selected")
                appendLog("selected: \(selectedKey)")
            }) {
                Text("Use Key")
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.blue.opacity(0.3))
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
        }
        .padding(12)
        .background(Color(red: 0.06, green: 0.09, blue: 0.12).opacity(0.9))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.0, green: 0.6, blue: 0.8).opacity(0.25), lineWidth: 1))
    }

    private var patchOptionsGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("⚡ PATCH OPTIONS")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(Color(red: 0.0, green: 0.8, blue: 1.0))
                Spacer()
                Text("SELECT TO ENABLE")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.gray)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                patchCard(title: "Aim Drag", isOn: $aimDrag)
                patchCard(title: "Aim Neck", isOn: $aimNeck)
                patchCard(title: "Antenna", isOn: $antenna)
                patchCard(title: "144 FPS", isOn: $fps144)
                patchCard(title: "Aim Body", isOn: $aimBody)
                patchCard(title: "Mod Skin", isOn: $modSkin)
                patchCard(title: "Magic", isOn: $magic)
            }

            Text("🔵 READY — \(statusMessage)")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.top, 4)
        }
    }

    private func patchCard(title: String, isOn: Binding<Bool>) -> some View {
        Button(action: {
            guard isUnlocked else {
                speak("Locked")
                appendLog("access denied: key required")
                return
            }
            triggerFeedback()
            isOn.wrappedValue.toggle()
            speak(isOn.wrappedValue ? "\(title) on" : "\(title) off")
            appendLog("\(title): \(isOn.wrappedValue ? "ENABLED" : "DISABLED")")
        }) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(isOn.wrappedValue ? Color(red: 0.0, green: 0.8, blue: 1.0) : .gray)
                    Spacer()
                    Text(isOn.wrappedValue ? "ON" : "OFF")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(isOn.wrappedValue ? Color(red: 0.0, green: 0.8, blue: 1.0) : .gray)
                }

                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)

                Text("FREE FIRE • NORMAL")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.gray)

                Text(isOn.wrappedValue ? "● PATCH ACTIVE" : "● ACTIVATE PATCH")
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundColor(isOn.wrappedValue ? .green : .gray)
            }
            .padding(10)
            .background(Color(red: 0.05, green: 0.08, blue: 0.12).opacity(0.9))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isOn.wrappedValue ? Color(red: 0.0, green: 0.8, blue: 1.0) : Color.blue.opacity(0.15), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private var launchAndActionButtons: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button(action: {
                    guard isUnlocked else {
                        speak("Locked")
                        return
                    }
                    triggerFeedback()
                    speak("Launching")
                    appendLog("launch: Free Fire Normal [local]")
                }) {
                    VStack(alignment: .leading, spacing: 2) {
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(.white)
                        Text("FF NORMAL")
                            .font(.system(size: 12, weight: .bold))
                        Text("Free Fire Normal")
                            .font(.system(size: 9))
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.3), lineWidth: 1))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Image(systemName: "lock.fill")
                        .foregroundColor(.gray)
                    Text("FF MAX")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.gray)
                    Text("Locked • Coming Soon")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }

            Button(action: {
                triggerFeedback()
                speak("Cache cleared")
                appendLog("action: Clean Cache & Temp (OK)")
            }) {
                HStack {
                    Image(systemName: "trash")
                    Text("Clean Cache & Temp")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(Color.red.opacity(0.2))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.red.opacity(0.35), lineWidth: 1))
            }
        }
    }

    private var consoleCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(">_ LIVE LOG")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            ForEach(Array(logs.suffix(4).enumerated()), id: \.offset) { _, log in
                Text(log)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(10)
        .background(Color.black.opacity(0.8))
        .cornerRadius(10)
    }

    private func verifyAndToggleKey() {
        triggerFeedback()

        if isUnlocked {
            isUnlocked = false
            statusMessage = "LOCKED • ENTER DVD KEY"
            speak("Locked")
            appendLog("action: auth.locked()")
            return
        }

        let cleanInput = keyInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if validKeys.contains(cleanInput) {
            isUnlocked = true
            statusMessage = "ACTIVE • \(cleanInput.uppercased())"
            speak("Unlocked")
            appendLog("auth: ok(key='\(cleanInput)')")
        } else {
            isUnlocked = false
            statusMessage = "INVALID KEY"
            speak("Invalid key")
            appendLog("auth: fail(key='\(cleanInput)')")
        }
    }

    private func speak(_ text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.54
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }

    private func triggerFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }

    private func appendLog(_ entry: String) {
        logs.append("[LOG] \(entry)")
    }
}

#Preview {
    ContentView()
}
