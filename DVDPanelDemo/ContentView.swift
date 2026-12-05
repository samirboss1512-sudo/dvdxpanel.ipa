import SwiftUI

private enum LogoPalette: String, CaseIterable, Identifiable {
    case rainbow = "Rainbow"
    case red = "Ruby"
    case blue = "Ocean"
    case green = "Mint"
    case purple = "Violet"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .rainbow: .white
        case .red: Color(red: 1.00, green: 0.29, blue: 0.35)
        case .blue: Color(red: 0.27, green: 0.66, blue: 1.00)
        case .green: Color(red: 0.26, green: 0.91, blue: 0.65)
        case .purple: Color(red: 0.72, green: 0.48, blue: 1.00)
        }
    }
}

struct ContentView: View {
    @State private var isPlaying = true
    @State private var startedAt = Date()
    @State private var pausedAt: Date?
    @State private var totalPausedTime: TimeInterval = 0
    @State private var speed = 1.0
    @State private var palette: LogoPalette = .rainbow
    @State private var hitCount = 0

    private let logoSize = CGSize(width: 156, height: 94)

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 18)

            GeometryReader { geometry in
                let canvasSize = geometry.size
                let now = isPlaying ? Date() : (pausedAt ?? Date())
                let elapsed = max(0, now.timeIntervalSince(startedAt) - totalPausedTime)
                let x = reflectedPosition(
                    start: canvasSize.width / 2,
                    velocity: 150 * speed,
                    minimum: logoSize.width / 2 + 12,
                    maximum: canvasSize.width - logoSize.width / 2 - 12,
                    elapsed: elapsed
                )
                let y = reflectedPosition(
                    start: canvasSize.height / 2,
                    velocity: 105 * speed,
                    minimum: logoSize.height / 2 + 12,
                    maximum: canvasSize.height - logoSize.height / 2 - 12,
                    elapsed: elapsed
                )

                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Color(red: 0.055, green: 0.065, blue: 0.09))
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.08), lineWidth: 1)

                    GridPattern()
                        .stroke(.white.opacity(0.035), lineWidth: 1)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

                    DVDLogo(color: logoColor(at: hitCount))
                        .frame(width: logoSize.width, height: logoSize.height)
                        .position(x: x, y: y)
                        .shadow(color: logoColor(at: hitCount).opacity(0.24), radius: 24)

                    VStack {
                        Spacer()
                        HStack(spacing: 7) {
                            Circle()
                                .fill(isPlaying ? Color.green : Color.orange)
                                .frame(width: 7, height: 7)
                            Text(isPlaying ? "SCREEN SAVER ACTIVE" : "PAUSED")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .tracking(1.4)
                                .foregroundStyle(.white.opacity(0.42))
                        }
                        .padding(.bottom, 18)
                    }
                }
                .clipped()
            }
            .padding(.horizontal, 18)
            .layoutPriority(1)

            controls
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 24)
        }
        .background(Color(red: 0.035, green: 0.04, blue: 0.055).ignoresSafeArea())
        .foregroundStyle(.white)
        .onReceive(Timer.publish(every: 0.08, on: .main, in: .common).autoconnect()) { _ in
            guard isPlaying else { return }
            let now = Date()
            let elapsed = now.timeIntervalSince(startedAt) - totalPausedTime
            let size = UIScreen.main.bounds.size
            let x = reflectedPosition(start: size.width / 2, velocity: 150 * speed,
                                      minimum: logoSize.width / 2 + 12,
                                      maximum: size.width - logoSize.width / 2 - 12,
                                      elapsed: elapsed)
            let y = reflectedPosition(start: size.height / 2, velocity: 105 * speed,
                                      minimum: logoSize.height / 2 + 12,
                                      maximum: size.height - logoSize.height / 2 - 12,
                                      elapsed: elapsed)
            if x <= logoSize.width / 2 + 13 || x >= size.width - logoSize.width / 2 - 13 {
                hitCount += 1
            }
            if y <= logoSize.height / 2 + 13 || y >= size.height - logoSize.height / 2 - 13 {
                hitCount += 1
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("DVD PANEL")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(2.2)
                    .foregroundStyle(.white.opacity(0.48))
                Text("The classic, in motion.")
                    .font(.system(size: 21, weight: .semibold, design: .rounded))
            }
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.cyan)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.06), in: Circle())
        }
    }

    private var controls: some View {
        VStack(spacing: 18) {
            HStack {
                Label("DISPLAY", systemImage: "slider.horizontal.3")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.45))
                Spacer()
                Text("\(hitCount) BOUNCES")
                    .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.35))
            }

            HStack(spacing: 12) {
                Button(action: togglePlayback) {
                    Label(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(Color.black.opacity(0.85))
                }
                .buttonStyle(.plain)

                Button(action: reset) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 48, height: 48)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Reset animation")
            }

            HStack(spacing: 12) {
                Image(systemName: "hare")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                Slider(value: $speed, in: 0.4...2.4, step: 0.1)
                    .tint(.cyan)
                Image(systemName: "rabbit")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                Text(String(format: "%.1fx", speed))
                    .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 35, alignment: .trailing)
            }

            HStack {
                Text("COLOR")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.45))
                Spacer()
                ForEach(LogoPalette.allCases) { option in
                    Button {
                        palette = option
                    } label: {
                        Circle()
                            .fill(option == .rainbow ? LinearGradient(colors: [.cyan, .purple, .pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing) : LinearGradient(colors: [option.color, option.color], startPoint: .top, endPoint: .bottom))
                            .frame(width: 23, height: 23)
                            .overlay(Circle().strokeBorder(.white.opacity(palette == option ? 0.9 : 0), lineWidth: 2).padding(-4))
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.rawValue)
                    .accessibilityAddTraits(palette == option ? .isSelected : [])
                }
            }
        }
        .padding(16)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.06), lineWidth: 1))
    }

    private func togglePlayback() {
        if isPlaying {
            pausedAt = Date()
            isPlaying = false
        } else {
            if let pausedAt {
                totalPausedTime += Date().timeIntervalSince(pausedAt)
            }
            self.pausedAt = nil
            isPlaying = true
        }
    }

    private func reset() {
        startedAt = Date()
        totalPausedTime = 0
        pausedAt = isPlaying ? nil : Date()
        hitCount = 0
    }

    private func logoColor(at bounce: Int) -> Color {
        guard palette == .rainbow else { return palette.color }
        let colors: [Color] = [.cyan, .pink, .orange, .green, .purple, .blue]
        return colors[(bounce / 2) % colors.count]
    }

    private func reflectedPosition(start: CGFloat, velocity: CGFloat, minimum: CGFloat, maximum: CGFloat, elapsed: TimeInterval) -> CGFloat {
        guard maximum > minimum else { return (minimum + maximum) / 2 }
        let range = maximum - minimum
        let period = 2 * range
        let raw = (start - minimum + velocity * elapsed).truncatingRemainder(dividingBy: period)
        let phase = raw >= 0 ? raw : raw + period
        return minimum + (phase <= range ? phase : period - phase)
    }
}

private struct DVDLogo: View {
    let color: Color

    var body: some View {
        VStack(spacing: -8) {
            Text("DVD")
                .font(.system(size: 57, weight: .black, design: .rounded))
                .tracking(-5)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text("VIDEO")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(5.5)
                .padding(.leading, 5)
        }
        .foregroundStyle(color)
        .overlay(alignment: .bottom) {
            Ellipse()
                .stroke(color.opacity(0.75), lineWidth: 2)
                .frame(width: 142, height: 12)
                .offset(y: 8)
        }
    }
}

private struct GridPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        stride(from: 0, through: rect.width, by: 28).forEach { x in
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        stride(from: 0, through: rect.height, by: 28).forEach { y in
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        return path
    }
}

#Preview {
    ContentView()
}
