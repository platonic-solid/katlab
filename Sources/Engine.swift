import AVFoundation
import CoreAudio
import Foundation

/// Polyphonic one-shot player: a fixed voice pool of player -> varispeed -> mixer.
final class SampleEngine {
    private let engine = AVAudioEngine()
    let sampler = AVAudioUnitSampler()
    private let format: AVAudioFormat
    private var voices: [Voice] = []
    private var nextVoice = 0
    private var builtins: [String: AVAudioPCMBuffer] = [:]
    private var fileCache: [String: AVAudioPCMBuffer] = [:]
    private(set) var running = false
    private(set) var status = "audio: idle"
    private var meterPeak: Float = 0

    final class Voice {
        let player: AVAudioPlayerNode
        let vari: AVAudioUnitVarispeed
        var id: String?
        var choke = 0
        init(_ p: AVAudioPlayerNode, _ v: AVAudioUnitVarispeed) {
            player = p; vari = v
        }
    }

    init(voiceCount: Int = 32) {
        format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!

        for _ in 0..<voiceCount {
            let p = AVAudioPlayerNode()
            let v = AVAudioUnitVarispeed()
            engine.attach(p)
            engine.attach(v)
            engine.connect(p, to: v, format: format)
            engine.connect(v, to: engine.mainMixerNode, format: format)
            voices.append(Voice(p, v))
        }

        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)

        for (name, samples) in DrumSynth.standardKit(sampleRate: 44_100) {
            if let buf = makeBuffer(samples) { builtins[name] = buf }
        }
    }

    // MARK: lifecycle

    func start() throws {
        guard !running else { return }
        engine.prepare()
        try engine.start()
        running = true
        setDeviceBufferSize(128)
        status = "audio: \(Int(engine.outputNode.outputFormat(forBus: 0).sampleRate)) Hz"
    }

    /// Ask the default output device for a small buffer. Best effort.
    private func setDeviceBufferSize(_ frames: UInt32) {
        var device = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &device) == noErr,
              device != 0 else { return }
        var f = frames
        var bufAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyBufferFrameSize,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        AudioObjectSetPropertyData(device, &bufAddr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &f)
    }

    // MARK: playback

    func play(_ pad: PadSound, id: String, velocity: Int = 110) {
        guard running, let buf = buffer(for: pad, velocity: velocity) else { return }

        if pad.choke != 0 {
            for v in voices where v.choke == pad.choke && v.id != id {
                v.player.stop()
                v.id = nil
            }
        }

        let v = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count

        v.id = id
        v.choke = pad.choke
        v.player.stop()
        v.player.volume = Float(min(max(pad.gain, 0), 2))
        v.player.pan = Float(min(max(pad.pan, -1), 1))
        v.vari.rate = Float(pow(2.0, pad.tune / 12.0))
        v.player.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        v.player.play()
    }

    func forget(_ path: String) {
        fileCache.removeValue(forKey: path)
    }

    // MARK: buffers

    /// Load a SoundFont / DLS bank and play the kit through it.
    func loadInstrument(_ inst: Instrument) throws {
        try sampler.loadSoundBankInstrument(at: URL(fileURLWithPath: inst.path),
                                           program: UInt8(clamping: inst.program),
                                           bankMSB: UInt8(clamping: inst.bankMSB),
                                           bankLSB: 0)
    }

    func playInstrument(note: Int, velocity: Int) {
        guard running else { return }
        let n = UInt8(clamping: note)
        let v = UInt8(clamping: max(1, min(127, velocity)))
        sampler.stopNote(n, onChannel: 0)
        sampler.startNote(n, withVelocity: v, onChannel: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            self?.sampler.stopNote(n, onChannel: 0)
        }
    }

    private func buffer(for pad: PadSound, velocity: Int) -> AVAudioPCMBuffer? {
        if let layers = pad.layers, !layers.isEmpty {
            let slot = min(layers.count - 1, max(0, velocity * layers.count / 128))
            let path = layers[slot]
            if let cached = fileCache[path] { return cached }
            if let loaded = loadFile(URL(fileURLWithPath: path)) {
                fileCache[path] = loaded
                return loaded
            }
            return builtins["kick"]
        }
        if let path = pad.filePath {
            if let cached = fileCache[path] { return cached }
            guard let loaded = loadFile(URL(fileURLWithPath: path)) else { return builtins["kick"] }
            fileCache[path] = loaded
            return loaded
        }
        return builtins[pad.sound] ?? builtins["kick"]
    }

    private func makeBuffer(_ samples: [Float]) -> AVAudioPCMBuffer? {
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else {
            return nil
        }
        buf.frameLength = AVAudioFrameCount(samples.count)
        guard let channels = buf.floatChannelData else { return nil }
        for c in 0..<Int(format.channelCount) {
            for i in 0..<samples.count { channels[c][i] = samples[i] }
        }
        return buf
    }

    private func loadFile(_ url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let src = file.processingFormat
        let frames = AVAudioFrameCount(file.length)
        guard frames > 0 else { return nil }
        guard let inBuf = AVAudioPCMBuffer(pcmFormat: src, frameCapacity: frames) else { return nil }
        do { try file.read(into: inBuf) } catch { return nil }

        if src.sampleRate == format.sampleRate && src.channelCount == format.channelCount {
            return inBuf
        }

        guard let converter = AVAudioConverter(from: src, to: format) else { return nil }
        let ratio = format.sampleRate / src.sampleRate
        let capacity = AVAudioFrameCount(Double(frames) * ratio) + 1024
        guard let outBuf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }

        var supplied = false
        var error: NSError?
        converter.convert(to: outBuf, error: &error) { _, status in
            if supplied {
                status.pointee = .noDataNow
                return nil
            }
            supplied = true
            status.pointee = .haveData
            return inBuf
        }
        if error != nil { return nil }
        return outBuf
    }

    // MARK: metering (used by self-test)

    func installMeter(_ onPeak: @escaping (Float) -> Void) {
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 1024, format: nil) { buf, _ in
            guard let data = buf.floatChannelData else { return }
            var peak: Float = 0
            for c in 0..<Int(buf.format.channelCount) {
                for i in 0..<Int(buf.frameLength) {
                    peak = max(peak, abs(data[c][i]))
                }
            }
            onPeak(peak)
        }
    }
}
