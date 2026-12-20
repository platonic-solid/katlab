# KATLab project timeline

## Shipped — v1.1.0 (Swift, macOS)

- Native SwiftUI/AppKit host for the drumKAT EZ over USB-MIDI.
- Universal macOS binary: `arm64` + `x86_64`, macOS 13+.
- Ten pads, six trigger inputs, 32-voice sample pool, velocity layers, choke
  groups, per-pad gain/pan/tune, and thirteen synthesized fallback drums.
- Per-pad velocity response curves, draggable endpoints, shape, calibration.
- MIDI monitor and **learn** note mapping.
- Kit JSON persistence, sample-folder import with filename mapping, SoundFont
  (SF2/DLS) import, macOS built-in GM drums, machine banks.
- Ableton `.adg` Drum Rack browser and importer.
- Self-tests for audio, MIDI, logic, and ADG import.
- Independent fan-made distribution: no owner's manual, factory firmware,
  factory samples, or manufacturer artwork bundled.

## Next — Swift maintenance

- Fix issues found on Apple Silicon and Intel Macs.
- Add automated build/artifact CI and notarization when signing credentials are
  available.
- Keep feature work here small while the cross-platform design is pending.

## Deferred — cross-platform Rust port

**Decision:** stay Swift for the current macOS release; revisit the Rust port in
a future session. The Swift app remains the reference implementation and the
source of truth for self-tests and sound behaviour.

**Goal:** one Rust codebase producing native builds for macOS (universal),
Windows, and Linux.

**Proposed stack**

| Area | Crate / tool |
|---|---|
| UI | `eframe` / `egui` |
| Audio output | `cpal` |
| Audio decoding | `symphonia` |
| MIDI input | `midir` |
| SoundFont playback | `rustysynth` (SF2) |
| Kit/config JSON | `serde`, `serde_json`, `dirs` |
| File dialogs | `rfd` |
| Ableton `.adg` parsing | `flate2`, `quick-xml` |
| Packaging / CI | `cargo-dist` or GitHub Actions matrix |

**Phases**

1. **Core crate** — kit model and JSON, pad mapping, velocity curves, synth
   fallback, bank discovery/scaffolding, `.adg` parser; port the existing
   self-tests as headless Rust tests.
2. **Audio and MIDI** — `cpal` callback mixer, 32-voice pool, sample loading
   through `symphonia`, SF2 through `rustysynth`, `midir` input, learn mode,
   metering.
3. **egui front end** — custom pad board and hit-testing, inspector, curve
   editor, MIDI monitor, rack browser, file drag/drop, performance layout.
4. **Packaging** — macOS universal binary, Windows installer/zip, Linux
   AppImage/deb; GitHub Actions matrix; smoke tests for each platform.

**Known portability notes**

- The macOS built-in GM drums come from Apple's system DLS bank. Rust has no
  portable DLS equivalent: either bundle a permissively licensed GM SF2 or drop
  the one-click built-in GM and keep SF2 import.
- Ableton Live library locations differ by OS and version; keep discovery where
  possible and add a folder-picker fallback.
- AIFF/CAF/M4A coverage depends on the decoder; decide during audio work which
  formats remain supported.
- The manual stays out of both implementations.
- Exit criteria: parity with v1.1.0 Swift features (except DLS/GM if replaced),
  green self-tests, and release artifacts for macOS, Windows, and Linux.
