import SwiftUI
import UIKit
@main struct TimerApp: App {
    var body: some Scene { WindowGroup { TimerView() } }
}
struct TimerView: View {
    @State private var phase = 0
    @State private var start = ContinuousClock.now
    @State private var stopped = 0
    private func seconds() -> Int { max(0, Int(start.duration(to: .now).components.seconds)) }
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            GeometryReader { g in
                Text(String(phase == 1 ? seconds() : stopped))
                    .font(.system(size: min(g.size.width, g.size.height) * 0.95, weight: .bold, design: .monospaced))
                    .minimumScaleFactor(0.01).lineLimit(1).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color.black).contentShape(Rectangle()).ignoresSafeArea().statusBarHidden(true)
        .onTapGesture {
            switch phase {
            case 0: start = .now; phase = 1
            case 1: stopped = seconds(); phase = 2
            default: stopped = 0; phase = 0
            }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
