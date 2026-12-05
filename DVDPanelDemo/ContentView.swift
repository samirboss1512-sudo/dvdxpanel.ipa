import SwiftUI

struct PanelModule: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let logCommand: String
    var isEnabled: Bool
}

struct ContentView: View {
    @State private var keyInput: String = ""
    @State private var isUnlocked: Bool = false
    @State private var authMessage: String = "Introdu cheia pentru a debloca panoul"
    @State private var selectedMode: String = "FF Normal"
    @State private var logs: [String] = [
        "[BOOT] dvdsefu control interface initialized",
        "[READY] Waiting for key verification..."
    ]

    @State private var modules: [PanelModule] = [
        PanelModule(
            title: "Sensibilitate Stabilă",
            subtitle: "Profil local de control al sensibilității",
            logCommand: "profile.sens.apply(mode='stable')",
            isEnabled: false
        ),
        PanelModule(
            title: "Curbă Drag UI",
            subtitle: "Preset vizual de răspuns la glisare",
            logCommand: "ui.drag_curve.set(preset='smooth')",
            isEnabled: false
        ),
        PanelModule(
            title: "Asistență Vizuală Țintă",
            subtitle: "Indicator vizual local în panou",
            logCommand: "hud.target_indicator.toggle()",
            isEnabled: false
        ),
        PanelModule(
            title: "Radar Local UI",
            subtitle: "Afișare markere demonstrative pe ecran",
            logCommand: "hud.markers.render(radius='local')",
            isEnabled: false
        ),
        PanelModule(
            title: "Stabilizare Mișcare",
            subtitle: "Ajustare parametru local de amortizare",
            logCommand: "motion.dampening.tune(level='med')",
            isEnabled: false
        ),
        PanelModule(
            title: "Semnal Vizual Distanță",
            subtitle: "Preset grafic de contrast în interfață",
            logCommand: "gfx.contrast_hint.enable()",
            isEnabled: false
        ),
        PanelModule(
            title: "Mod FPS Fluid",
            subtitle: "Reduce animațiile grele din panou",
            logCommand: "ui.animations.throttle(target='60fps')",
            isEnabled: false
        ),
        PanelModule(
            title: "Răspuns Atingere Rapid",
            subtitle: "Optimizare locală a gesturilor în view",
            logCommand: "touch.gesture_latency.optimize()",
            isEnabled: false
        )
    ]

    private let modes = ["FF Normal", "FF MAX", "DVD Mode"]
    private let requiredKey = "dvdsefu"

    private var activeCount: Int {
        modules.filter { $0.isEnabled }.count
    }

    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.07)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    headerCard
                    keyAuthCard
                    modeSelectorCard
                    modulesCard
                    consoleCard
                }
                .padding(14)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerCard: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.08))
                .frame(width: 48, height: 48)
                .overlay(
                    Text("DVD")
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text("DVD Panel • dvdsefu")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)

                HStack(spacing: 6) {
                    Circle()
                        .fill(isUnlocked ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(isUnlocked ? "Autentificat • Activ" : "Blocat • Necesită cheie")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
            }

            Spacer()

            Text("\(activeCount)/\(modules.count)")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.08))
                .cornerRadius(8)
                .foregroundColor(.white)
        }
        .padding(12)
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var keyAuthCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(authMessage)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isUnlocked ? .green : .gray)

            HStack(spacing: 8) {
                SecureField("Introdu cheia (ex: dvdsefu)", text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(10)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(8)
                    .foregroundColor(.white)

                Button(action: verifyKey) {
                    Text(isUnlocked ? "Blochează" : "Verifică")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isUnlocked ? Color.red.opacity(0.8) : Color.white)
                        .foregroundColor(isUnlocked ? .white : .black)
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var modeSelectorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("PROFIL / MOD")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.gray)
                Spacer()
                Text(selectedMode.uppercased())
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.gray)
            }

            HStack(spacing: 8) {
                ForEach(modes, id: \.self) { mode in
                    Button(action: {
                        selectedMode = mode
                        appendLog("mode.select('\(mode)') => OK")
                    }) {
                        Text(mode)
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(selectedMode == mode ? Color.white : Color.white.opacity(0.06))
                            .foregroundColor(selectedMode == mode ? .black : .white)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var modulesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("FUNCȚII PRINCIPALE")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.gray)
                Spacer()
                Text(activeCount == 0 ? "DEZACTIVAT" : "\(activeCount) ACTIVE")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.gray)
            }
            .padding(.bottom, 10)

            VStack(spacing: 8) {
                ForEach($modules) { $module in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(module.isEnabled ? Color.green : Color.gray.opacity(0.5))
                                    .frame(width: 7, height: 7)
                                Text(module.title)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                            Text(module.subtitle)
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }

                        Spacer()

                        Toggle("", isOn: Binding(
                            get: { module.isEnabled },
                            set: { newValue in
                                guard isUnlocked else {
                                    authMessage = "Introdu cheia dvdsefu înainte să activezi funcții!"
                                    appendLog("auth.denied(key='\(keyInput)') => LOCKED")
                                    return
                                }
                                module.isEnabled = newValue
                                let status = newValue ? "ON" : "OFF"
                                appendLog("\(module.logCommand) => \(status)")
                            }
                        ))
                        .labelsHidden()
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.03))
                    .cornerRadius(9)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var consoleCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(">_ JURNAL EXECUȚIE")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.gray)
                Spacer()
                Button("Șterge log") {
                    logs.removeAll()
                }
                .font(.system(size: 12))
                .foregroundColor(.gray)
            }

            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(logs.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.green.opacity(0.9))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(10)
            .background(Color.black.opacity(0.55))
            .cornerRadius(8)
        }
        .padding(12)
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private func verifyKey() {
        if isUnlocked {
            isUnlocked = false
            for idx in modules.indices {
                modules[idx].isEnabled = false
            }
            authMessage = "Panou blocat."
            appendLog("session.lock() => OK")
            return
        }

        let clean = keyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean == requiredKey {
            isUnlocked = true
            authMessage = "Autentificare reușită cu cheia dvdsefu!"
            appendLog("auth.verify(key='dvdsefu') => OK")
            appendLog("target = '\(selectedMode)'")
        } else {
            isUnlocked = false
            authMessage = "Cheie greșită. Încearcă dvdsefu."
            appendLog("auth.verify(key='\(clean)') => INVALID")
        }
    }

    private func appendLog(_ text: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let stamp = formatter.string(from: Date())
        logs.append("[\(stamp)] $ \(text)")
    }
}

#Preview {
    ContentView()
}
