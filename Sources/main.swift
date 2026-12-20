import AppKit
import Combine
import CoreMIDI
import SwiftUI

@main
struct Main {
    static func main() {
        let args = CommandLine.arguments

        if args.contains("--selftest") {
            MainActor.assumeIsolated { SelfTest.audio() }
            exit(0)
        }
        if args.contains("--adg-selftest") {
            MainActor.assumeIsolated { SelfTest.adg() }
            exit(0)
        }
        if args.contains("--logic-selftest") {
            MainActor.assumeIsolated { SelfTest.logic() }
            exit(0)
        }
        if args.contains("--midi-selftest") {
            MainActor.assumeIsolated { SelfTest.midi() }
            exit(0)
        }
        if let i = args.firstIndex(of: "--bank-load"), i + 1 < args.count {
            let spec = args[i + 1]
            let bits = spec.split(separator: "/", maxSplits: 1).map(String.init)
            let banks = BankStore.discover()
            guard bits.count == 2,
                  let bank = banks.first(where: { $0.name == bits[0] }),
                  let k = bank.kits.first(where: { $0.name == bits[1] })
            else { print("no such bank/kit: \(spec)"); exit(1) }
            MainActor.assumeIsolated {
                let model = AppModel()
                model.load(bank: bank, bankKit: k)
                let paths = model.kit.all.compactMap { $0.filePath }
                let missing = paths.filter { !FileManager.default.fileExists(atPath: $0) }
                print("{\"ok\":\(missing.isEmpty),\"kit\":\"\(model.kit.name)\",\"samples\":\(paths.count),\"missing\":\(missing.count)" +
                      (missing.isEmpty ? "" : ",\"first_missing\":\"\(missing[0])\"" ) + "}")
            }
            exit(0)
        }
        if args.contains("--bank-list") {
            let banks = BankStore.discover()
            for b in banks {
                print("\(b.name)  —  \(b.kits.count) kit\(b.kits.count == 1 ? "" : "s")  ·  \(b.folder.lastPathComponent)")
                for k in b.kits {
                    let n = k.pads.filter { $0.filePath != nil }.count
                    print("    • \(k.name)  (\(n) sampled pads)")
                }
            }
            if banks.isEmpty { print("no banks in \(BankStore.dir().path)") }
            exit(0)
        }
        if let i = args.firstIndex(of: "--bank-scaffold"), i + 1 < args.count {
            let source = URL(fileURLWithPath: args[i + 1])
            var name = source.lastPathComponent
            if let j = args.firstIndex(of: "--as"), j + 1 < args.count { name = args[j + 1] }
            var kitName = "Kit 1"
            if let j = args.firstIndex(of: "--kit"), j + 1 < args.count { kitName = args[j + 1] }
            do {
                let folder = try BankStore.scaffold(from: source, name: name, kitName: kitName)
                print("{\"ok\":true,\"bank\":\"\(name)\",\"folder\":\"\(folder.path)\"}")
            } catch {
                print("{\"ok\":false,\"error\":\"\(error.localizedDescription)\"}")
                exit(1)
            }
            exit(0)
        }
        if let i = args.firstIndex(of: "--import-folder"), i + 1 < args.count {
            let folder = URL(fileURLWithPath: args[i + 1])
            var name = folder.lastPathComponent
            if let j = args.firstIndex(of: "--as"), j + 1 < args.count { name = args[j + 1] }
            MainActor.assumeIsolated { SelfTest.importFolder(folder, name: name) }
            exit(0)
        }
        if let i = args.firstIndex(of: "--render"), i + 1 < args.count {
            MainActor.assumeIsolated { SelfTest.render(to: args[i + 1]) }
            exit(0)
        }

        MainActor.assumeIsolated {
            let app = NSApplication.shared
            let delegate = AppDelegate()
            app.delegate = delegate
            app.setActivationPolicy(.regular)
            app.run()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()
    private var window: NSWindow?
    private var panelWatch: AnyCancellable?
    /// The board's scale captured as the panel folds away, so the window can be sized to
    /// keep the instrument exactly the size it was rather than re-fitting to the new width.
    private var lockedScale: CGFloat?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let root = ContentView().environmentObject(model)
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1140, height: 740),
                           styleMask: [.titled, .closable, .miniaturizable, .resizable],
                           backing: .buffered,
                           defer: false)
        win.title = AppInfo.title
        win.center()
        win.contentView = NSHostingView(rootView: root)
        win.makeKeyAndOrderFront(nil)
        win.setFrameAutosaveName("KATLabMain")
        window = win

        model.start()

        // Fold the inspector away and the window wraps the instrument instead of the
        // instrument stretching to fill the window.
        panelWatch = model.$showInspector
            .dropFirst()
            .sink { [weak self] shown in self?.fitWindowToPanel(shown: shown) }
        if !model.showInspector {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                self?.fitWindowToPanel(shown: false)
            }
        }
        if CommandLine.arguments.contains("--seedhits") {
            let now = Date()
            model.history = (0..<40).map { i in
                AppModel.Hit(velocity: Int.random(in: 20...127),
                             at: now.addingTimeInterval(-Double(40 - i) * 0.05))
            }
        }
        if CommandLine.arguments.contains("--dumpstate") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [model] in
                let report = "hits=\(model.hitCount) selected=\(model.selected) " +
                    "history=\(model.history.count) sources=\(model.sourceCount) " +
                    "kit=\(model.kit.name) audio=\(model.audioStatus)"
                let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("katlab-state.txt")
                try? report.write(to: url, atomically: true, encoding: .utf8)
                NSApp.terminate(nil)
            }
        }
        if CommandLine.arguments.contains("--leveltest") {
            var afterOne = -1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [model] in
                for _ in 0..<5 { model.hit(0) }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [model] in
                afterOne = model.history.count
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) { [model] in
                let report = "after1s=\(afterOne) after4s=\(model.history.count) hits=\(model.hitCount)"
                let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("katlab-level.txt")
                try? report.write(to: url, atomically: true, encoding: .utf8)
                NSApp.terminate(nil)
            }
        }
        if CommandLine.arguments.contains("--rackbrowser") {
            model.scanRacks()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [model] in
                model.showRacks = true
            }
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Panel hidden: shrink the window until it just wraps the board.
    /// Panel shown: give the inspector its column back.
    ///
    /// One pass is not enough — SwiftUI only relaxes the content's minimum width after it
    /// has laid out without the inspector, so the first shrink gets clamped. Passes are
    /// cheap and stop as soon as the width settles.
    private func fitWindowToPanel(shown: Bool) {
        guard let win = window else { return }
        let inspectorWidth: CGFloat = 331

        if shown {
            var frame = win.frame
            let limit = (win.screen ?? NSScreen.main)?.visibleFrame.width ?? frame.width
            frame.size.width = min(frame.width + inspectorWidth, limit)
            win.setFrame(frame, display: true, animate: true)
            lockedScale = nil
            return
        }

        // Measure the scale *before* anything moves; every later pass aims at the width
        // that preserves that scale, so the instrument does not grow as the window shrinks.
        let viewport = model.boardViewport
        if viewport.width > 40, viewport.height > 40 {
            lockedScale = min(viewport.width / KAT.design.width,
                              viewport.height / KAT.design.height)
        }
        shrinkPass(remaining: 4)
    }

    private func shrinkPass(remaining: Int) {
        guard remaining > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, let win = self.window else { return }
            let viewport = self.model.boardViewport
            let scale = self.lockedScale
                ?? min(viewport.width / KAT.design.width,
                       viewport.height / KAT.design.height)
            guard scale > 0 else {
                self.shrinkPass(remaining: remaining - 1)
                return
            }
            let target = KAT.design.width * scale + 14     // PadBoard's own padding
            var frame = win.frame
            if abs(frame.width - target) > 1.5 {
                frame.size.width = target
                win.setFrame(frame, display: true, animate: true)
            }
            self.shrinkPass(remaining: remaining - 1)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

// MARK: - Self tests (used from the command line, no GUI)

@MainActor
enum SelfTest {

    /// Build a kit from a folder of one-shots and save it, without opening a window.
    /// Same filename heuristic as *Kits → Load sample folder…*, so the result is the kit you
    /// would have got by hand — which makes it scriptable and repeatable.
    static func importFolder(_ folder: URL, name: String) {
        let model = AppModel()
        model.loadSampleFolder(folder)
        model.kit.name = name
        model.saveCurrent()
        let placed = model.kit.pads.filter { $0.isSample }.count
        let triggers = model.kit.triggers.filter { $0.isSample }.count
        print("{\"ok\":true,\"kit\":\"\(name)\",\"pads\":\(placed),\"triggers\":\(triggers)}")
    }

    static func audio() {
        let model = AppModel()
        do {
            try model.engine.start()
        } catch {
            print("{\"ok\":false,\"error\":\"engine start failed: \(error.localizedDescription)\"}")
            return
        }

        let lock = NSLock()
        var peak: Float = 0
        model.engine.installMeter { p in
            lock.lock(); if p > peak { peak = p }; lock.unlock()
        }

        var builtinPeaks: [String: Float] = [:]
        for i in 0..<10 {
            lock.lock(); peak = 0; lock.unlock()
            model.engine.play(model.kit.pads[i], id: "p\(i)")
            pump(0.16)
            lock.lock(); builtinPeaks["\(i)"] = peak; lock.unlock()
        }

        // SoundFont / DLS instrument path
        var instPeak: Float = -1
        do {
            try model.engine.loadInstrument(.gmDrums)
            lock.lock(); peak = 0; lock.unlock()
            model.engine.playInstrument(note: 36, velocity: 110)
            pump(0.7)
            lock.lock(); instPeak = peak; lock.unlock()
        } catch {
            instPeak = -2
        }

        // Sample-file path: write a tone, assign it, play it, measure.
        var samplePeak: Float = -1
        let tone = FileManager.default.temporaryDirectory.appendingPathComponent("katlab-tone.wav")
        if writeTone(to: tone) {
            var pad = model.kit.pads[0]
            pad.filePath = tone.path
            lock.lock(); peak = 0; lock.unlock()
            model.engine.play(pad, id: "sample")
            pump(0.25)
            lock.lock(); samplePeak = peak; lock.unlock()
        }

        let silent = builtinPeaks.filter { $0.value < 0.001 }.keys.sorted()
        let ok = samplePeak > 0.01 && silent.isEmpty && instPeak > 0.01
        print("{\"ok\":\(ok),\"builtinPads\":\(builtinPeaks.count),\"silentPads\":\(silent)," +
              "\"samplePeak\":\(samplePeak),\"instrumentPeak\":\(instPeak)}")
    }

    static func midi() {
        let model = AppModel()
        try? model.engine.start()
        model.start()
        pump(0.3)

        var client = MIDIClientRef()
        MIDIClientCreate("KATLabSelfTest" as CFString, nil, nil, &client)
        var source = MIDIEndpointRef()
        MIDISourceCreate(client, "KATLab Self Test" as CFString, &source)
        pump(0.5)

        var sent = false
        if source != 0 {
            let raw = UnsafeMutableRawPointer.allocate(byteCount: 1024, alignment: 8)
            let listPtr = raw.bindMemory(to: MIDIPacketList.self, capacity: 1)
            var packet = MIDIPacketListInit(listPtr)
            var bytes: [UInt8] = [0x99, 36, 100]      // note on, ch10, kick, vel 100
            packet = MIDIPacketListAdd(listPtr, 1024, packet, 0, bytes.count, &bytes)
            MIDIReceived(source, listPtr)
            sent = true
            raw.deallocate()
        }
        pump(0.5)

        // Direct mapping check, independent of the run loop.
        let before = model.hitCount
        model.receive(note: 38, velocity: 90)

        let ok = sent && model.midi.messageCount > 0 && (model.hitCount > before)
        print("{\"ok\":\(ok),\"sent\":\(sent),\"midiMessagesParsed\":\(model.midi.messageCount)," +
              "\"systemSources\":\(MIDIGetNumberOfSources()),\"hits\":\(model.hitCount)," +
              "\"lastNote\":\(model.lastNote.map(String.init) ?? "nil"),\"audio\":\"\(model.audioStatus)\"}")
    }

    static func adg() {
        let catalog = ADG.catalog()
        guard let rack = catalog.first(where: { $0.name.contains("909") }) ?? catalog.first else {
            print("{\"ok\":false,\"error\":\"no racks found\",\"catalog\":\(catalog.count)}")
            return
        }
        guard let built = ADG.kit(from: URL(fileURLWithPath: rack.path), template: Kit.demo()) else {
            print("{\"ok\":false,\"error\":\"parse failed\",\"rack\":\"\(rack.name)\"}")
            return
        }
        let files = built.kit.all.compactMap { $0.filePath }
        let exist = files.filter { FileManager.default.fileExists(atPath: $0) }.count
        let named = built.kit.all.filter { $0.filePath != nil }.map {
            ($0.filePath! as NSString).lastPathComponent
        }
        let ok = catalog.count > 50 && built.loaded >= 12 && exist == files.count
        print("{\"ok\":\(ok),\"catalog\":\(catalog.count),\"rack\":\"\(rack.name)\"," +
              "\"branches\":\(built.branches),\"loaded\":\(built.loaded),\"filesExist\":\(exist)," +
              "\"first\":\"\(named.first ?? "-")\"}")
    }

    static func logic() {
        let testDir = FileManager.default.temporaryDirectory.appendingPathComponent("katlab-kits-\(UUID().uuidString)")
        let model = AppModel(store: KitStore(base: testDir))
        model.kit.name = "KATLab SelfTest"
        var checks: [String: Bool] = [:]

        // MIDI learn assigns the incoming note to the selected pad
        model.selected = 3
        model.learning = true
        model.receive(note: 55, velocity: 90)
        checks["learn"] = model.kit.pads[3].note == 55 && !model.learning

        // sample assignment persists through the kit store
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("katlab-persist.wav")
        let wrote = writeTone(to: tmp)
        model.assignSample(url: tmp, to: 5)
        let reloaded = KitStore(base: testDir).load(name: "KATLab SelfTest")
        checks["assign"] = wrote
        checks["persist"] = reloaded?.pads[5].filePath == tmp.path
        checks["persistNote"] = reloaded?.pads[3].note == 55

        // the level strip ages out: old hits vanish, fresh ones stay
        let now = Date()
        model.history = [
            AppModel.Hit(velocity: 90, at: now.addingTimeInterval(-10)),
            AppModel.Hit(velocity: 80, at: now.addingTimeInterval(-1))
        ]
        model.pruneHistory(now: now)
        checks["levelExpires"] = model.history.count == 1
        model.pruneHistory(now: now.addingTimeInterval(5))
        checks["levelEmpties"] = model.history.isEmpty

        // the response curve: identity by default, shaped when moved
        let flat = VelocityCurve()
        checks["curveIdentity"] = (1...127).allSatisfy { flat.map($0) == $0 }
        var shaped = VelocityCurve()
        shaped.low = 40; shaped.high = 110; shaped.floor = 10; shaped.bend = 1.6
        let mapped = (0...127).map { shaped.map($0) }
        checks["curveClamps"] = mapped.first == 10 && mapped.last == 127
        checks["curveMonotonic"] = zip(mapped, mapped.dropFirst()).allSatisfy { $0 <= $1 }
        checks["curveSpan"] = shaped.map(40) == 10 && shaped.map(110) == 127

        // a kit written before curves existed still loads, with a straight line
        let legacy = """
        {"name":"legacy","pads":[{"note":36,"sound":"kick"},{"note":38,"sound":"snare"},
        {"note":42,"sound":"hatC"},{"note":45,"sound":"tomL"},{"note":46,"sound":"hatO"},
        {"note":47,"sound":"tomM"},{"note":50,"sound":"tomH"},{"note":39,"sound":"clap"},
        {"note":51,"sound":"ride"},{"note":37,"sound":"rim"}],
        "triggers":[{"note":41,"sound":"shaker"},{"note":43,"sound":"cowbell"},
        {"note":44,"sound":"hatC"},{"note":48,"sound":"tomL"},{"note":49,"sound":"ride"},
        {"note":57,"sound":"crash"}]}
        """
        if let data = legacy.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(Kit.self, from: data) {
            checks["legacyKitLoads"] = decoded.pads[0].curve.isIdentity && decoded.pads.count == 10
        } else {
            checks["legacyKitLoads"] = false
        }

        // calibrate fits the curve to the range you actually played
        model.select(2)
        model.beginCalibration()
        for v in [22, 30, 41, 55, 68, 84, 96, 118] { model.hit(2, velocity: v) }
        checks["calibrateSets"] = model.calibrating == nil
            && model.kit.pads[2].curveLow <= 22
            && model.kit.pads[2].curveHigh >= 118

        // the monitor records what arrived, with its channel
        model.handleForTest(status: 0x99, d1: 36, d2: 100)
        checks["monitorRecords"] = model.monitor.last?.kind == "note on"
            && model.monitor.last?.channel == 10

        // traced pad geometry: every pad's own anchor falls inside it and no other
        var hitOK = true
        let paths = (0..<10).map { KAT.path($0) }
        for i in 0..<10 where hitOK {
            if !paths[i].contains(KAT.anchors[i]) { hitOK = false }
            for j in 0..<10 where j != i {
                if paths[j].contains(KAT.anchors[i]) { hitOK = false }
            }
        }
        checks["padHitTest"] = hitOK

        // folder import places samples by filename and builds velocity layers
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("katlab-kit-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let names = ["kick_soft.wav", "kick_hard.wav", "snare_01.wav", "CHH.wav",
                     "OHH.wav", "Tom_Low.wav", "Clap.wav", "Ride.wav", "Mystery.wav"]
        for n in names { _ = writeTone(to: folder.appendingPathComponent(n)) }
        model.loadSampleFolder(folder)
        checks["mapLayers"] = model.kit.pads[0].layers?.count == 2
        checks["mapSnare"] = model.kit.pads[1].filePath?.hasSuffix("snare_01.wav") == true
        checks["mapClosedHat"] = model.kit.pads[2].filePath?.hasSuffix("CHH.wav") == true
        checks["mapOpenHat"] = model.kit.pads[3].filePath?.hasSuffix("OHH.wav") == true
        checks["mapTomLow"] = model.kit.pads[4].filePath?.hasSuffix("Tom_Low.wav") == true
        checks["mapClap"] = model.kit.pads[7].filePath?.hasSuffix("Clap.wav") == true
        checks["mapRide"] = model.kit.pads[8].filePath?.hasSuffix("Ride.wav") == true
        checks["mapLeftover"] = model.kit.pads[5].filePath?.hasSuffix("Mystery.wav") == true
        try? FileManager.default.removeItem(at: folder)

        // note routing hits the mapped pad
        let before = model.hitCount
        model.receive(note: 55, velocity: 100)
        checks["routing"] = model.hitCount == before + 1

        // unknown note does not fire
        let b2 = model.hitCount
        model.receive(note: 99, velocity: 100)
        checks["unknownIgnored"] = model.hitCount == b2

        try? FileManager.default.removeItem(at: testDir)
        let ok = checks.values.allSatisfy { $0 }
        print("{\"ok\":\(ok),\"checks\":\(checks)}")
    }

    static func render(to path: String) {
        let app = NSApplication.shared
        _ = app

        let model = AppModel()
        model.selected = 2
        model.lastNote = 42
        model.lastVelocity = 96
        model.kit.pads[2].filePath = NSString(string: "~/Samples/hat_closed.wav").expandingTildeInPath
        model.flashed = [2]

        let view = ContentView()
            .environmentObject(model)
            .frame(width: 1140, height: 740)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        renderer.proposedSize = ProposedViewSize(width: 1140, height: 740)

        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            print("render failed")
            return
        }
        do {
            try png.write(to: URL(fileURLWithPath: path))
            print("wrote \(path) \(Int(image.size.width))x\(Int(image.size.height))")
        } catch {
            print("write failed: \(error.localizedDescription)")
        }
    }

    // MARK: helpers

    private static func pump(_ seconds: Double) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    private static func writeTone(to url: URL) -> Bool {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1) else { return false }
        try? FileManager.default.removeItem(at: url)
        guard let file = try? AVAudioFile(forWriting: url, settings: format.settings) else { return false }
        let frames = AVAudioFrameCount(44_100 * 0.3)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return false }
        buffer.frameLength = frames
        guard let data = buffer.floatChannelData else { return false }
        for i in 0..<Int(frames) {
            data[0][i] = Float(sin(2 * .pi * 220 * Double(i) / 44_100)) * 0.5
        }
        do { try file.write(from: buffer) } catch { return false }
        return true
    }
}

import AVFoundation
