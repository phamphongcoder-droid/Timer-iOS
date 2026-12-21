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
    @AppStorage("clockStyle") private var clockStyle = 0
    @AppStorage("clockFont") private var clockFont = 0
    private func face(_ size: CGFloat) -> Font {
        switch clockFont {
        case 1: return .system(size: size, weight: .light)
        case 2: return .system(size: size, weight: .medium, design: .rounded)
        case 3: return .system(size: size, weight: .medium, design: .monospaced)
        case 4: return .system(size: size, weight: .regular, design: .serif)
        case 5: return .system(size: size, weight: .heavy)
        default: return .system(size: size, weight: .medium)
        }
    }
    private func clockFace(_ date: Date, size: CGFloat) -> some View {
        let parts = Self.clockFormat.string(from: date).split(separator: ":").map(String.init)
        return Group {
            switch clockStyle {
            case 1:
                Text(parts.prefix(2).joined(separator: ":")).font(face(size))
            case 2:
                HStack(alignment: .firstTextBaseline, spacing: size * 0.06) {
                    Text(parts.prefix(2).joined(separator: ":")).font(face(size))
                    Text(parts.last ?? "00").font(face(size * 0.38)).foregroundStyle(.gray)
                }
            case 3:
                HStack(spacing: size * 0.05) {
                    ForEach(Array(parts.enumerated()), id: \.offset) { item in
                        Text(item.element).font(face(size * 0.75))
                            .padding(size * 0.035)
                            .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: size * 0.05))
                            .overlay(alignment: .center) { Rectangle().fill(.black).frame(height: 1) }
                    }
                }
            case 4:
                VStack(spacing: 0) {
                    Text(parts.prefix(2).joined(separator: ":")).font(face(size * 0.75))
                    Text(parts.last ?? "00").font(face(size * 0.35)).foregroundStyle(.gray)
                }
            default:
                Text(parts.joined(separator: ":")).font(face(size))
            }
        }
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.01)
        .foregroundStyle(.white)
    }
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
                    clockFace(context.date, size: min(g.size.width * (clockStyle == 4 ? 0.34 : clockStyle == 1 ? 0.32 : 0.23), g.size.height * 0.65))
                        .padding(.horizontal, 16)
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
            switch value {
            case .first: if !showClock { stop() }; taps = 0; settings = true
            case .second: if !showClock { tap() }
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
                    if showClock {
                        Section("Xem trước") {
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                clockFace(context.date, size: 38)
                                    .frame(maxWidth: .infinity, minHeight: 100)
                                    .background(.black)
                            }
                        }
                        Section("Giao diện đồng hồ") {
                            Picker("Kiểu hiển thị", selection: $clockStyle) {
                                ForEach(Array(["Giờ : phút : giây", "Giờ : phút", "Giây nhỏ", "Flip Clock", "Hai dòng"].enumerated()), id: \.offset) { item in
                                    Text(item.element).tag(item.offset)
                                }
                            }
                            Picker("Kiểu chữ", selection: $clockFont) {
                                ForEach(Array(["Hiện đại", "Thanh mảnh", "Bo tròn", "Kỹ thuật số (monospace)", "Cổ điển", "Đậm"].enumerated()), id: \.offset) { item in
                                    Text(item.element).tag(item.offset)
                                }
                            }
                        }
                    } else {
                    Section("Tốc độ đếm") {
                        Picker("Số đếm mỗi giây", selection: $speed) {
                            ForEach([1.0, 5, 10, 20, 50, 100, 200, 500, 1000], id: \.self) { rate in
                                Text("\(Int(rate)) số/giây").tag(rate)
                            }
                        }
                        Text("0 → 9999: khoảng \(9999 / speed, specifier: "%.2f") giây")
                    }
                    }
                }
                .navigationTitle(showClock ? "Đồng hồ" : "Cài đặt")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { settings = false } } }
            }
            .preferredColorScheme(.dark)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
