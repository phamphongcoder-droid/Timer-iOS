import SwiftUI
import UIKit
@main struct TimerApp: App {
    var body: some Scene { WindowGroup { TimerView() } }
}
struct TimerView: View {
    @AppStorage("countsPerSecond") private var speed = 100.0
    @State private var start: ContinuousClock.Instant?
    @State private var base = 0
    @State private var taps = 0
    @State private var lastTap = ContinuousClock.now
    @State private var settings = false
    @State private var showClock = false
    private static let clockFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "HH:mm:ss"
        return f
    }()
    private func count() -> Int {
        guard let start else { return base }
        let d = start.duration(to: .now).components
        let seconds = Double(d.seconds) + Double(d.attoseconds) / 1e18
        return min(9999, base + Int(max(0, seconds) * speed))
    }
    private func stop() { base = count(); start = nil }
    private func tap() {
        let now = ContinuousClock.now
        taps = lastTap.duration(to: now) <= .milliseconds(300) ? taps + 1 : 1
        lastTap = now
        switch taps {
        case 1: if start == nil && base < 9999 { start = now }
        case 2: stop()
        case 3: start = nil; base = 0; taps = 0
        default: break
        }
    }
    var body: some View {
        ZStack {
        if showClock {
            TimelineView(.periodic(from: .now, by: 0.2)) { context in
                GeometryReader { g in
                    Text(Self.clockFormat.string(from: context.date))
                        .font(.system(size: min(g.size.width * 1.45, g.size.height * 1.12), weight: .heavy, design: .rounded))
                        .monospacedDigit().minimumScaleFactor(0.01).lineLimit(1)
                        .foregroundStyle(.white).padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        } else {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: start == nil)) { _ in
            GeometryReader { g in
                Text(String(count()))
                    .font(.system(size: min(g.size.width * 1.45, g.size.height * 1.12), weight: .heavy, design: .rounded))
                    .monospacedDigit().minimumScaleFactor(0.01).lineLimit(1)
                    .foregroundStyle(.white).padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transaction { $0.animation = nil }
                    .onChange(of: count()) { _, value in
                        if value == 9999 { base = 9999; start = nil }
                    }
            }
        }
        }
        }
        .background(Color.black).contentShape(Rectangle())
        .ignoresSafeArea().statusBarHidden(true)
        .gesture(LongPressGesture(minimumDuration: 0.7).exclusively(before: TapGesture()).onEnded { value in
            guard !showClock else { return }
            switch value {
            case .first: stop(); taps = 0; settings = true
            case .second: tap()
            }
        })
        .highPriorityGesture(DragGesture(minimumDistance: 25).onEnded { value in
            let x = value.translation.width
            guard abs(x) > 50, abs(x) > abs(value.translation.height) * 1.4 else { return }
            taps = 0
            if x < 0 { showClock = true }
            else { showClock = false; if count() == 9999 { stop() } }
        })
        .sheet(isPresented: $settings) {
            NavigationStack {
                Form {
                    Section("Tốc độ đếm") {
                        Picker("Số đếm mỗi giây", selection: $speed) {
                            ForEach([1.0, 5, 10, 20, 50, 100, 200, 500, 1000], id: \.self) { rate in
                                Text("\(Int(rate)) số/giây").tag(rate)
                            }
                        }
                        Text("0 → 9999: khoảng \(9999 / speed, specifier: "%.2f") giây")
                    }
                }
                .navigationTitle("Cài đặt")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { settings = false } } }
            }
            .preferredColorScheme(.dark)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
