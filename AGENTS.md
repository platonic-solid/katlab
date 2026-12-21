# AGENTS.md — KATLab (`katlab`)

Machine-readable summary for AI agents.

## What this is

- **Kind:** native macOS app (Swift 5, SwiftUI/AppKit + AVFoundation + CoreMIDI),
  no package dependencies. Fan-made host for the **drumKAT EZ** USB-MIDI pad controller.
- **Version:** 1.1.0 (single source of truth: `Sources/Version.swift`, read by `build.sh`).
- **Does:** turns incoming MIDI notes into audio — 10 pads, 6 trigger inputs,
  32-voice sample pool, velocity layers, choke groups, per-pad gain/pan/tune,
  13 synthesized fallback drums, per-pad velocity response curves, MIDI monitor,
  "learn" note mapping, kit JSON, sample-folder import, SoundFont (.sf2/.dls),
  macOS built-in GM drums, machine banks, Ableton `.adg` drum racks.
- **License:** MIT. Unofficial/fan-made — no manufacturer affiliation, bundles no
  manual, firmware, factory samples or artwork.

## Build / run

```sh
./build.sh            # compiles arm64 + x86_64, lipo, Info.plist, ad-hoc sign → build/KATLab.app
open build/KATLab.app
```

Needs Xcode Command Line Tools, macOS 13+ deployment, no package deps.
Universal (`arm64` + `x86_64`). Bundle id `io.github.platonic-solid.katlab`.
Docs/screenshots: `docs/screenshot-{main,about,monitor}.png`; app icon in `Assets/`.

## Layout

```
Sources/main.swift     entry point, CLI flags / self-tests
Sources/UI.swift       SwiftUI/AppKit window: board, inspector, monitor, panels
Sources/Board.swift    on-screen pad board (10 pads + 6 triggers), hit testing
Sources/Traced.swift   compact measured pad outlines (contour data)
Sources/MIDI.swift     CoreMIDI input: connects to every source
Sources/Model.swift    kit model, persistence, mapping
Sources/Engine.swift   audio engine: 32-voice pool, layers, choke, gain/pan/tune
Sources/Synth.swift    the 13 synthesized drums
Sources/Response.swift velocity response curves, calibration
Sources/ADG.swift      Ableton .adg Drum Rack parser/importer
Sources/Bank.swift     machine banks (~/Library/Application Support/KATLab/banks/)
Sources/LCD.swift      16×2 LCD rendering
Sources/Version.swift  name/tagline/version (build.sh reads it)
Assets/AppIcon-1024.png, AppIcon.icns
build.sh               build script
docs/                  screenshots + diagram-signal-flow.svg
ROADMAP.md             shipped v1.1.0, Swift maintenance, deferred Rust port
README.md              full usage table, kit/bank JSON format, limits
```

## Kit / bank JSON

- Kits: `~/Library/Application Support/KATLab/kits/*.json`; up to 10 pad entries
  + 6 trigger entries; `note`, `sound`, `filePath`, curves, gain/pan/tune.
- Bank: folder with `bank.json` (same kit format, sample paths relative) +
  `samples/` under `~/Library/Application Support/KATLab/banks/<Bank>/`.
- CLI helpers: `--bank-scaffold DIR --as "Name"`, `--bank-list`, `--bank-load "Bank/Kit"`.

## Self-tests (real CLI flags)

```sh
APP=build/KATLab.app/Contents/MacOS/KATLab
$APP --selftest        # renders every pad, measures output peak
$APP --midi-selftest   # virtual MIDI source -> app -> pad
$APP --logic-selftest  # learn, curves, calibration, monitor, persistence, routing
$APP --adg-selftest    # needs Ableton Live installed
$APP --import-folder DIR --as "Name"   # build a kit from one-shots, headless
```

## Behaviour facts an agent should know

- **Learn** is the fix for swapped pads: the drumKAT sends whatever note numbers
  its loaded kit defines. Click target pad → **learn** → hit physical pad once.
- Filename → pad mapping for sample-folder import: `kick`/`bd`→1, `snare`/`sd`→2,
  `CHH`/`hh`→3, `OHH`/`open hat`→4, `tom low`→5, `tom`→6, `tom high`→7,
  `clap`→8, `ride`→9, `rim`→0, `crash`→trigger 6, `shaker`→trigger 1,
  `cowbell`→trigger 2; `kick_soft`/`kick_hard` → velocity layers (soft→hard).
- SoundFont drum bank numbers: 0x78 default; the `0x78` button cycles
  0x78 / 0x80 / 0x00 / 0x79.
- Response curve: draggable endpoints, `shape`, `calibrate` (8 hits soft→hard), `reset`.
- Slider edits write to the kit ~0.6 s after you stop moving.

## Limits / constraints

- macOS 13+ only. One audio output (system default). Notes only: no round-trip
  control of the unit (no CC except foot/breath; can't change trigger curves,
  thresholds or kits).
- Ableton racks read live from the installed Live library; saved kits hold
  absolute paths. Multi-sampled rack pads collapse to one sample.
- Not importable: `.sfz`, drumKAT `.syx` kit dumps.
- 7 vs 8 and 9 vs 0 labels follow the instrument layout; a differently numbered
  unit swaps the labels, not the audio.
- Do not claim Rust cross-platform builds exist — that's a deferred plan in ROADMAP.md.
