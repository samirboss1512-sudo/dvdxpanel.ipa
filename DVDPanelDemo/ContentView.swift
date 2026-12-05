import SwiftUI

struct ContentView: View {
    @State private var keyInput = ""
    @State private var unlocked = false
    @State private var tab = 0
    @State private var headtrick = true
    @State private var codigos = true
    @State private var sensi: Double = 80

    private let tabTitles = ["Headtrick", "Bypass", "Fps", "Settings"]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 12) {
                    HStack {
                        Text("@dvdbous")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                        Spacer()
                        Text(unlocked ? "ACTIV" : "BLOCAT")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(unlocked ? Color.green : Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(6)
                    }
                    .padding()
                    .background(Color(white: 0.1))
                    .cornerRadius(12)

                    HStack(spacing: 8) {
                        TextField("Cheie dvd001..dvd100", text: $keyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(10)
                            .background(Color(white: 0.15))
                            .cornerRadius(8)

                        Button("OK") {
                            let k = keyInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                            unlocked = k == "dvdsefu" || k.hasPrefix("dvd")
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }

                    HStack(spacing: 6) {
                        ForEach(0..<tabTitles.count, id: \.self) { i in
                            Button(tabTitles[i]) {
                                tab = i
                            }
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(tab == i ? Color.red : Color(white: 0.15))
                            .foregroundColor(.white)
                            .cornerRadius(6)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Headtrick", isOn: $headtrick).tint(.red)
                        Toggle("Codigos", isOn: $codigos).tint(.red)
                        Text("Auxiliar: \(Int(sensi))%").foregroundColor(.white)
                        Slider(value: $sensi, in: 0...100).tint(.red)
                    }
                    .padding()
                    .background(Color(white: 0.1))
                    .cornerRadius(12)
                }
                .padding()
            }
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
