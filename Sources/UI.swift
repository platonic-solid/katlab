import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Root

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            header
            divider
            HStack(spacing: 0) {
                PadBoard()
                if model.showInspector {
                    vDivider
                    Inspector()
                        .frame(width: 330)
                        .clipped()
                }
            }
            divider
            statusBar
        }
        .background(Theme.bg)
        .foregroundStyle(Theme.text)
        .preferredColorScheme(.dark)
        .frame(minWidth: model.showInspector ? 1060 : 560, minHeight: 620)
        .sheet(isPresented: $model.showRacks) {
            RackBrowser()
                .environmentObject(model)
        }
        .sheet(isPresented: $model.monitorOpen) {
            MonitorPanel()
                .environmentObject(model)
        }
    }

    private var divider: some View { Rectangle().fill(Theme.line).frame(height: 1) }
    private var vDivider: some View { Rectangle().fill(Theme.line).frame(width: 1) }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("KATLAB").font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(2.5)
                Text(model.showInspector ? "\(AppInfo.tagline) · v\(AppInfo.version)" : "v\(AppInfo.version)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Theme.dim)
                    .lineLimit(1)
                    .fixedSize()
            }

            TextField("kit name", text: $model.kit.name)
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .frame(minWidth: 90, maxWidth: 190)
                .padding(.horizontal, 8).padding(.vertical, 6)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
                .onSubmit { model.saveCurrent() }

            Button { popKitsMenu() } label: {
                Text("Kits")
                    .font(.system(size: 12, design: .monospaced))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
                    .contentShape(RoundedRectangle(cornerRadius: 5))
            }
            .buttonStyle(.plain)
            .help("kit actions — new, save, import, racks, SoundFonts")

            Spacer()

            HStack(spacing: 7) {
                Circle()
                    .fill(model.sourceCount > 0 ? Color(red: 0.44, green: 0.75, blue: 0.45) : Color(red: 0.85, green: 0.33, blue: 0.31))
                    .frame(width: 7, height: 7)
                if model.showInspector {
                    Text(model.sourceCount > 0
                         ? "\(model.sourceCount) MIDI source\(model.sourceCount == 1 ? "" : "s")"
                         : "no MIDI yet")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.dim)
                        .lineLimit(1)
                        .layoutPriority(-1)
                }
            }

            Button {
                withAnimation(.easeInOut(duration: 0.22)) { model.toggleInspector() }
            } label: {
                Text(model.showInspector ? "panel" : "panel off")
                    .font(.system(size: 11, design: .monospaced))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(model.showInspector ? Theme.panel : Theme.amber.opacity(0.22),
                                in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5)
                        .strokeBorder(model.showInspector ? Theme.line : Theme.amber.opacity(0.5)))
                    .contentShape(RoundedRectangle(cornerRadius: 5))
                    .lineLimit(1)
                    .fixedSize()
            }
            .buttonStyle(.plain)
            .help("hide the side panel when you are just playing")

            Button {
                withAnimation(.easeInOut(duration: 0.45)) { model.flipped.toggle() }
            } label: {
                Text(model.flipped ? "front" : "back")
                    .font(.system(size: 11, design: .monospaced))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
                    .contentShape(RoundedRectangle(cornerRadius: 5))
            }
            .buttonStyle(.plain)
            .help("turn the panel over")

            Button { model.monitorOpen = true } label: {
                Text("monitor")
                    .font(.system(size: 11, design: .monospaced))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
                    .contentShape(RoundedRectangle(cornerRadius: 5))
            }
            .buttonStyle(.plain)
            .help("show the MIDI messages arriving from the drumKAT")

            Button {
                model.learning.toggle()
                model.message = model.learning ? "hit a pad on the drumKAT to assign note" : ""
            } label: {
                Text(model.learning ? "learning…" : "learn note")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(model.learning ? Theme.amber : Theme.panel, in: RoundedRectangle(cornerRadius: 5))
                    .foregroundStyle(model.learning ? Color.black : Theme.text)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(model.learning ? Color.clear : Theme.line))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18).padding(.vertical, 11)
        .background(Theme.panel)
    }

    private var statusBar: some View {
        HStack(spacing: 20) {
            Text(model.audioStatus)
            if let n = model.lastNote {
                Text(model.lastVoiced != model.lastVelocity
                     ? "last note \(n)  v\(model.lastVelocity)→\(model.lastVoiced)"
                     : "last note \(n)  v\(model.lastVelocity)")
            }
            Text("hits \(model.hitCount)")
            Spacer()
            Text(model.message).foregroundStyle(Theme.amber.opacity(0.85))
        }
        .font(.system(size: 10.5, design: .monospaced))
        .foregroundStyle(Theme.dim)
        .padding(.horizontal, 18).padding(.vertical, 7)
        .background(Theme.panel)
    }

    private func saveAs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = model.kit.name + ".json"
        if panel.runModal() == .OK, let url = panel.url {
            model.store.save(model.kit, to: url)
            model.message = "saved \(url.lastPathComponent)"
        }
    }

    private func openKit() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, let kit = model.store.load(url: url) {
            model.kit = kit
            model.saveCurrent()
            model.message = "loaded \(url.lastPathComponent)"
        }
    }

    private func openRackFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["adg"].compactMap { UTType(filenameExtension: $0) }
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            model.message = model.openRack(path: url.path)
        }
    }

    /// The Kits menu, built with AppKit.
    ///
    /// SwiftUI's `Menu` with `.menuStyle(.borderlessButton)` refuses to draw a background or a
    /// border on macOS 27 — it renders the title as bare text, which makes the control almost
    /// impossible to hit and unlike every other chip in this header. A Button that pops an
    /// `NSMenu` gives the same menu with a real, bounded target.
    private func popKitsMenu() {
        final class Action: NSObject {
            let run: () -> Void
            init(_ run: @escaping () -> Void) { self.run = run }
            @objc func fire() { run() }
        }
        var keepAlive: [Action] = []

        func item(_ title: String, _ run: (() -> Void)? = nil) -> NSMenuItem {
            guard let run else { return NSMenuItem(title: title, action: nil, keyEquivalent: "") }
            let action = Action(run)
            keepAlive.append(action)
            let it = NSMenuItem(title: title, action: #selector(Action.fire), keyEquivalent: "")
            it.target = action
            return it
        }

        model.reloadBanks()

        let menu = NSMenu()
        if !model.kitNames.isEmpty {
            let header = item("saved kits")
            header.isEnabled = false
            menu.addItem(header)
            for name in model.kitNames {
                menu.addItem(item(name) { model.loadKit(named: name) })
            }
            menu.addItem(.separator())
        }
        if !model.banks.isEmpty {
            let classic = NSMenuItem(title: "Classic", action: nil, keyEquivalent: "")
            let classicMenu = NSMenu()
            for bank in model.banks {
                let machine = NSMenuItem(title: bank.name, action: nil, keyEquivalent: "")
                if let note = bank.note, !note.isEmpty { machine.toolTip = note }
                let kitMenu = NSMenu()
                for k in bank.kits {
                    kitMenu.addItem(item(k.name) { model.load(bank: bank, bankKit: k) })
                }
                if kitMenu.items.isEmpty {
                    let none = item("(no kits in this bank)")
                    none.isEnabled = false
                    kitMenu.addItem(none)
                }
                machine.submenu = kitMenu
                classicMenu.addItem(machine)
            }
            classic.submenu = classicMenu
            menu.addItem(classic)
            menu.addItem(.separator())
        }
        menu.addItem(item("New kit") { model.newKit() })
        menu.addItem(item("Save") { model.saveCurrent() })
        menu.addItem(item("Save as…") { saveAs() })
        menu.addItem(item("Open kit file…") { openKit() })
        menu.addItem(.separator())
        menu.addItem(item("Load sample folder…") { loadFolder() })
        menu.addItem(.separator())
        menu.addItem(item("Browse Ableton drum racks…") {
            model.scanRacks()
            model.showRacks = true
        })
        menu.addItem(item("Open rack file…") { openRackFile() })
        menu.addItem(.separator())
        menu.addItem(item("Import SoundFont (.sf2 / .dls)…") { importSoundFont() })
        menu.addItem(item("Use built-in GM drums") { model.useGMDrums() })
        menu.addItem(item("Use per-pad samples") { model.useSamples() })

        // Open on the next runloop turn: popping up inside the button's own mouse-up can be
        // cancelled immediately by the event that is still being processed.
        // popUp runs its own tracking loop, so the action targets must outlive it.
        let where_ = NSEvent.mouseLocation
        DispatchQueue.main.async {
            withExtendedLifetime(keepAlive) {
                menu.popUp(positioning: nil, at: where_, in: nil)
            }
        }
    }

    private func importSoundFont() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["sf2", "dls"].compactMap { UTType(filenameExtension: $0) }
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url { model.importSoundFont(url) }
    }

    private func loadFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if panel.runModal() == .OK, let url = panel.url { model.loadSampleFolder(url) }
    }
}

// MARK: - Inspector

struct Inspector: View {
    @EnvironmentObject var model: AppModel

    private func headline(_ i: Int) -> String {
        i < 10 ? "PAD \(KAT.padNumber(i))" : "TRIG \(i - 9)"
    }

    private func noteBinding(_ i: Int) -> Binding<Int> {
        Binding(get: { model.kit[i].note }, set: { model.kit[i].note = $0; model.saveCurrent() })
    }
    private func gainBinding(_ i: Int) -> Binding<Double> {
        Binding(get: { model.kit[i].gain }, set: { model.kit[i].gain = $0; model.scheduleSave() })
    }
    private func panBinding(_ i: Int) -> Binding<Double> {
        Binding(get: { model.kit[i].pan }, set: { model.kit[i].pan = $0; model.scheduleSave() })
    }
    private func curveBinding(_ i: Int) -> Binding<VelocityCurve> {
        Binding(get: { model.kit[i].curve },
                set: { model.kit[i].curve = $0; model.scheduleSave() })
    }
    private func bendBinding(_ i: Int) -> Binding<Double> {
        Binding(get: { model.kit[i].curveBend },
                set: { model.kit[i].curveBend = $0; model.scheduleSave() })
    }
    private func tuneBinding(_ i: Int) -> Binding<Double> {
        Binding(get: { model.kit[i].tune }, set: { model.kit[i].tune = $0; model.scheduleSave() })
    }
    private func chokeBinding(_ i: Int) -> Binding<Int> {
        Binding(get: { model.kit[i].choke }, set: { model.kit[i].choke = $0; model.saveCurrent() })
    }

    var body: some View {
        let i = model.selected
        let pad = model.kit[i]

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let inst = model.kit.instrument {
                    HStack(spacing: 8) {
                        Image(systemName: "waveform")
                            .foregroundStyle(Theme.amber)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("SOUND SOURCE")
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .tracking(1.2)
                                .foregroundStyle(Theme.dim)
                            Text(inst.name)
                                .font(.system(size: 10.5, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Spacer()
                        Menu {
                            ForEach([0x78, 0x80, 0x00, 0x79], id: \.self) { b in
                                Button(String(format: "bank 0x%02X", b)) {
                                    model.setInstrumentBank(b)
                                }
                            }
                        } label: {
                            Text(String(format: "0x%02X", inst.bankMSB))
                                .font(.system(size: 10, design: .monospaced))
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 4))
                                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.line))
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .fixedSize()
                        smallButton("samples") { model.useSamples() }
                    }
                    .padding(8)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
                }

                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(headline(i))
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .tracking(1.5)
                        if i < 10 {
                            Text(KAT.padLabels[i])
                                .font(.system(size: 9, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(Theme.dim)
                        }
                    }
                    Spacer()
                    Button {
                        model.hit(i)
                    } label: {
                        Text("play")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .padding(.horizontal, 11).padding(.vertical, 5)
                            .background(Theme.amber, in: RoundedRectangle(cornerRadius: 4))
                            .foregroundStyle(.black)
                    }
                    .buttonStyle(.plain)
                }

                section("sound") {
                    Text(pad.displayName)
                        .font(.system(size: 11, design: .monospaced))
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .foregroundStyle(pad.isSample ? Theme.text : Theme.dim)

                    HStack(spacing: 8) {
                        smallButton("choose sample…") { chooseSample(i) }
                        Menu {
                            ForEach(DrumSynth.names, id: \.self) { name in
                                Button(name) {
                                    model.kit[i].filePath = nil
                                    model.kit[i].sound = name
                                    model.saveCurrent()
                                }
                            }
                        } label: {
                            Text("built-in")
                                .font(.system(size: 11, design: .monospaced))
                                .padding(.horizontal, 9).padding(.vertical, 5)
                                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 4))
                                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.line))
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .fixedSize()
                    }
                    if let n = pad.layers?.count, n > 1 {
                        Text("\(n) velocity layers")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(Theme.amber.opacity(0.8))
                    }
                    Text(model.kit.instrument == nil
                         ? "or drag a .wav / .aiff / .mp3 onto the pad"
                         : "in instrument mode this pad plays note \(pad.note)")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(Theme.dim.opacity(0.8))
                }

                section("trigger note") {
                    HStack(spacing: 8) {
                        TextField("", value: noteBinding(i), format: .number)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13, design: .monospaced))
                            .frame(width: 62)
                            .padding(.horizontal, 8).padding(.vertical, 5)
                            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.line))
                        Button {
                            model.learning = true
                        } label: {
                            Text(model.learning ? "hit a pad…" : "learn")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(model.learning ? Theme.amber : Theme.panel,
                                            in: RoundedRectangle(cornerRadius: 4))
                                .foregroundStyle(model.learning ? .black : Theme.text)
                                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.line))
                        }
                        .buttonStyle(.plain)
                    }
                    Text("the note your drumKAT sends for this pad")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(Theme.dim.opacity(0.8))
                }

                section("level") {
                    VelocityMeter(history: model.history)
                    slider("gain", value: gainBinding(i), range: 0...2, display: String(format: "%.2f", pad.gain))
                    slider("pan", value: panBinding(i), range: -1...1, display: String(format: "%+.2f", pad.pan))
                    slider("tune", value: tuneBinding(i), range: -24...24, display: String(format: "%+.0f st", pad.tune))
                }

                section("response") {
                    CurveGraph(curve: curveBinding(i),
                               lastRaw: model.lastVelocity,
                               lastVoiced: model.lastVoiced,
                               onCommit: { model.scheduleSave() })
                    HStack {
                        Text("shape")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Theme.dim)
                        Slider(value: bendBinding(i), in: 0.4...2.5)
                            .controlSize(.small)
                            .tint(Theme.amber)
                        Text(String(format: "%.2f", pad.curveBend))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Theme.text)
                            .frame(width: 34, alignment: .trailing)
                    }
                    HStack(spacing: 8) {
                        smallButton(model.calibrating == i ? "cancel" : "calibrate") {
                            if model.calibrating == i { model.cancelCalibration() }
                            else { model.select(i); model.beginCalibration() }
                        }
                        Text(model.calibrating == i
                             ? "\(model.calibrationSamples.count)/\(AppModel.calibrationTarget) · soft to hard"
                             : "input \(Int(pad.curveLow))–\(Int(pad.curveHigh))")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(model.calibrating == i ? Theme.amber : Theme.dim)
                        Spacer()
                        smallButton("reset") {
                            model.kit[i].curve = VelocityCurve()
                            model.scheduleSave()
                        }
                    }
                }

                section("choke") {
                    Picker("", selection: chokeBinding(i)) {
                        Text("none").tag(0)
                        Text("hats").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .tint(Theme.amber)
                }

                Spacer(minLength: 0)
            }
            .padding(18)
        }
        .background(Theme.bg)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .tracking(1.4)
                .foregroundStyle(Theme.dim.opacity(0.75))
            content()
        }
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

    private func slider(_ label: String, value: Binding<Double>, range: ClosedRange<Double>, display: String) -> some View {
        VStack(spacing: 2) {
            HStack {
                Text(label).font(.system(size: 10, design: .monospaced)).foregroundStyle(Theme.dim)
                Spacer()
                Text(display).font(.system(size: 10, design: .monospaced)).foregroundStyle(Theme.text)
            }
            Slider(value: value, in: range)
                .controlSize(.small)
                .tint(Theme.amber)
        }
    }

    private func chooseSample(_ i: Int) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            model.assignSample(url: url, to: i)
        }
    }
}


// MARK: - Ableton rack browser

struct RackBrowser: View {
    @EnvironmentObject var model: AppModel

    private var groups: [String] {
        Array(Set(model.rackCatalog.map { $0.group })).sorted()
    }

    private func items(_ group: String) -> [ADG.Rack] {
        model.rackCatalog.filter {
            $0.group == group && (model.rackQuery.isEmpty || $0.name.localizedCaseInsensitiveContains(model.rackQuery))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("ABLETON DRUM RACKS")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                    Text("read live from the installed Live library")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Theme.dim)
                }
                Spacer()
                Text("\(model.rackCatalog.count) racks")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Theme.dim)
            }
            .padding(16)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.dim)
                TextField("filter", text: $model.rackQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .monospaced))
            }
            .padding(8)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 5))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            if let error = model.rackError {
                Text(error)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Theme.dim)
                    .padding(20)
                Spacer()
            } else {
                List(selection: $model.rackSelection) {
                    ForEach(groups, id: \.self) { group in
                        let rows = items(group)
                        if !rows.isEmpty {
                            Section(group) {
                                ForEach(rows) { rack in
                                    Text(rack.name)
                                        .font(.system(size: 12, design: .monospaced))
                                        .tag(rack)
                                }
                            }
                        }
                    }
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
            }

            HStack(spacing: 12) {
                Text(model.rackPreview)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Theme.dim)
                    .lineLimit(1)
                Spacer()
                Button("Cancel") { model.showRacks = false }
                    .keyboardShortcut(.cancelAction)
                Button("Load") {
                    guard let rack = model.rackSelection else { return }
                    model.message = model.openRack(path: rack.path)
                    model.showRacks = false
                }
                .keyboardShortcut(.defaultAction)
                .disabled(model.rackSelection == nil)
            }
            .padding(14)
        }
        .frame(width: 640, height: 580)
        .background(Theme.bg)
        .onAppear { model.scanRacks() }
        .onChange(of: model.rackSelection) { rack in
            guard let rack else { model.rackPreview = ""; return }
            if let parsed = ADG.parse(URL(fileURLWithPath: rack.path)) {
                model.rackPreview = "\(parsed.name) · \(parsed.branches.count) pads"
            } else {
                model.rackPreview = "can't read this rack"
            }
        }
    }
}
