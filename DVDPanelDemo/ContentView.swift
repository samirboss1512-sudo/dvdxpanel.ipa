import SwiftUI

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

    @State private var keyInput: String = ""
    @State private var selectedKey: String = "dvd001"
    @State private var isUnlocked: Bool = false
    @State private var statusText: String = "BLOCAT • INTRODU O CHEIE DVD"
    @State private var selectedTab: Int = 0
    @State private var codigosEnabled: Bool = true
    @State private var headtrickEnabled: Bool = true
    @State private var bypassEnabled: Bool = false
    @State private var fpsBoostEnabled: Bool = true
    @State private var regularAux: Double = 78
    @State private var sensiMode: String = "Sensi Alta"
    @State private var aimType: String = "Precisa"
    @State private var starOffset: CGFloat = 0
    @State private var logs: [String] = [
        "[INIT] @dvdbous panel ready (100 dvd keys)",
        "[LOCK] Use dvd001..dvd100 or dvdsefu"
    ]

    private let tabs = ["Headtrick", "Bypass", "Fps", "Settings"]
    private let sensiOptions = ["Sensi Alta", "Sensi Baixa", "Sensi Media"]
    private let tickTimer = Timer.publish(every: 0.08, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.04, blue: 0.05)
                .ignoresSafeArea()

            starsLayer
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    profileHeader
                    keyBox
                    panelBox
                    keyPickerBox
                    logBox
                }
                .padding(14)
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(tickTimer) { _ in
            starOffset += 3
            if starOffset > 240 {
                starOffset = 0
            }
        }
    }

    private var starsLayer: some View {
        GeometryReader { geo in
            ForEach(0..<24, id: \.self) { i in
                let xPos = CGFloat((i * 47) % max(Int(geo.size.width), 100))
                let baseY = CGFloat((i * 37) % 240)
                let yPos = (baseY + starOffset).truncatingRemainder(dividingBy: max(geo.size.height, 200))
                Circle()
                    .fill(Color.white.opacity(i % 2 == 0 ? 0.65 : 0.35))
                    .frame(width: i % 3 == 0 ? 3.5 : 2, height: i % 3 == 0 ? 3.5 : 2)
                    .position(x: xPos, y: yPos)
            }
        }
        .allowsHitTesting(false)
    }

    private var profileHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.25))
                    .frame(width: 54, height: 54)
                Text("DVD")
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
            }
            .overlay(Circle().stroke(Color.red, lineWidth: 2))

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
                    .foregroundColor(isUnlocked ? .green : .red)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.8), lineWidth: 1.5))
    }

    private var keyBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CHEIE ACCES (100 CHEI DVD)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)

            HStack(spacing: 8) {
                TextField("ex: dvd001", text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 13, design: .monospaced))
                    .padding(10)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(8)

                Button(action: checkKey) {
                    Text(isUnlocked ? "Blochează" : "Activează")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isUnlocked ? Color.gray.opacity(0.4) : Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.5), lineWidth: 1))
    }

    private var panelBox: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PAINEL HEATRICK VIP @dvdbous")
                .font(.system(size: 14, weight: .black))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.red.opacity(0.85))
                .cornerRadius(8)

            HStack(spacing: 6) {
                ForEach(0..<tabs.count, id: \.self) { idx in
                    Button(action: {
                        selectedTab = idx
                        pushLog("tab -> \(tabs[idx])")
                    }) {
                        Text(tabs[idx])
                            .font(.system(size: 11, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selectedTab == idx ? Color.red : Color.red.opacity(0.25))
                            .foregroundColor(.white)
                            .cornerRadius(6)
                    }
                }
            }

            if selectedTab == 0 {
                VStack(alignment: .leading, spacing: 10) {
                    toggleItem("Codigos", isOn: $codigosEnabled)
                    toggleItem("Headtrick", isOn: $headtrickEnabled)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Regular % Auxiliar: \(Int(regularAux))%")
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                        Slider(value: $regularAux, in: 0...100, step: 1)
                            .tint(.red)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Modo Sensi:")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                        Picker("Modo Sensi", selection: $sensiMode) {
                            ForEach(sensiOptions, id: \.self) { opt in
                                Text(opt).tag(opt)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.white)
                        .padding(8)
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(6)
                    }

                    HStack(spacing: 16) {
                        aimOption("Precisa")
                        aimOption("Rapida")
                    }
                }
            } else if selectedTab == 1 {
                toggleItem("Session Guard (Local)", isOn: $bypassEnabled)
            } else if selectedTab == 2 {
                toggleItem("UI Smooth Frame Preset", isOn: $fpsBoostEnabled)
            } else {
                Text("Profil: @dvdbous • 100 chei (dvd001 - dvd100)")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.gray)
            }
        }
        .padding(12)
        .background(Color(red: 0.08, green: 0.08, blue: 0.1))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.red, lineWidth: 2))
    }

    private func toggleItem(_ title: String, isOn: Binding<Bool>) -> some View {
        Button(action: {
            guard isUnlocked else {
                statusText = "DEBLOCHEAZĂ CU O CHEIE DVD"
                return
            }
            isOn.wrappedValue.toggle()
            pushLog("\(title): \(isOn.wrappedValue ? "ON" : "OFF")")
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

    private func aimOption(_ title: String) -> some View {
        Button(action: {
            guard isUnlocked else {
                statusText = "DEBLOCHEAZĂ CU O CHEIE DVD"
                return
            }
            aimType = title
            pushLog("mira: \(title)")
        }) {
            HStack(spacing: 8) {
                Circle()
                    .stroke(Color.white, lineWidth: 1.5)
                    .frame(width: 18, height: 18)
                    .overlay(
                        Circle()
                            .fill(aimType == title ? Color.red : Color.clear)
                            .frame(width: 10, height: 10)
                    )
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
    }

    private var keyPickerBox: some View {
        HStack(spacing: 8) {
            Picker("Cheie DVD", selection: $selectedKey) {
                ForEach(keyList, id: \.self) { item in
                    Text(item).tag(item)
                }
            }
            .pickerStyle(.menu)
            .tint(.white)

            Spacer()

            Button(action: {
                keyInput = selectedKey
                pushLog("selected: \(selectedKey)")
            }) {
                Text("Folosește")
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
        }
        .padding(12)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.5), lineWidth: 1))
    }

    private var logBox: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(logs.suffix(4).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(10)
        .background(Color.black.opacity(0.75))
        .cornerRadius(10)
    }

    private func checkKey() {
        if isUnlocked {
            isUnlocked = false
            statusText = "BLOCAT • INTRODU O CHEIE DVD"
            pushLog("locked")
            return
        }

        let clean = keyInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if validKeys.contains(clean) {
            isUnlocked = true
            statusText = "ACTIV • \(clean)"
            pushLog("auth ok: \(clean)")
        } else {
            isUnlocked = false
            statusText = "CHEIE INVALIDĂ (dvd001..dvd100)"
            pushLog("auth fail: \(clean)")
        }
    }

    private func pushLog(_ msg: String) {
        logs.append("[LOG] \(msg)")
    }
}

#Preview {
    ContentView()
}
