import SwiftUI

// MARK: - Paths

extension KAT {
    /// The pad number the instrument itself uses, 1–9 then 0.
    ///
    /// The left "ear" is numbered **8 on the inside, 7 on the outside**, the reverse of the
    /// order the pads are traced in. The traced array is positional, so the numbers are mapped
    /// explicitly rather than assumed to be index + 1.
    static let padNumbers: [String] = ["1", "2", "3", "4", "5", "6", "8", "7", "9", "0"]

    static func padNumber(_ index: Int) -> String {
        index >= 0 && index < padNumbers.count ? padNumbers[index] : "\(index + 1)"
    }

    static func path(_ index: Int) -> Path {
        var p = Path()
        let pts = pads[index]
        guard let first = pts.first else { return p }
        p.move(to: first)
        for q in pts.dropFirst() { p.addLine(to: q) }
        p.closeSubpath()
        return p
    }

    static var allPaths: [Path] { (0..<pads.count).map { path($0) } }

    /// Bounding box of each traced pad, used to give every pad its own view frame.
    static let padBoxes: [CGRect] = pads.map { pts in
        let xs = pts.map { $0.x }, ys = pts.map { $0.y }
        let minX = xs.min() ?? 0, maxX = xs.max() ?? 0
        let minY = ys.min() ?? 0, maxY = ys.max() ?? 0
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// The same outline, shifted so its bounding box starts at the origin.
    static func localPath(_ index: Int) -> Path {
        let b = padBoxes[index]
        var p = Path()
        let pts = pads[index]
        guard let first = pts.first else { return p }
        p.move(to: CGPoint(x: first.x - b.minX, y: first.y - b.minY))
        for q in pts.dropFirst() {
            p.addLine(to: CGPoint(x: q.x - b.minX, y: q.y - b.minY))
        }
        p.closeSubpath()
        return p
    }
}

struct PadShape: Shape {
    let path2: Path
    func path(in rect: CGRect) -> Path { path2 }
}

// MARK: - Board

struct PadBoard: View {
    @EnvironmentObject var model: AppModel

    private let cream = Color(red: 0.937, green: 0.910, blue: 0.855)
    private let creamHot = Color(red: 0.984, green: 0.878, blue: 0.647)
    private let creamSel = Color(red: 0.995, green: 0.945, blue: 0.835)
    private let ink = Color(red: 0.36, green: 0.33, blue: 0.29)
    private let edge = Color(red: 0.10, green: 0.09, blue: 0.08)

    private static let paths = (0..<10).map { KAT.localPath($0) }

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width / KAT.design.width, geo.size.height / KAT.design.height)
            let _ = DispatchQueue.main.async {
                if model.boardViewport != geo.size { model.boardViewport = geo.size }
            }
            ZStack {
                board
                    .frame(width: KAT.design.width, height: KAT.design.height)
                    .scaleEffect(s)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .padding(6)
    }

    /// The panel flips to show the back of the unit — an about panel with the app
    /// version and independence notice — leaving the trigger row where it is.
    private var board: some View {
        ZStack(alignment: .topLeading) {
            Group {
                if model.flipped { backPanel } else { frontPanel }
            }
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.28), value: model.flipped)

            triggers
        }
    }

    private var frontPanel: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.085), Color(white: 0.045)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: KAT.chassis.width, height: KAT.chassis.height)
                .overlay(
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
                        .frame(width: KAT.chassis.width, height: KAT.chassis.height)
                )

            ForEach(0..<10, id: \.self) { i in
                PadFace(index: i,
                        local: Self.paths[i],
                        box: KAT.padBoxes[i],
                        cream: cream,
                        creamHot: creamHot,
                        creamSel: creamSel,
                        edge: edge,
                        flashing: model.flashed.contains(i),
                        selected: model.selected == i,
                        onHit: {
                            model.select(i)
                            model.hit(i)
                        },
                        onDropURL: { url in
                            model.assignSample(url: url, to: i)
                        })
                    .position(x: KAT.padBoxes[i].midX, y: KAT.padBoxes[i].midY)
            }

            ForEach(0..<10, id: \.self) { i in
                padLabel(i)
                    .position(KAT.anchors[i])
                    .allowsHitTesting(false)
            }

            lcd
            wordmark
        }
    }

    // MARK: the back of the panel

    private var backPanel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.115), Color(white: 0.075)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: KAT.chassis.width, height: KAT.chassis.height)
                .overlay(
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                        .frame(width: KAT.chassis.width, height: KAT.chassis.height)
                )

            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .fill(Color(white: 0.17))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    .overlay(Circle().fill(Color.black.opacity(0.55)).frame(width: 4, height: 4))
                    .frame(width: 13, height: 13)
                    .position(x: i % 2 == 0 ? 40 : KAT.chassis.width - 40,
                              y: i < 2 ? 38 : KAT.chassis.height - 38)
            }

            backLabel
                .frame(width: 566, height: 190)
                .position(x: KAT.chassis.width / 2, y: KAT.chassis.height * 0.42)

            Text("KATLab")
                .font(.system(size: 40, weight: .black, design: .rounded))
                .tracking(-1)
                .foregroundStyle(Color(white: 0.88))
            .position(x: KAT.chassis.width / 2, y: KAT.chassis.height * 0.80)

            Text("independent · fan-made · not affiliated with the original manufacturer")
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.28))
                .position(x: KAT.chassis.width / 2, y: KAT.chassis.height * 0.93)
        }
        .frame(width: KAT.chassis.width, height: KAT.chassis.height)
    }

    /// An about plate in the style of a hardware label.
    private var backLabel: some View {
        let chalk = Color(white: 0.90)

        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 14) {
                Text("KATLab")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(chalk)

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 5) {
                    Text("v\(AppInfo.version)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(chalk)
                    Text("USB-MIDI DRUM HOST")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(chalk)
                }
            }

            Rectangle().fill(chalk.opacity(0.8)).frame(height: 1)

            Text("An independent, unofficial host for the drumKAT EZ pad controller. "
                 + "Plug in over USB-MIDI, hit pads, and play samples or SoundFonts without a DAW.")
                .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                .foregroundStyle(chalk)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            Text("Not affiliated with or endorsed by the original manufacturer. "
                 + "No factory manual, firmware, samples, or manufacturer artwork are bundled.")
                .font(.system(size: 7.8, weight: .medium, design: .monospaced))
                .foregroundStyle(chalk.opacity(0.72))
                .lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color.black)
        .overlay(Rectangle().strokeBorder(chalk.opacity(0.85), lineWidth: 1.2))
    }

    private func padLabel(_ i: Int) -> some View {
        let pad = model.kit.pads[i]
        let selected = model.selected == i
        return VStack(spacing: 1) {
            Text(KAT.padLabels[i])
                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(ink.opacity(0.62))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .padding(.bottom, 1)
            Text(KAT.padNumber(i))
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(selected ? Color(red: 0.62, green: 0.38, blue: 0.05) : ink)
            Text(pad.displayName)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(ink.opacity(0.9))
                .lineLimit(1)
                .truncationMode(.middle)
                .minimumScaleFactor(0.6)
            Text("n\(pad.note)")
                .font(.system(size: 7.5, design: .monospaced))
                .foregroundStyle(ink.opacity(0.55))
        }
        .frame(width: 94)
    }

    /// The panel's 16x2 character LCD in its beige moulding: dot-matrix glyphs on a
    /// lit yellow-green field, with the module's dark glass above and below.
    private var lcd: some View {
        let bezel = Color(red: 0.76, green: 0.71, blue: 0.62)
        let glass = Color(red: 0.10, green: 0.10, blue: 0.09)

        return ZStack {
            RoundedRectangle(cornerRadius: 3).fill(bezel)
            RoundedRectangle(cornerRadius: 1.5)
                .fill(glass)
                .padding(5)
            LCDScreen(lines: lcdLines)
                .padding(.horizontal, 8)
                .padding(.vertical, 22)
        }
        .frame(width: KAT.lcd.width, height: KAT.lcd.height)
        .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
        .position(x: KAT.lcd.midX, y: KAT.lcd.midY)
        .allowsHitTesting(false)
    }

    /// Two lines of at most sixteen characters, like the module the unit actually uses.
    private var lcdLines: [String] {
        let first = model.learning ? "LEARN HIT A PAD" : model.kit.name
        let note = model.lastNote.map(String.init) ?? "--"
        let velocity = model.lastNote == nil ? "--" : String(model.lastVelocity)
        return [first, "NOTE \(note)  VEL \(velocity)"].map { String($0.prefix(16)).uppercased() }
    }

    /// The badge: the compatible instrument name in cream and cyan, on a black plate
    /// wider than the screen above it.
    private var wordmark: some View {
        HStack(alignment: .center, spacing: 4) {
            Text("drumKat")
                .font(.system(size: 15, weight: .black, design: .default))
                .tracking(-0.4)
                .foregroundStyle(Color(red: 0.90, green: 0.89, blue: 0.85))
            Text("EZ")
                .font(.system(size: 21, weight: .black, design: .default))
                .italic()
                .foregroundStyle(Color(red: 0.30, green: 0.69, blue: 0.83))
                .shadow(color: .white.opacity(0.9), radius: 0, x: 0.9, y: 0)
                .shadow(color: .white.opacity(0.9), radius: 0, x: -0.9, y: 0)
                .shadow(color: .white.opacity(0.9), radius: 0, x: 0, y: 0.9)
                .shadow(color: .white.opacity(0.9), radius: 0, x: 0, y: -0.9)
        }
        .frame(width: 191, height: 37)
        .background(Color(red: 0.07, green: 0.07, blue: 0.07), in: RoundedRectangle(cornerRadius: 3))
        .position(x: KAT.design.width / 2, y: KAT.lcd.maxY + 7 + 18.5)
        .allowsHitTesting(false)
    }

    private var triggers: some View {
        HStack(spacing: 10) {
            ForEach(0..<6, id: \.self) { i in
                let pad = model.kit.triggers[i]
                let selected = model.selected == 10 + i
                let flashing = model.flashed.contains(10 + i)
                VStack(spacing: 1) {
                    Text("TRIG \(i + 1)")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(selected ? Theme.amber : Theme.text.opacity(0.85))
                    Text(pad.displayName)
                        .font(.system(size: 7, design: .monospaced))
                        .foregroundStyle(Theme.dim)
                        .lineLimit(1)
                    Text("n\(pad.note)")
                        .font(.system(size: 6.5, design: .monospaced))
                        .foregroundStyle(Theme.dim.opacity(0.6))
                }
                .frame(width: 84, height: 42)
                .background(flashing ? Color(red: 0.36, green: 0.28, blue: 0.12) : Color(white: 0.13),
                            in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6)
                    .stroke(selected ? Theme.amber : Theme.line, lineWidth: selected ? 1.6 : 1))
                .onTapGesture {
                    model.select(10 + i)
                    model.hit(10 + i)
                }
                .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                    drop(providers, index: 10 + i)
                }
            }
        }
        .position(x: KAT.design.width / 2, y: KAT.chassis.maxY + 34)
    }

    private func drop(_ providers: [NSItemProvider], index: Int) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
            var found: URL?
            if let data = item as? Data {
                found = URL(dataRepresentation: data, relativeTo: nil)
            } else if let url = item as? URL {
                found = url
            }
            guard let url = found else { return }
            Task { @MainActor in model.assignSample(url: url, to: index) }
        }
        return true
    }
}

/// One pad: its own frame (the shape's bounding box) so hit-testing follows the outline.
struct PadFace: View {
    let index: Int
    let local: Path
    let box: CGRect
    let cream: Color
    let creamHot: Color
    let creamSel: Color
    let edge: Color
    let flashing: Bool
    let selected: Bool
    let onHit: () -> Void
    let onDropURL: (URL) -> Void

    var body: some View {
        let shape = PadShape(path2: local)
        shape
            .fill(flashing ? creamHot : (selected ? creamSel : cream))
            .overlay(shape.stroke(edge, lineWidth: 1.2))
            .overlay(
                shape.stroke(selected ? Color(red: 0.80, green: 0.54, blue: 0.14) : .clear,
                             lineWidth: 2.4)
            )
            .frame(width: box.width, height: box.height)
            .contentShape(PadShape(path2: local))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Pad \(KAT.padNumber(index))")
            .accessibilityAddTraits(.isButton)
            .onTapGesture { onHit() }
            .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                guard let provider = providers.first else { return false }
                provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                    var found: URL?
                    if let data = item as? Data {
                        found = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let url = item as? URL {
                        found = url
                    }
                    guard let url = found else { return }
                    Task { @MainActor in onDropURL(url) }
                }
                return true
            }
    }
}

// MARK: - Velocity meter (used in the inspector)

struct VelocityMeter: View {
    let history: [AppModel.Hit]

    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 1.5
            let barWidth: CGFloat = 3
            let capacity = max(1, Int((geo.size.width + gap) / (barWidth + gap)))
            let shown = history.suffix(capacity)

            HStack(alignment: .bottom, spacing: gap) {
                ForEach(Array(shown.enumerated()), id: \.offset) { _, hit in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(LinearGradient(colors: [Theme.amber, Theme.amber.opacity(0.28)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: barWidth, height: max(2, CGFloat(hit.velocity) / 127 * 38))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottomLeading)
        }
        .frame(height: 40)
        .clipped()
    }
}
