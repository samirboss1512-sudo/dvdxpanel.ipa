import SwiftUI

private struct FallingStar: Identifiable {
    let id: Int
    let xFraction: Double
    let speed: Double
    let size: Double
    let phase: Double
}

struct ContentView: View {
    // 100 de chei care încep cu "dvd" (dvd001 .. dvd100) + dvdsefu
    private let validKeys: Set<String> = {
        var keys = Set<String>(["dvdsefu"])
        for i in 1...100 {
            keys.insert(String(format: "dvd%03d", i))
        }
        return keys
    }()

    private let sampleKeysList: [String] = {
        (1...100).map { String(format: "dvd%03d", i) }
    }()

    private let stars: [FallingStar] = (0..<42).map { idx in
        let seed1 = Double((idx * 73 + 19) % 100) / 100.0
        let seed2 = Double((idx * 41 + 7) % 100) / 100.0
        let seed3 = Double((idx * 29 + 13) % 100) / 100.0
        return FallingStar(
            id: idx,
            xFraction: seed1,
            speed: 0.08 + seed2 * 0.16,
            size: 1.5 + seed3 * 2.5,
            phase: seed1
        )
    }

    @State private var keyInput: String = ""
    @State private var isUnlocked: Bool = false
    @State private var statusText: String = "BLOCAT • INTRODU O CHEIE DVD"
    @State private var selectedTab: Int = 0 // 0: Headtrick, 1: Bypass, 2: Fps, 3: Settings
    @State private var codigosEnabled: Bool = true
    @State private var headtrickEnabled: Bool = true
    @State private var bypassEnabled: Bool = false
    @State private var fpsBoostEnabled: Bool = true
    @State private var regularAux: Double = 78
    @State private var sensiMode: String = "Sensi Alta"
    @State private var aimType: String = "Precisa"
    @State private var copiedKey: String = "dvd001"
    @State private var logs: [String] = [
        "[INIT] @dvdbous panel loaded (100 dvd keys ready)",
        "[LOCK] Enter a key starting with 'dvd' (e.g. dvd001 or dvdsefu)"
    ]

    private let tabs = ["Headtrick", "Bypass", "Fps", "Settings"]
    private let sensiOptions = ["Sensi Alta", "Sensi Baixa", "Sensi Media"]

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.04, blue: 0.05)
                .ignoresSafeArea()

            fallingStarsBackground
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    topProfileBanner
                    keyCard
                    mainPanelCard
                    keysPreviewCard
                    consoleCard
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
        }
        .preferredColorScheme(.dark)
    }

    // Fundal animat cu stele care pică
    private var fallingStarsBackground: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                for star in stars {
                    let progress = (t * star.speed + star.phase).truncatingRemainder(dividingBy: 1.0)
                    let y = progress * size.height
                    let x = (star.xFraction + sin(t * 0.8 + star.phase * 10) * 0.025) * size.width
                    let rect = CGRect(x: x, y: y, width: star.size, height: star.size)
                    context.opacity = 0.35 + 0.65 * sin(progress * .pi)
                    context.fill(Path(ellipseIn: rect), with: .color(.white))
                }
            }
        }
        .allowsHitTesting(false)
    }

    // Profil deasupra panoului
    private var topProfileBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.red, Color(red: 0.35, green: 0.0, blue: 0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)

                // Înlocuiește cu Image("dvdAvatar") după ce adaugi poza în Assets.xcassets
                Text("DVD")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
            }
            .overlay(
                Circle()
                    .stroke(Color.red.opacity(0.9), lineWidth: 2)
            )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("@dvdbous")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(.white)

                    Text("VIP")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(4)
                }

                Text(statusText)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(isUnlocked ? .green : Color.red.opacity(0.9))
            }

            Spacer()
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11).opacity(0.92))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.75), lineWidth: 1.5)
                .shadow(color: Color.red.opacity(0.45), radius: 8)
        )
    }

    // Verificare cheie DVD
    private var keyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CHEIE ACCES (100 CHEI DVD)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
                Spacer()
                Text(isUnlocked ? "DEBLOCAT" : "BLOCAT")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(isUnlocked ? .green : .red)
            }

            HStack(spacing: 8) {
                TextField("ex: dvd001 ... dvd100", text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 13, design: .monospaced))
                    .padding(10)
                    .background(Color.black.opacity(0.65))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.red.opacity(0.5), lineWidth: 1)
                    )

                Button(action: unlockWithKey) {
                    Text(isUnlocked ? "Blochează" : "Activează")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isUnlocked ? Color.gray.opacity(0.35) : Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11).opacity(0.92))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.55), lineWidth: 1)
        )
    }

    // Panoul principal stil roșu-negru
    private var mainPanelCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PAINEL HEATRICK VIP @dvdbous")
                .font(.system(size: 15, weight: .black))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.85, green: 0.05, blue: 0.12), Color(red: 0.55, green: 0.0, blue: 0.06)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .cornerRadius(8)

            // Tab-uri superioare
            HStack(spacing: 6) {
                ForEach(Array(tabs.enumerated()), id: \.offset) { idx, title in
                    Button(action: {
                        selectedTab = idx
                        addLog("tab.open('\(title)') => OK")
                    }) {
                        Text(title)
                            .font(.system(size: 11, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selectedTab == idx ? Color.red : Color(red: 0.45, green: 0.02, blue: 0.05))
                            .foregroundColor(.white)
                            .cornerRadius(6)
                    }
                }
            }

            if selectedTab == 0 {
                headtrickControls
            } else if selectedTab == 1 {
                bypassControls
            } else if selectedTab == 2 {
                fpsControls
            } else {
                settingsControls
            }
        }
        .padding(12)
        .background(Color(red: 0.07, green: 0.07, blue: 0.09).opacity(0.94))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.red, lineWidth: 2)
                .shadow(color: Color.red.opacity(0.6), radius: 10)
        )
    }

    private var headtrickControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            checkRow(title: "Codigos", isOn: $codigosEnabled)
            checkRow(title: "Headtrick", isOn: $headtrickEnabled)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Regular % Auxiliar:")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(Int(regularAux))%")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(.red)
                }
                Slider(value: $regularAux, in: 0...100, step: 1)
                    .tint(.red)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Modo Sensi:")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)

                Picker("Modo Sensi", selection: $sensiMode) {
                    ForEach(sensiOptions, id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .tint(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.65))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.blue.opacity(0.7), lineWidth: 1)
                )
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Tipo de Mira:")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)

                HStack(spacing: 20) {
                    radioButton(title: "Precisa", value: "Precisa")
                    radioButton(title: "Rapida", value: "Rapida")
                }
            }
        }
    }

    private var bypassControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            checkRow(title: "Session Guard (Local)", isOn: $bypassEnabled)
            Text("Rulează doar în interfața locală a aplicației.")
                .font(.system(size: 12))
                .foregroundColor(.gray)
        }
    }

    private var fpsControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            checkRow(title: "UI Smooth Frame Preset", isOn: $fpsBoostEnabled)
            Text("Profil selectat: \(sensiMode) • Auxiliar: \(Int(regularAux))%")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.gray)
        }
    }

    private var settingsControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Utilizator: @dvdbous")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
            Text("Chei active în memorie: 100 (dvd001 - dvd100)")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.gray)
        }
    }

    private func checkRow(title: String, isOn: Binding<Bool>) -> some View {
        Button(action: {
            guard requireUnlocked() else { return }
            isOn.wrappedValue.toggle()
            addLog("\(title.lowercased()).set(\(isOn.wrappedValue ? "ON" : "OFF"))")
        }) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(isOn.wrappedValue ? Color.red : Color.white)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Image(systemName: isOn.wrappedValue ? "checkmark" : "")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    )

                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
    }

    private func radioButton(title: String, value: String) -> some View {
        Button(action: {
            guard requireUnlocked() else { return }
            aimType = value
            addLog("mira.type('\(value)') => OK")
        }) {
            HStack(spacing: 8) {
                Circle()
                    .stroke(Color.white, lineWidth: 1.5)
                    .frame(width: 18, height: 18)
                    .overlay(
                        Circle()
                            .fill(aimType == value ? Color.red : Color.clear)
                            .frame(width: 10, height: 10)
                    )

                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
    }

    // Selector rapid pentru cele 100 de chei dvd001..dvd100
    private var keysPreviewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("LISTĂ CHEI DVD (dvd001 – dvd100)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
                Spacer()
                Text("100 CHEI")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.red)
            }

            HStack(spacing: 8) {
                Picker("Cheie DVD", selection: $copiedKey) {
                    ForEach(sampleKeysList, id: \.self) { k in
                        Text(k).tag(k)
                    }
                }
                .pickerStyle(.menu)
                .tint(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.65))
                .cornerRadius(8)

                Button(action: {
                    keyInput = copiedKey
                    UIPasteboard.general.string = copiedKey
                    addLog("key.selected('\(copiedKey)') => copied")
                }) {
                    Text("Folosește")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.red.opacity(0.85))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11).opacity(0.92))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.45), lineWidth: 1)
        )
    }

    private var consoleCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(">_ LOG")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            ForEach(Array(logs.suffix(5).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.green.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.75))
        .cornerRadius(10)
    }

    private func unlockWithKey() {
        if isUnlocked {
            isUnlocked = false
            statusText = "BLOCAT • INTRODU O CHEIE DVD"
            addLog("session.locked() => OK")
            return
        }

        let clean = keyInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if validKeys.contains(clean) && clean.hasPrefix("dvd") {
            isUnlocked = true
            statusText = "ACTIV • CHEIE VALIDĂ (\(clean))"
            addLog("auth.ok(user='@dvdbous', key='\(clean)')")
        } else {
            isUnlocked = false
            statusText = "CHEIE INVALIDĂ • FOLOSEȘTE dvd001..dvd100"
            addLog("auth.fail(key='\(clean)')")
        }
    }

    private func requireUnlocked() -> Bool {
        if !isUnlocked {
            statusText = "DEBLOCHEAZĂ MAI ÎNTÂI CU O CHEIE DVD"
            addLog("denied: unlock key first")
            return false
        }
        return true
    }

    private func addLog(_ msg: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        logs.append("[\(formatter.string(from: Date()))] \(msg)")
    }
}

#Preview {
    ContentView()
}
