import SwiftUI
import UIKit
@main struct TimerApp: App {
    var body: some Scene { WindowGroup { TimerView() } }
}
struct TimerView: View {
    @State private var start: ContinuousClock.Instant?
    @State private var accumulated: Duration = .zero
    @State private var taps = 0
    @State private var lastTap = ContinuousClock.now
    private func elapsed() -> Duration {
        accumulated + (start.map { $0.duration(to: .now) } ?? .zero)
    }
    private func tap() {
        let now = ContinuousClock.now
        taps = lastTap.duration(to: now) <= .milliseconds(300) ? taps + 1 : 1
        lastTap = now
        switch taps {
        case 1: if start == nil { start = now }
        case 2: accumulated = elapsed(); start = nil
        case 3: accumulated = .zero; start = nil; taps = 0
        default: break
        }
    }
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.033)) { _ in
            GeometryReader { g in
                Text(String(max(0, elapsed().components.seconds)))
                    .font(.system(size: min(g.size.width * 1.45, g.size.height * 0.92), weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.01)
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transaction { $0.animation = nil }
            }
        }
        .background(Color.black)
        .contentShape(Rectangle())
        .ignoresSafeArea()
        .statusBarHidden(true)
        .onTapGesture { tap() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
