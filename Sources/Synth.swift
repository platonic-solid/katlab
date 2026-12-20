import Foundation

/// Tiny deterministic drum synth, so the app makes sound before any samples exist.
enum DrumSynth {
    static let names = ["kick", "snare", "hatC", "hatO", "tomL", "tomM", "tomH",
                        "clap", "ride", "rim", "shaker", "cowbell", "crash"]

    static func standardKit(sampleRate: Double) -> [String: [Float]] {
        var out: [String: [Float]] = [:]
        for n in names { out[n] = make(n, sr: sampleRate) }
        return out
    }

    static func make(_ kind: String, sr: Double) -> [Float] {
        var rng = RNG(seed: 0x1234_5678)
        var hpPrevIn: Float = 0
        var hpPrevOut: Float = 0
        func noiseHP() -> Float {
            let x = rng.next()
            let y = x - hpPrevIn + 0.97 * hpPrevOut
            hpPrevIn = x; hpPrevOut = y
            return y
        }

        switch kind {
        case "kick":
            let n = Int(sr * 0.6)
            var out = [Float](repeating: 0, count: n)
            var phase = 0.0
            for i in 0..<n {
                let t = Double(i) / sr
                let f = 45.0 + 115.0 * exp(-t * 42)
                phase += 2 * .pi * f / sr
                let env = exp(-t * 7.0)
                let click = t < 0.004 ? Float(1.0 - t / 0.004) * rng.next() * 0.35 : 0
                out[i] = Float(sin(phase) * env) + click
            }
            return out

        case "snare":
            let n = Int(sr * 0.45)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                let tone = sin(2 * .pi * 186 * t) * exp(-t * 30) * 0.35
                let body = Double(noiseHP()) * exp(-t * 22) * 0.85
                out[i] = Float(tone + body)
            }
            return out

        case "hatC", "hatO":
            let dur = kind == "hatC" ? 0.09 : 0.6
            let decay = kind == "hatC" ? 95.0 : 8.5
            let n = Int(sr * dur)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                out[i] = noiseHP() * Float(exp(-t * decay)) * 0.7
            }
            return out

        case "tomL", "tomM", "tomH":
            let base: Double = kind == "tomL" ? 92 : (kind == "tomM" ? 132 : 178)
            let n = Int(sr * 0.5)
            var out = [Float](repeating: 0, count: n)
            var phase = 0.0
            for i in 0..<n {
                let t = Double(i) / sr
                let f = base * (1.0 + 0.7 * exp(-t * 30))
                phase += 2 * .pi * f / sr
                let env = exp(-t * 8.5)
                out[i] = Float(sin(phase) * env) + noiseHP() * Float(exp(-t * 120)) * 0.15
            }
            return out

        case "clap":
            let n = Int(sr * 0.4)
            let bursts = [0.0, 0.011, 0.023, 0.035]
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                var env = 0.0
                for b in bursts { if t >= b { env += exp(-(t - b) * 190) } }
                env += exp(-t * 13) * 0.25
                out[i] = noiseHP() * Float(env) * 0.6
            }
            return out

        case "ride":
            let n = Int(sr * 1.3)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                let shimmer = sin(2 * .pi * 5230 * t) * 0.12 + sin(2 * .pi * 3710 * t) * 0.08
                out[i] = noiseHP() * Float(exp(-t * 3.1)) * 0.45 + Float(shimmer * exp(-t * 3.4))
            }
            return out

        case "rim":
            let n = Int(sr * 0.12)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                let env = exp(-t * 190)
                out[i] = Float(sin(2 * .pi * 1720 * t) * env) * 0.6 + noiseHP() * Float(env) * 0.4
            }
            return out

        case "shaker":
            let n = Int(sr * 0.16)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                out[i] = noiseHP() * Float(exp(-t * 38)) * 0.55
            }
            return out

        case "cowbell":
            let n = Int(sr * 0.42)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                let env = exp(-t * 15)
                let v = sin(2 * .pi * 542 * t) * 0.5 + sin(2 * .pi * 807 * t) * 0.5
                out[i] = Float(v * env) * 0.7
            }
            return out

        case "crash":
            let n = Int(sr * 1.7)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                out[i] = noiseHP() * Float(exp(-t * 2.3)) * 0.5
            }
            return out

        default:
            let n = Int(sr * 0.2)
            var out = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sr
                out[i] = Float(sin(2 * .pi * 440 * t) * exp(-t * 12)) * 0.4
            }
            return out
        }
    }

    struct RNG {
        var s: UInt64
        init(seed: UInt64) { s = seed &* 2654435761 &+ 1 }
        mutating func next() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let v = Double((s >> 33) & 0x7FFF_FFFF) / Double(0x7FFF_FFFF)
            return Float(v * 2 - 1)
        }
    }
}
