import SwiftUI

@main
struct DVDPanelDemoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    private let palette: [Color] = [
        .cyan, .pink, .mint, .orange, .purple, .yellow
    ]

    @State private var position: CGPoint = .zero
    @State private var velocity: CGVector = CGVector(dx: 155, dy: 125)
    @State private var speedMultiplier: Double = 1.0
    @State private var isRunning: Bool = true
    @State private var colorIndex: Int = 0
    @State private var bounces: Int = 0
    @State private var lastTick: Date = .now

    private let badgeSize = CGSize(width: 118, height: 64)

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.06, blue: 0.11), .black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                GridOverlay()
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                    .ignoresSafeArea()

                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("DVD PANEL")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                            Text("Bounces: \(bounces)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.white.opacity(0.7))
                        }

                        Spacer()

                        Button(isRunning ? "Pause" : "Play") {
                            isRunning.toggle()
                            lastTick = .now
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(palette[colorIndex])

                        Button("Reset") {
                            reset(in: geo.size)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)

                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.white.opacity(0.02))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                            )

                        DVDBadge(color: palette[colorIndex])
                            .frame(width: badgeSize.width, height: badgeSize.height)
                            .position(position)
                    }
                    .padding(.horizontal)
                    .onAppear {
                        reset(in: geo.size)
                    }
                    .onChange(of: geo.size) { _, newSize in
                        clampPosition(in: newSize)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Speed")
                                .foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            Text("\(speedMultiplier, specifier: "%.1f")x")
                                .foregroundStyle(.white.monospacedDigit())
                        }
                        .font(.subheadline)

                        Slider(value: $speedMultiplier, in: 0.4...2.5, step: 0.1)
                            .tint(palette[colorIndex])
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                }
            }
            .onReceive(Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()) { now in
                let dt = min(now.timeIntervalSince(lastTick), 0.05)
                lastTick = now
                guard isRunning else { return }
                step(dt: dt, in: geo.size)
            }
        }
    }

    private func reset(in size: CGSize) {
        let arenaW = max(size.width - 32, badgeSize.width + 10)
        let arenaH = max(size.height - 170, badgeSize.height + 10)
        position = CGPoint(x: arenaW * 0.5, y: arenaH * 0.5)
        velocity = CGVector(dx: 155, dy: 125)
        bounces = 0
        colorIndex = 0
        lastTick = .now
    }

    private func clampPosition(in size: CGSize) {
        let arenaW = max(size.width - 32, badgeSize.width + 10)
        let arenaH = max(size.height - 170, badgeSize.height + 10)
        let halfW = badgeSize.width / 2
        let halfH = badgeSize.height / 2
        position.x = min(max(position.x, halfW), arenaW - halfW)
        position.y = min(max(position.y, halfH), arenaH - halfH)
    }

    private func step(dt: Double, in size: CGSize) {
        let arenaW = max(size.width - 32, badgeSize.width + 10)
        let arenaH = max(size.height - 170, badgeSize.height + 10)
        let halfW = badgeSize.width / 2
        let halfH = badgeSize.height / 2

        var nextX = position.x + velocity.dx * speedMultiplier * dt
        var nextY = position.y + velocity.dy * speedMultiplier * dt
        var hit = false

        if nextX <= halfW {
            nextX = halfW
            velocity.dx = abs(velocity.dx)
            hit = true
        } else if nextX >= arenaW - halfW {
            nextX = arenaW - halfW
            velocity.dx = -abs(velocity.dx)
            hit = true
        }

        if nextY <= halfH {
            nextY = halfH
            velocity.dy = abs(velocity.dy)
            hit = true
        } else if nextY >= arenaH - halfH {
            nextY = arenaH - halfH
            velocity.dy = -abs(velocity.dy)
            hit = true
        }

        position = CGPoint(x: nextX, y: nextY)
        if hit {
            bounces += 1
            colorIndex = (colorIndex + 1) % palette.count
        }
    }
}

private struct DVDBadge: View {
    let color: Color

    var body: some View {
        VStack(spacing: -4) {
            Text("DVD")
                .font(.system(size: 38, weight: .black, design: .rounded))
                .italic()
                .tracking(-1.5)
            Capsule()
                .frame(height: 6)
        }
        .foregroundStyle(color)
        .shadow(color: color.opacity(0.6), radius: 10)
    }
}

private struct GridOverlay: Shape {
    let spacing: CGFloat = 28

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x: CGFloat = 0
        while x <= rect.width {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
            x += spacing
        }
        var y: CGFloat = 0
        while y <= rect.height {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
            y += spacing
        }
        return path
    }
}
