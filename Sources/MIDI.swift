import CoreMIDI
import Foundation

/// Listens to every MIDI source on the system and republishes note/program bytes.
final class MIDIInput {
    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    var onMessage: ((UInt8, UInt8, UInt8) -> Void)?
    var onSources: ((Int) -> Void)?

    private let counterLock = NSLock()
    private var parsed = 0
    var messageCount: Int {
        counterLock.lock()
        defer { counterLock.unlock() }
        return parsed
    }

    func start() {
        MIDIClientCreateWithBlock("KATLab" as CFString, &client) { [weak self] _ in
            self?.connectAll()
        }
        MIDIInputPortCreateWithBlock(client, "KATLab In" as CFString, &port) { [weak self] list, _ in
            self?.parse(list)
        }
        connectAll()
    }

    private func connectAll() {
        let count = MIDIGetNumberOfSources()
        for i in 0..<count {
            let source = MIDIGetSource(i)
            if source != 0 { MIDIPortConnectSource(port, source, nil) }
        }
        onSources?(Int(count))
    }

    private func parse(_ listPtr: UnsafePointer<MIDIPacketList>) {
        let list = listPtr.pointee
        var packet = list.packet
        for _ in 0..<list.numPackets {
            let bytes = withUnsafeBytes(of: packet.data) { Array($0) }
            let length = min(Int(packet.length), bytes.count)
            var i = 0
            while i < length {
                let status = bytes[i]
                if status < 0x80 { i += 1; continue }
                let command = status & 0xF0
                if command == 0xC0 || command == 0xD0 {
                    if i + 1 < length {
                        onMessage?(status, bytes[i + 1], 0)
                        counterLock.lock(); parsed += 1; counterLock.unlock()
                    }
                    i += 2
                } else {
                    guard i + 2 < length else { break }
                    onMessage?(status, bytes[i + 1], bytes[i + 2])
                    counterLock.lock(); parsed += 1; counterLock.unlock()
                    i += 3
                }
            }
            packet = MIDIPacketNext(&packet).pointee
        }
    }
}
