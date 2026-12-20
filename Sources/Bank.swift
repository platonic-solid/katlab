import Foundation

// MARK: - Banks
//
// A *bank* is one machine: a folder of samples plus one or more kits that use them.
// The folder is dropped into `~/Library/Application Support/KATLab/banks/` and appears in
// Kits ▸ Classic ▸ <machine>. No rebuild, no import step — the menu rescans on every open.
//
//     banks/
//       E-mu Procussion/
//         bank.json
//         samples/…            (paths in bank.json are relative to the bank folder)
//
// bank.json:
//
//     {
//       "name": "E-mu Procussion",
//       "note": "sampled ROM set; kits are our curation, not factory presets",
//       "kits": [
//         { "name": "Dry", "pads": [ …10 PadSound… ], "triggers": [ …6 PadSound… ] }
//       ]
//     }
//
// A PadSound is the app's own kit entry — the same shape as in a saved kit — so a bank kit is
// just a kit whose sample paths are relative. `note` is provenance: say where the samples came
// from and whether the kits are the machine's presets or ours.

struct BankKit: Codable {
    var name: String
    var pads: [PadSound]
    var triggers: [PadSound]
}

struct Bank: Identifiable {
    var name: String
    var note: String?
    var folder: URL
    var kits: [BankKit]

    var id: String { folder.path }
}

enum BankStore {
    private struct Manifest: Codable {
        var name: String
        var note: String?
        var kits: [BankKit]
    }

    static func dir() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let d = appSupport.appendingPathComponent("KATLab/banks", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    /// Every bank folder that parses. A folder with a broken `bank.json` is skipped, not fatal.
    static func discover() -> [Bank] {
        let folders = (try? FileManager.default.contentsOfDirectory(
            at: dir(), includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        var out: [Bank] = []
        for f in folders {
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: f.path, isDirectory: &isDir), isDir.boolValue
            else { continue }
            guard let data = try? Data(contentsOf: f.appendingPathComponent("bank.json")),
                  let m = try? JSONDecoder().decode(Manifest.self, from: data)
            else { continue }
            out.append(Bank(name: m.name, note: m.note, folder: f, kits: m.kits))
        }
        return out.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Turn a bank kit into a playable kit: relative sample paths resolved, name qualified.
    static func materialise(_ bank: Bank, _ bankKit: BankKit) -> Kit {
        func resolve(_ pads: [PadSound]) -> [PadSound] {
            pads.map { p in
                var q = p
                if let path = p.filePath, !path.hasPrefix("/") {
                    q.filePath = bank.folder.appendingPathComponent(path).path
                }
                if let layers = p.layers {
                    q.layers = layers.map { $0.hasPrefix("/") ? $0 : bank.folder.appendingPathComponent($0).path }
                }
                return q
            }
        }
        return Kit(name: "\(bank.name) — \(bankKit.name)",
                   pads: resolve(bankKit.pads),
                   triggers: resolve(bankKit.triggers))
    }

    /// Build a bank folder from a directory of one-shots: the same filename heuristic the
    /// *Load sample folder…* command uses, written out as a bank with one kit to start from.
    @discardableResult
    static func scaffold(from source: URL, name: String, kitName: String = "Kit 1",
                         note: String? = nil) throws -> URL {
        let exts: Set<String> = ["wav", "aif", "aiff", "mp3", "m4a", "caf", "flac", "ogg"]
        let files = ((try? FileManager.default.contentsOfDirectory(
            at: source, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? [])
            .filter { exts.contains($0.pathExtension.lowercased()) }
        guard !files.isEmpty else { throw NSError(domain: "KATLab", code: 1,
            userInfo: [NSLocalizedDescriptionKey: "no audio files in \(source.path)"]) }

        var buckets: [Int: URL] = [:]
        var leftovers: [URL] = []
        for f in files {
            if let i = PadMapper.index(for: f.lastPathComponent) {
                if buckets[i] == nil { buckets[i] = f }
            } else if leftovers.count < 16 {
                leftovers.append(f)
            }
        }
        for i in 0..<16 where buckets[i] == nil && !leftovers.isEmpty {
            buckets[i] = leftovers.removeFirst()
        }

        let folder = dir().appendingPathComponent(name.replacingOccurrences(of: "/", with: "-"),
                                                  isDirectory: true)
        let samples = folder.appendingPathComponent("samples", isDirectory: true)
        try FileManager.default.createDirectory(at: samples, withIntermediateDirectories: true)

        let padNotes = [36, 38, 42, 46, 45, 47, 50, 39, 51, 37]
        let trigNotes = [41, 43, 44, 48, 49, 57]
        func entry(_ index: Int) -> PadSound {
            let note = index < 10 ? padNotes[index] : trigNotes[index - 10]
            guard let src = buckets[index] else { return PadSound(note: note, sound: "kick") }
            let dest = samples.appendingPathComponent(src.lastPathComponent)
            try? FileManager.default.copyItem(at: src, to: dest)
            return PadSound(note: note, sound: "kick", filePath: "samples/" + src.lastPathComponent)
        }

        let kit = BankKit(name: kitName,
                          pads: (0..<10).map { entry($0) },
                          triggers: (10..<16).map { entry($0) })
        let manifest = Manifest(name: name, note: note, kits: [kit])
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(manifest).write(to: folder.appendingPathComponent("bank.json"))
        return folder
    }
}
