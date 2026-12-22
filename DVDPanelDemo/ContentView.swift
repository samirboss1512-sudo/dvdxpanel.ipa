import SwiftUI

struct ContentView: View {
    @State private var isPlaying = true
    @State private var startDate = Date()
    @State private var pausedElapsed: TimeInterval = 0
    @State private var speed = 1.0
    @State private var selectedColor = 0

    private let logoWidth: CGFloat = 104
    private let logoHeight: CGFloat = 64
    private let colors: [Color] = [.purple, .cyan, .green, .orange, .pink]

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text("DVD PANEL")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .tracking(2)
                Text("A little nostalgia, bouncing in your pocket")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 12)

            GeometryReader { geometry in
                ZStack {
                    Color.black.opacity(0.35)
                    grid

                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isPlaying)) { timeline in
                        let elapsed = elapsedTime(at: timeline.date)
                        let motion = bouncePosition(elapsed: elapsed, in: geometry.size)

                        ZStack(alignment: .topLeading) {
                            Text("DVD")
                                .font(.system(size: 25, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: logoWidth, height: logoHeight)
                                .background(colors[selectedColor].gradient)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 18)
                                        .stroke(.white.opacity(0.65), lineWidth: 2)
                                }
                                .shadow(color: colors[selectedColor].opacity(0.45), radius: 16)
                                .position(
                                    x: motion.origin.x + logoWidth / 2,
                                    y: motion.origin.y + logoHeight / 2
                                )

                            VStack {
                                HStack {
                                    Spacer()
                                    Text("BOUNCES  \(motion.bounces)")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white.opacity(0.75))
                                }
                                Spacer()
                            }
                            .padding(14)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay {
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(.white.opacity(0.1), lineWidth: 1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            controls
        }
        .padding(20)
        .background(Color(red: 0.035, green: 0.045, blue: 0.09).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var grid: some View {
        Canvas { context, size in
            var lines = Path()
            let spacing: CGFloat = 32

            for x in stride(from: CGFloat.zero, through: size.width, by: spacing) {
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: CGFloat.zero, through: size.height, by: spacing) {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
            }

            context.stroke(lines, with: .color(.white.opacity(0.06)), lineWidth: 1)
        }
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Button {
                    togglePlayback()
                } label: {
                    Label(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button {
                    startDate = Date()
                    pausedElapsed = 0
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            HStack(spacing: 12) {
                Text("SPEED")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Slider(value: $speed, in: 0.5...2.5, step: 0.25)
                    .tint(.cyan)
                Text("\(speed, specifier: "%.2f")x")
                    .font(.system(.caption, design: .monospaced))
                    .frame(width: 44, alignment: .trailing)
            }

            HStack(spacing: 14) {
                Text("COLOR")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                ForEach(colors.indices, id: \.self) { index in
                    Button {
                        selectedColor = index
                    } label: {
                        Circle()
                            .fill(colors[index])
                            .frame(width: 24, height: 24)
                            .overlay {
                                Circle().stroke(.white, lineWidth: selectedColor == index ? 2 : 0)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Color option \(index + 1)")
                }
                Spacer(minLength: 0)
            }
        }
        .padding(16)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20))
    }

    private func elapsedTime(at date: Date) -> TimeInterval {
        isPlaying ? max(0, date.timeIntervalSince(startDate)) : pausedElapsed
    }

    private func togglePlayback() {
        if isPlaying {
            pausedElapsed = Date().timeIntervalSince(startDate)
            isPlaying = false
        } else {
            startDate = Date().addingTimeInterval(-pausedElapsed)
            isPlaying = true
        }
    }

    private func bouncePosition(elapsed: TimeInterval, in size: CGSize) -> (origin: CGPoint, bounces: Int) {
        let maxX = max(size.width - logoWidth, 0)
        let maxY = max(size.height - logoHeight, 0)
        let horizontalTravel = elapsed * 145 * speed
        let verticalTravel = elapsed * 105 * speed

        return (
            origin: CGPoint(
                x: reflected(horizontalTravel, within: maxX),
                y: reflected(verticalTravel, within: maxY)
            ),
            bounces: collisionCount(horizontalTravel, within: maxX) + collisionCount(verticalTravel, within: maxY)
        )
    }

    private func reflected(_ distance: TimeInterval, within extent: CGFloat) -> CGFloat {
        guard extent > 0 else { return 0 }
        let span = TimeInterval(extent)
        let phase = distance.truncatingRemainder(dividingBy: span * 2)
        return CGFloat(phase <= span ? phase : span * 2 - phase)
    }

    private func collisionCount(_ distance: TimeInterval, within extent: CGFloat) -> Int {
        guard extent > 0 else { return 0 }
        return Int(distance / TimeInterval(extent))
    }
}
