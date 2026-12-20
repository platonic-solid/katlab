import SwiftUI

/// Maps an incoming velocity to the velocity the sampler actually plays.
///
/// `low` and `high` are the input velocities where the response starts and where it
/// tops out, `floor` is the output at `low` (so a gentle tap is never silent), and
/// `bend` is the curve's shape — below 1 is easier to play loud, above 1 takes more
/// effort. The defaults are a straight line, so an untouched pad behaves exactly as
/// before curves existed.
struct VelocityCurve: Equatable {
    var low: Double = 0
    var high: Double = 127
    var floor: Double = 0
    var bend: Double = 1

    func map(_ velocity: Int) -> Int {
        let input = Double(max(0, min(127, velocity)))
        let span = max(1, high - low)
        let position = min(1, max(0, (input - low) / span))
        let shaped = pow(position, max(0.15, min(6, bend)))
        let output = floor + (127 - floor) * shaped
        return max(1, min(127, Int(output.rounded())))
    }

    var isIdentity: Bool {
        low <= 0.5 && high >= 126.5 && floor <= 0.5 && abs(bend - 1) < 0.01
    }
}

/// The response curve with draggable ends, plotted over the whole 0–127 range.
struct CurveGraph: View {
    @Binding var curve: VelocityCurve
    var lastRaw: Int?
    var lastVoiced: Int?
    var onCommit: () -> Void = {}

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let height = max(1, geo.size.height)
            let curveNow = curve

            Canvas { context, size in
                // grid: quarters, plus the unity diagonal for reference
                for step in 1..<4 {
                    let x = size.width * CGFloat(step) / 4
                    var line = Path()
                    line.move(to: CGPoint(x: x, y: 0))
                    line.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(line, with: .color(Theme.line.opacity(0.6)), lineWidth: 0.5)
                }
                var diagonal = Path()
                diagonal.move(to: CGPoint(x: 0, y: size.height))
                diagonal.addLine(to: CGPoint(x: size.width, y: 0))
                context.stroke(diagonal, with: .color(Theme.line.opacity(0.35)),
                               style: StrokeStyle(lineWidth: 0.8, dash: [2, 3]))

                var path = Path()
                for velocity in 0...127 {
                    let x = CGFloat(velocity) / 127 * size.width
                    let y = size.height - CGFloat(curveNow.map(velocity)) / 127 * size.height
                    if velocity == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                context.stroke(path, with: .color(Theme.amber), lineWidth: 1.8)

                // the last hit, raw to voiced
                if let raw = lastRaw, let voiced = lastVoiced {
                    let x = CGFloat(raw) / 127 * size.width
                    let y = size.height - CGFloat(voiced) / 127 * size.height
                    let dot = CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)
                    context.fill(Path(ellipseIn: dot), with: .color(Theme.text))
                }

                // handles
                for (value, output, filled) in [(curve.low, curve.floor, false),
                                                (curve.high, 127.0, true)] {
                    let x = CGFloat(value) / 127 * size.width
                    let y = size.height - CGFloat(output) / 127 * size.height
                    let box = CGRect(x: x - 4, y: y - 4, width: 8, height: 8)
                    context.fill(Path(ellipseIn: box),
                                 with: .color(filled ? Theme.amber : Theme.panel))
                    context.stroke(Path(ellipseIn: box),
                                   with: .color(filled ? Color.black.opacity(0.5) : Theme.amber),
                                   lineWidth: 1.5)
                }
            }
            .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 5))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let x = Double(min(1, max(0, value.location.x / width))) * 127
                        let y = Double(min(1, max(0, 1 - value.location.y / height))) * 127
                        if abs(x - curve.low) <= abs(x - curve.high) {
                            curve.low = min(max(0, x), curve.high - 10)
                            curve.floor = min(max(0, y), 100)
                        } else {
                            curve.high = max(min(127, x), curve.low + 10)
                        }
                    }
                    .onEnded { _ in onCommit() }
            )
        }
        .frame(height: 96)
    }
}

/// One message as it arrived, kept only for the monitor.
struct MonitoredMessage: Identifiable, Equatable {
    let id = UUID()
    let at: Date
    let status: UInt8
    let d1: UInt8
    let d2: UInt8

    var channel: Int { Int(status & 0x0F) + 1 }

    var kind: String {
        switch status & 0xF0 {
        case 0x80: return "note off"
        case 0x90: return d2 > 0 ? "note on" : "note off"
        case 0xA0: return "aftertouch"
        case 0xB0: return "cc"
        case 0xC0: return "prog"
        case 0xD0: return "ch. press"
        case 0xE0: return "bend"
        case 0xF0: return status == 0xF0 ? "sysex" : "system"
        default: return "other"
        }
    }

    var detail: String {
        switch status & 0xF0 {
        case 0x80, 0x90: return "note \(d1)  vel \(d2)"
        case 0xA0: return "note \(d1)  pressure \(d2)"
        case 0xB0: return "cc \(d1)  value \(d2)"
        case 0xC0: return "program \(d1)"
        case 0xD0: return "pressure \(d1)"
        case 0xE0: return "bend \(Int(d1) | Int(d2) << 7)"
        default: return "\(d1) \(d2)"
        }
    }
}

/// What is actually arriving on the MIDI port — the debugger for "why did that pad
/// play the wrong note".
struct MonitorPanel: View {
    @EnvironmentObject var model: AppModel

    private static let stamp: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    private var visible: [MonitoredMessage] {
        let all = model.monitor
        return model.monitorHidesRoutine
            ? all.filter { $0.kind != "note off" && $0.kind != "system" }
            : all
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("MIDI MONITOR")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                    Text("\(model.monitor.count) messages seen")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Theme.dim)
                }
                Spacer()
                smallButton("clear") { model.monitor.removeAll() }
                smallButton("close") { model.monitorOpen = false }
            }
            .padding(16)

            HStack(spacing: 6) {
                Text("hide note-offs and system")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Theme.dim)
                Toggle("", isOn: $model.monitorHidesRoutine)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .controlSize(.mini)
                    .tint(Theme.amber)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            if visible.isEmpty {
                Text(model.sourceCount == 0 ? "no MIDI sources yet" : "no messages yet — hit a pad")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Theme.dim)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(visible.reversed()) { message in
                            HStack(spacing: 10) {
                                Text(Self.stamp.string(from: message.at))
                                    .foregroundStyle(Theme.dim)
                                    .frame(width: 82, alignment: .leading)
                                Text(message.kind)
                                    .foregroundStyle(Theme.amber)
                                    .frame(width: 76, alignment: .leading)
                                Text("ch \(message.channel)")
                                    .foregroundStyle(Theme.dim)
                                    .frame(width: 40, alignment: .leading)
                                Text(message.detail)
                                    .foregroundStyle(Theme.text)
                                Spacer()
                            }
                            .font(.system(size: 10.5, design: .monospaced))
                            .padding(.vertical, 3)
                            .padding(.horizontal, 16)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .frame(width: 560, height: 460)
        .background(Theme.bg)
    }

    private func smallButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, design: .monospaced))
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.line))
        }
        .buttonStyle(.plain)
    }
}
