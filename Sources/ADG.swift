import Compression
import Foundation

/// Reads Ableton `.adg` Drum Racks (gzipped XML) and turns them into KATLab kits.
///
/// A rack is a `DrumGroupDevice` holding one `DrumBranchPreset` per pad. Each branch
/// carries a `ReceivingNote` and a Simpler/Sampler referencing its samples by the
/// original build-machine path (`/Volumes/data/tmp/trunk/Core Library/...`), which maps
/// onto the local Core Library inside the Live application bundle.
enum ADG {

    struct Branch {
        var note: Int
        var samples: [String]
    }

    // MARK: gzip

    static func gunzip(_ data: Data) -> Data? {
        let b = [UInt8](data)
        guard b.count > 18, b[0] == 0x1F, b[1] == 0x8B else { return nil }
        let flags = b[3]
        var i = 10
        if flags & 0x04 != 0 {
            guard i + 1 < b.count else { return nil }
            let extra = Int(b[i]) | Int(b[i + 1]) << 8
            i += 2 + extra
        }
        if flags & 0x08 != 0 { while i < b.count && b[i] != 0 { i += 1 }; i += 1 }
        if flags & 0x10 != 0 { while i < b.count && b[i] != 0 { i += 1 }; i += 1 }
        if flags & 0x02 != 0 { i += 2 }
        guard i < b.count else { return nil }
        let body = data.subdata(in: i..<data.count)

        var capacity = max(1 << 22, body.count * 24)
        for _ in 0..<5 {
            var out = Data(count: capacity)
            let written = out.withUnsafeMutableBytes { dst -> Int in
                body.withUnsafeBytes { src -> Int in
                    compression_decode_buffer(
                        dst.bindMemory(to: UInt8.self).baseAddress!, capacity,
                        src.bindMemory(to: UInt8.self).baseAddress!, body.count,
                        nil, COMPRESSION_ZLIB)
                }
            }
            if written > 0 && written < capacity {
                out.removeSubrange(written..<out.count)
                return out
            }
            capacity *= 4
        }
        return nil
    }

    // MARK: parsing

    static func parse(_ url: URL) -> (name: String, branches: [Branch])? {
        guard let raw = try? Data(contentsOf: url) else { return nil }
        let data: Data = (raw.first == 0x1F) ? (gunzip(raw) ?? raw) : raw
        guard let xml = String(data: data, encoding: .utf8) else { return nil }

        let chunks = xml.components(separatedBy: "<DrumBranchPreset Id=")
        guard chunks.count > 1 else { return nil }

        var branches: [Branch] = []
        for chunk in chunks.dropFirst() {
            var note = -1
            if let r = chunk.range(of: "<ReceivingNote Value=\"") {
                let rest = chunk[r.upperBound...]
                if let end = rest.firstIndex(of: "\"") { note = Int(rest[..<end]) ?? -1 }
            }
            var samples: [String] = []
            var from = chunk.startIndex
            while let r = chunk.range(of: "<Path Value=\"", range: from..<chunk.endIndex) {
                let rest = chunk[r.upperBound...]
                guard let end = rest.firstIndex(of: "\"") else { break }
                let path = String(rest[..<end])
                let lower = path.lowercased()
                if lower.hasSuffix(".wav") || lower.hasSuffix(".aif") || lower.hasSuffix(".aiff") {
                    samples.append(path)
                }
                from = rest.index(after: end)
            }
            if !samples.isEmpty || note >= 0 {
                branches.append(Branch(note: note, samples: samples))
            }
        }
        return (url.deletingPathExtension().lastPathComponent, branches)
    }

    // MARK: Ableton library

    /// The Core Library inside the installed Live application.
    static func libraryRoot() -> String? {
        let apps = (try? FileManager.default.contentsOfDirectory(atPath: "/Applications")) ?? []
        for name in apps.sorted() where name.hasPrefix("Ableton Live") && name.hasSuffix(".app") {
            let candidate = "/Applications/\(name)/Contents/App-Resources/Core Library"
            if FileManager.default.fileExists(atPath: candidate) { return candidate }
        }
        return nil
    }

    struct Rack: Identifiable, Hashable {
        let group: String
        let name: String
        let path: String
        var id: String { path }
    }

    /// Every Drum Rack in the installed Live library, grouped by folder.
    static func catalog() -> [Rack] {
        guard let root = libraryRoot() else { return [] }
        let base = root + "/Racks/Drum Racks"
        var out: [Rack] = []
        guard let walker = FileManager.default.enumerator(atPath: base) else { return [] }
        for case let rel as String in walker where rel.lowercased().hasSuffix(".adg") {
            let parts = rel.split(separator: "/")
            let group = parts.count > 1 ? String(parts[0]) : "Racks"
            let name = (rel as NSString).deletingPathExtension.split(separator: "/").last.map(String.init) ?? rel
            out.append(Rack(group: group, name: name, path: base + "/" + rel))
        }
        return out.sorted { ($0.group, $0.name) < ($1.group, $1.name) }
    }

    static func drumRacks(in root: String) -> [String] {
        let dir = root + "/Racks/Drum Racks"
        var found: [String] = []
        guard let walker = FileManager.default.enumerator(atPath: dir) else { return [] }
        for case let path as String in walker where path.lowercased().hasSuffix(".adg") {
            found.append(dir + "/" + path)
        }
        return found.sorted()
    }

    private static var index: [String: String] = [:]
    private static var indexBuilt = false

    /// Map a rack's build-machine path onto a file that exists here.
    static func resolve(_ path: String) -> String? {
        if FileManager.default.fileExists(atPath: path) { return path }
        if let root = libraryRoot(), let r = path.range(of: "Core Library/") {
            let candidate = root + "/" + path[r.upperBound...]
            if FileManager.default.fileExists(atPath: candidate) { return candidate }
        }
        if !indexBuilt { buildIndex() }
        return index[(path as NSString).lastPathComponent]
    }

    private static func buildIndex() {
        indexBuilt = true
        guard let root = libraryRoot() else { return }
        guard let walker = FileManager.default.enumerator(atPath: root + "/Samples") else { return }
        for case let rel as String in walker {
            let lower = rel.lowercased()
            guard lower.hasSuffix(".wav") || lower.hasSuffix(".aif") || lower.hasSuffix(".aiff") else { continue }
            let full = root + "/Samples/" + rel
            let key = (rel as NSString).lastPathComponent
            if index[key] == nil { index[key] = full }
        }
    }

    // MARK: kit construction

    /// Turn a rack into a kit, keeping the destination slots' MIDI notes and only
    /// moving the sounds across, so the drumKAT's own kit mapping still applies.
    static func kit(from url: URL, template: Kit) -> (kit: Kit, loaded: Int, branches: Int)? {
        guard let parsed = parse(url) else { return nil }
        let ordered = parsed.branches.sorted { $0.note < $1.note }

        var result = template
        result.name = parsed.name
        result.instrument = nil

        // Place each pad by what it sounds like (kick → slot 1, snare → slot 2, …)
        // rather than by the rack's own note numbers, which are arbitrary.
        var placed: [(slot: Int, path: String)] = []
        var taken = Set<Int>()
        for branch in ordered {
            guard let path = branch.samples.lazy.compactMap({ resolve($0) }).first else { continue }
            let name = (path as NSString).lastPathComponent
            if let want = PadMapper.index(for: name), !taken.contains(want) {
                taken.insert(want)
                placed.append((want, path))
            } else {
                placed.append((-1, path))
            }
        }
        var free = (0..<16).filter { !taken.contains($0) }
        for i in placed.indices where placed[i].slot < 0 {
            guard let slot = free.first else { break }
            free.removeFirst()
            placed[i].slot = slot
        }

        var loaded = 0
        for item in placed where item.slot >= 0 {
            result[item.slot].filePath = item.path
            result[item.slot].layers = nil
            loaded += 1
        }
        return (result, loaded, min(16, ordered.count))
    }
}
