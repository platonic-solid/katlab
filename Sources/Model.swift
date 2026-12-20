import Foundation
import SwiftUI
import Combine

// MARK: - Kit model

struct PadSound: Codable, Equatable {
    var note: Int
    var sound: String          // built-in id, e.g. "kick"
    var filePath: String?      // when set, plays this file instead
    var layers: [String]?      // optional velocity layers (soft -> hard)
    var gain: Double = 1.0
    var pan: Double = 0.0
    var tune: Double = 0.0     // semitones
    var choke: Int = 0         // 0 = none, 1 = hats

    // Response curve. Defaults are a straight line, so kits written before curves
    // existed still decode and play exactly as they did.
    var curveLow: Double = 0
    var curveHigh: Double = 127
    var curveFloor: Double = 0
    var curveBend: Double = 1

    var curve: VelocityCurve {
        get { VelocityCurve(low: curveLow, high: curveHigh, floor: curveFloor, bend: curveBend) }
        set {
            curveLow = newValue.low
            curveHigh = newValue.high
            curveFloor = newValue.floor
            curveBend = newValue.bend
        }
    }

    init(note: Int, sound: String, filePath: String? = nil, layers: [String]? = nil,
         gain: Double = 1.0, pan: Double = 0.0, tune: Double = 0.0, choke: Int = 0,
         curveLow: Double = 0, curveHigh: Double = 127, curveFloor: Double = 0,
         curveBend: Double = 1) {
        self.note = note
        self.sound = sound
        self.filePath = filePath
        self.layers = layers
        self.gain = gain
        self.pan = pan
        self.tune = tune
        self.choke = choke
        self.curveLow = curveLow
        self.curveHigh = curveHigh
        self.curveFloor = curveFloor
        self.curveBend = curveBend
    }

    /// Every field is optional on disk so an older kit still loads.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        note = try c.decode(Int.self, forKey: .note)
        sound = try c.decode(String.self, forKey: .sound)
        filePath = try c.decodeIfPresent(String.self, forKey: .filePath)
        layers = try c.decodeIfPresent([String].self, forKey: .layers)
        gain = try c.decodeIfPresent(Double.self, forKey: .gain) ?? 1.0
        pan = try c.decodeIfPresent(Double.self, forKey: .pan) ?? 0.0
        tune = try c.decodeIfPresent(Double.self, forKey: .tune) ?? 0.0
        choke = try c.decodeIfPresent(Int.self, forKey: .choke) ?? 0
        curveLow = try c.decodeIfPresent(Double.self, forKey: .curveLow) ?? 0
        curveHigh = try c.decodeIfPresent(Double.self, forKey: .curveHigh) ?? 127
        curveFloor = try c.decodeIfPresent(Double.self, forKey: .curveFloor) ?? 0
        curveBend = try c.decodeIfPresent(Double.self, forKey: .curveBend) ?? 1
    }

    var displayName: String {
        if let p = filePath { return (p as NSString).lastPathComponent }
        return sound
    }
    var isSample: Bool { filePath != nil || layers != nil }
    var layerCount: Int { layers?.count ?? (filePath == nil ? 0 : 1) }
}

struct Instrument: Codable, Equatable {
    var path: String
    var name: String
    var bankMSB: Int
    var program: Int
    var system: Bool = false

    static var gmDrums: Instrument {
        Instrument(path: "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls",
                   name: "General MIDI drums", bankMSB: 0x78, program: 0, system: true)
    }
}

struct Kit: Codable, Equatable {
    var name: String
    var pads: [PadSound]      // 10
    var triggers: [PadSound]  // 6
    var instrument: Instrument? = nil
    var sourceRack: String? = nil

    var all: [PadSound] { pads + triggers }

    subscript(index: Int) -> PadSound {
        get { index < 10 ? pads[index] : triggers[index - 10] }
        set {
            if index < 10 { pads[index] = newValue } else { triggers[index - 10] = newValue }
        }
    }

    static func demo() -> Kit {
        Kit(
            name: "Demo Kit",
            pads: [
                PadSound(note: 36, sound: "kick"),
                PadSound(note: 38, sound: "snare"),
                PadSound(note: 42, sound: "hatC", choke: 1),
                PadSound(note: 46, sound: "hatO", choke: 1),
                PadSound(note: 45, sound: "tomL"),
                PadSound(note: 47, sound: "tomM"),
                PadSound(note: 50, sound: "tomH"),
                PadSound(note: 39, sound: "clap"),
                PadSound(note: 51, sound: "ride"),
                PadSound(note: 37, sound: "rim")
            ],
            triggers: [
                PadSound(note: 41, sound: "shaker"),
                PadSound(note: 43, sound: "cowbell"),
                PadSound(note: 44, sound: "hatC", choke: 1),
                PadSound(note: 48, sound: "tomM"),
                PadSound(note: 49, sound: "ride"),
                PadSound(note: 57, sound: "crash")
            ]
        )
    }
}

// MARK: - Filename mapping (so a sample pack lands on the right pads)

enum PadMapper {
    static let triggerBase = 10

    static func tokens(_ name: String) -> [String] {
        name.lowercased()
            .replacingOccurrences(of: ".wav", with: "")
            .replacingOccurrences(of: ".aif", with: "")
            .replacingOccurrences(of: ".aiff", with: "")
            .replacingOccurrences(of: ".mp3", with: "")
            .replacingOccurrences(of: ".flac", with: "")
            .replacingOccurrences(of: ".caf", with: "")
            .replacingOccurrences(of: ".m4a", with: "")
            .replacingOccurrences(of: ".ogg", with: "")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    /// Best-guess pad index (0...15) for a sample filename.
    static func index(for filename: String) -> Int? {
        let toks = tokens(filename)
        func has(_ s: String) -> Bool { toks.contains { $0.contains(s) } }
        func exact(_ s: String) -> Bool { toks.contains(s) }

        if has("kick") || exact("bd") || has("bassdrum") { return 0 }
        if has("clap") { return 7 }
        if has("rim") || has("sidestick") { return 9 }
        if has("snare") || exact("sd") || exact("snr") { return 1 }
        if has("hat") || exact("hh") || exact("chh") || exact("ohh") {
            if has("open") || exact("oh") || exact("ohh") { return 3 }
            return 2
        }
        if has("crash") || has("china") || has("splash") { return 15 }
        if has("ride") { return 8 }
        if has("shaker") { return 10 }
        if has("cowbell") { return 11 }
        if has("tom") || has("floor") {
            if has("low") || has("floor") { return 4 }
            if has("high") { return 6 }
            return 5
        }
        return nil
    }

    /// softest-first ordering for velocity layers
    static func layerRank(_ filename: String) -> Int {
        let t = tokens(filename)
        if t.contains(where: { $0.hasPrefix("soft") || $0.hasPrefix("pp") || $0.hasPrefix("light") }) { return 0 }
        if t.contains(where: { $0.hasPrefix("hard") || $0.hasPrefix("ff") || $0.hasPrefix("heavy") }) { return 2 }
        if t.contains(where: { $0.hasPrefix("med") || $0.hasPrefix("mf") }) { return 1 }
        return 1
    }
}

// MARK: - Kit storage

final class KitStore {
    let dir: URL

    init(base: URL? = nil) {
        if let base {
            dir = base
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            dir = appSupport.appendingPathComponent("KATLab/kits", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    private func url(for name: String) -> URL {
        let safe = name.replacingOccurrences(of: "/", with: "-")
        return dir.appendingPathComponent(safe).appendingPathExtension("json")
    }

    func list() -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }
            .map { $0.deletingPathExtension().lastPathComponent }
            .sorted()
    }

    func save(_ kit: Kit) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(kit) { try? data.write(to: url(for: kit.name)) }
    }

    func save(_ kit: Kit, to url: URL) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(kit) { try? data.write(to: url) }
    }

    func load(name: String) -> Kit? {
        guard let data = try? Data(contentsOf: url(for: name)) else { return nil }
        return try? JSONDecoder().decode(Kit.self, from: data)
    }

    func load(url: URL) -> Kit? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Kit.self, from: data)
    }
}

// MARK: - App model

@MainActor
final class AppModel: ObservableObject {
    @Published var kit: Kit
    @Published var selected: Int = 0          // 0..9 pads, 10..15 triggers
    @Published var lastNote: Int? = nil
    @Published var lastVelocity: Int = 0
    @Published var lastVoiced: Int = 0

    static let calibrationTarget = 8
    @Published var calibrating: Int?
    @Published var calibrationSamples: [Int] = []

    @Published var monitor: [MonitoredMessage] = []
    @Published var monitorOpen = false
    @Published var monitorHidesRoutine = true

    /// Which face of the panel is showing.
    @Published var flipped = false
    @Published var showInspector = UserDefaults.standard.object(forKey: "showInspector") as? Bool ?? true
    /// What the board actually has to draw into; the window is sized around it.
    @Published var boardViewport: CGSize = .zero

    func toggleInspector() {
        showInspector.toggle()
        UserDefaults.standard.set(showInspector, forKey: "showInspector")
    }
    @Published var flashed: Set<Int> = []
    @Published var learning = false
    @Published var sourceCount = 0
    @Published var audioStatus = "audio: idle"
    @Published var hitCount = 0
    @Published var history: [Hit] = []

    struct Hit: Identifiable {
        let id = UUID()
        let velocity: Int
        let at: Date
    }

    /// How long a hit stays visible in the level strip.
    static let levelWindow: TimeInterval = 2.5
    @Published var kitNames: [String] = []
    /// Installed machine banks, rediscovered whenever the Kits menu opens.
    @Published var banks: [Bank] = []
    @Published var message: String = ""

    let engine = SampleEngine()
    let midi = MIDIInput()
    let store: KitStore

    init(store: KitStore = KitStore()) {
        self.store = store
        if let last = UserDefaults.standard.string(forKey: "lastKit"),
           let loaded = store.load(name: last) {
            kit = loaded
        } else {
            kit = Kit.demo()
        }
        kitNames = store.list()
        banks = BankStore.discover()
    }

    var selectedPad: PadSound { kit[selected] }

    func start() {
        do {
            try engine.start()
            audioStatus = engine.status
        } catch {
            audioStatus = "audio: failed (\(error.localizedDescription))"
        }

        midi.onSources = { [weak self] n in
            Task { @MainActor in self?.sourceCount = n }
        }
        midi.onMessage = { [weak self] status, d1, d2 in
            Task { @MainActor in self?.handle(status: status, d1: d1, d2: d2) }
        }
        if let inst = kit.instrument { try? engine.loadInstrument(inst) }
        startLevelTimer()
        midi.start()
        message = "plug in · hit a pad · or click one"
    }

    func handleForTest(status: UInt8, d1: UInt8, d2: UInt8) { handle(status: status, d1: d1, d2: d2) }

    private func handle(status: UInt8, d1: UInt8, d2: UInt8) {
        monitor.append(MonitoredMessage(at: Date(), status: status, d1: d1, d2: d2))
        if monitor.count > 400 { monitor.removeFirst(monitor.count - 400) }

        let cmd = status & 0xF0
        switch cmd {
        case 0x90 where d2 > 0:
            receive(note: Int(d1), velocity: Int(d2))
        case 0x80, 0x90:
            lastNote = Int(d1)
        default:
            break
        }
    }

    func receive(note: Int, velocity: Int) {
        lastNote = note
        lastVelocity = velocity

        if learning {
            kit[selected].note = note
            learning = false
            message = "learned note \(note) -> pad \(selected < 10 ? KAT.padNumber(selected) : "T\(selected - 9)")"
            saveCurrent()
            return
        }

        guard let index = kit.all.firstIndex(where: { $0.note == note }) else {
            message = "note \(note) is not mapped — pick a pad and hit Learn"
            return
        }
        hit(index, velocity: velocity)
    }

    func hit(_ index: Int, velocity: Int = 110) {
        let pad = kit[index]

        if calibrating == index {
            calibrationSamples.append(velocity)
            if calibrationSamples.count >= Self.calibrationTarget { finishCalibration() }
        }

        let voiced = pad.curve.map(velocity)
        if kit.instrument != nil {
            let scaled = max(1, min(127, Int((Double(voiced) * max(0, pad.gain)).rounded())))
            engine.playInstrument(note: pad.note, velocity: scaled)
        } else {
            engine.play(pad, id: "p\(index)", velocity: voiced)
        }
        hitCount += 1
        history.append(Hit(velocity: velocity, at: Date()))
        if history.count > 200 { history.removeFirst(history.count - 200) }
        flashed.insert(index)
        lastNote = pad.note
        lastVelocity = velocity
        lastVoiced = voiced
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 140_000_000)
            self.flashed.remove(index)
        }
    }

    // MARK: response calibration

    /// Hit the pad a few times, soft to hard; the curve is fitted to what you played.
    func beginCalibration() {
        calibrating = selected
        calibrationSamples = []
        message = "calibrate: hit the pad \(Self.calibrationTarget) times, soft to hard"
    }

    func cancelCalibration() {
        calibrating = nil
        calibrationSamples = []
        message = "calibration cancelled"
    }

    func finishCalibration() {
        guard let index = calibrating, !calibrationSamples.isEmpty else { return }
        let samples = calibrationSamples.sorted()
        calibrating = nil
        calibrationSamples = []
        guard samples.count >= 2, let lo = samples.first, let hi = samples.last, hi > lo else {
            message = "calibrate: not enough spread — try hitting softer and harder"
            return
        }
        kit[index].curveLow = max(0, Double(lo) - 4)
        kit[index].curveHigh = min(127, max(Double(lo) + 12, Double(hi) + 2))
        kit[index].curveFloor = 0
        saveCurrent()
        message = "calibrated: input \(lo)–\(hi) now spans the full range"
    }

    // MARK: kit management

    func saveCurrent() {
        store.save(kit)
        kitNames = store.list()
        UserDefaults.standard.set(kit.name, forKey: "lastKit")
    }

    private var levelTimer: Timer?

    /// Drop hits that have aged out, so the strip empties when you stop playing.
    func pruneHistory(now: Date = Date()) {
        let cutoff = now.addingTimeInterval(-Self.levelWindow)
        let kept = history.filter { $0.at > cutoff }
        if kept.count != history.count { history = kept }
    }

    private func startLevelTimer() {
        levelTimer?.invalidate()
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.pruneHistory() }
        }
        RunLoop.main.add(timer, forMode: .common)
        levelTimer = timer
    }

    private var saveWork: DispatchWorkItem?

    /// Debounced write so dragging a slider doesn't rewrite the kit on every tick.
    func scheduleSave() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            Task { @MainActor in self.saveCurrent() }
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    func select(_ index: Int) {
        selected = min(max(0, index), 15)
    }

    func loadKit(named name: String) {
        guard let k = store.load(name: name) else { return }
        kit = k
        selected = 0
        saveCurrent()
        message = "loaded \(name)"
    }

    func reloadBanks() {
        banks = BankStore.discover()
    }

    /// Load one kit out of an installed bank. It becomes an ordinary kit (a copy — editing it
    /// saves to your own kits), named so the machine it came from is still visible.
    func load(bank: Bank, bankKit: BankKit) {
        kit = BankStore.materialise(bank, bankKit)
        selected = 0
        saveCurrent()
        message = "loaded \(bank.name) — \(bankKit.name)"
    }

    func newKit() {
        kit = Kit.demo()
        kit.name = "Kit \(store.list().count + 1)"
        saveCurrent()
        message = "new kit"
    }

    func assignSample(url: URL, to index: Int) {
        kit[index].filePath = url.path
        engine.forget(url.path)
        message = "pad \(index < 10 ? "\(index + 1)" : "T\(index - 9)") -> \(url.lastPathComponent)"
        saveCurrent()
    }

    func clearSample(_ index: Int) {
        kit[index].filePath = nil
        saveCurrent()
    }

    // MARK: sound sources

    @Published var rackCatalog: [ADG.Rack] = []
    @Published var rackError: String?
    @Published var showRacks = false
    @Published var rackQuery = ""
    @Published var rackSelection: ADG.Rack?
    @Published var rackPreview = ""

    /// Read the Ableton library once; loading a rack is then instant.
    func scanRacks() {
        if rackCatalog.isEmpty {
            let found = ADG.catalog()
            rackCatalog = found
            if found.isEmpty { rackError = "no Ableton Drum Racks found (is Live installed?)" }
        }
    }

    /// Load a rack straight from the Ableton library into the working kit.
    @discardableResult
    func openRack(path: String) -> String {
        guard let built = ADG.kit(from: URL(fileURLWithPath: path), template: kit) else {
            return "couldn't read that rack"
        }
        kit = built.kit
        kit.sourceRack = path
        selected = 0
        saveCurrent()
        return "\(kit.name): \(built.loaded)/\(built.branches) pads from Ableton"
    }

    func useGMDrums() { applyInstrument(.gmDrums) }

    func importSoundFont(_ url: URL) {
        let name = url.deletingPathExtension().lastPathComponent
        let inst = Instrument(path: url.path,
                              name: name,
                              bankMSB: 0x78,
                              program: 0,
                              system: false)
        applyInstrument(inst)
    }

    private func applyInstrument(_ inst: Instrument) {
        do {
            try engine.loadInstrument(inst)
            kit.instrument = inst
            saveCurrent()
            message = "sound source: \(inst.name) — pads play its notes"
        } catch {
            message = "could not load \(inst.name) — \(error.localizedDescription)"
        }
    }

    /// SF2/DLS banks put drum kits in different places; let the user try the usual ones.
    func setInstrumentBank(_ msb: Int) {
        guard var inst = kit.instrument else { return }
        inst.bankMSB = msb
        applyInstrument(inst)
    }

    func useSamples() {
        kit.instrument = nil
        saveCurrent()
        message = "sound source: per-pad samples"
    }

    /// Import a folder of one-shot samples, using filenames to place them on pads.
    /// Several files that name the same drum become velocity layers.
    func loadSampleFolder(_ folder: URL) {
        let exts: Set<String> = ["wav", "aif", "aiff", "mp3", "m4a", "caf", "flac", "ogg"]
        let files = ((try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles])) ?? [])
            .filter { exts.contains($0.pathExtension.lowercased()) }
        guard !files.isEmpty else { message = "no audio files in that folder"; return }

        var buckets: [Int: [URL]] = [:]
        var leftovers: [URL] = []
        for f in files {
            if let idx = PadMapper.index(for: f.lastPathComponent) {
                buckets[idx, default: []].append(f)
            } else {
                leftovers.append(f)
            }
        }
        let matched = buckets.count
        for i in 0..<16 where buckets[i] == nil && !leftovers.isEmpty {
            buckets[i] = [leftovers.removeFirst()]
        }

        for (idx, urls) in buckets {
            let sorted = urls.sorted {
                let a = PadMapper.layerRank($0.lastPathComponent)
                let b = PadMapper.layerRank($1.lastPathComponent)
                if a != b { return a < b }
                return $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending
            }
            if sorted.count == 1 {
                kit[idx].layers = nil
                kit[idx].filePath = sorted[0].path
            } else {
                kit[idx].filePath = nil
                kit[idx].layers = sorted.map { $0.path }
            }
        }

        kit.instrument = nil
        saveCurrent()

        let layered = buckets.values.filter { $0.count > 1 }.count
        var parts = ["imported \(files.count) samples onto \(buckets.count) pads"]
        if layered > 0 { parts.append("\(layered) with velocity layers") }
        if files.count - matched > 0 && !leftovers.isEmpty {
            parts.append("\(leftovers.count) unmatched")
        }
        message = parts.joined(separator: " · ")
    }
}

// MARK: - Theme

enum Theme {
    static let bg = Color(red: 0.07, green: 0.065, blue: 0.058)
    static let panel = Color(red: 0.105, green: 0.095, blue: 0.082)
    static let line = Color(red: 0.20, green: 0.18, blue: 0.15)
    static let text = Color(red: 0.91, green: 0.88, blue: 0.83)
    static let dim = Color(red: 0.60, green: 0.56, blue: 0.50)
    static let amber = Color(red: 0.88, green: 0.64, blue: 0.24)
}
