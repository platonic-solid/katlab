# What is this? — KATLab

**In one sentence:** a small, free Mac app that lets a **drumKAT EZ** pad
controller make sound on its own — plug the pad in, launch KATLab, hit pads,
sound comes out. **No music software (DAW) involved.**

![KATLab icon](Assets/AppIcon-1024.png)

## The idea, in everyday terms

A **drumKAT EZ** is a board of 10 rubber pads plus 6 trigger inputs (for
kick/snare pedals and the like). When you hit a pad, the controller sends a
**MIDI note** over USB — just a number, like "note 36". It does not send sound.

Normally you need a big music program (a DAW) plus a virtual instrument to turn
those numbers into drum sounds. KATLab is the tiny missing piece: it listens to
the notes and plays a sound for each pad — instantly.

![KATLab main window](docs/screenshot-main.png)

## How it works

![From a pad hit to sound — how KATLab works](docs/diagram-signal-flow.svg)

1. A hit sends a MIDI note over USB.
2. KATLab's **CoreMIDI** input hears it (it connects to *every* MIDI source).
3. The kit maps that note number to a pad.
4. The pad has a sound: one of 13 built-in synthesized drums, or your own
   sample, SoundFont, Ableton rack, etc.
5. A 32-voice audio engine plays it through the pad's velocity curve, gain,
   pan and tune → your speakers.

The window is laid out like the instrument: ten pad outlines (measured contour
data), six trigger inputs, a 16×2 LCD, and an inspector for the selected pad.

## What you can do with it

| Action | Result |
| --- | --- |
| click a pad | plays it and selects it for editing |
| hit a real pad | plays the mapped sound and flashes the pad on screen |
| drag a `.wav / .aiff / .mp3` onto a pad | assigns that sample |
| **choose sample…** | file picker for the selected pad |
| **built-in** | pick a synthesized sound instead |
| **learn** | next note arriving from the drumKAT is assigned to that pad |
| **panel** / **panel off** | folds the side panel away and shrinks the window |
| **back** / **front** | flips the board to an about panel and back |
| **monitor** | shows MIDI arriving — channel, note, velocity |
| **Kits** | new / save / open, load a sample folder, browse Ableton racks, import a SoundFont |
| drag the curve's ends | sets where the pad starts responding and where it tops out |
| **shape** · **calibrate** · **reset** | bend the response curve — or fit it to how *you* play |

### Why "learn" matters

The drumKAT sends whatever note numbers its currently loaded kit defines — not
fixed pad numbers. If hitting a physical pad plays the wrong sound: click the
pad you *want*, press **learn**, then hit the physical pad once. Unmapped notes
show up in the status bar instead of disappearing.

## Bringing your own sounds

KATLab accepts a lot of different sources:

- **13 built-in synthesized drums** — it makes sound before you load anything.
- **Your own samples** — drag a `.wav .aiff .mp3` onto a pad or use *choose sample…*.
- **A folder of samples** — `Kits → Load sample folder…`; the **filename**
  decides the pad (`kick`/`bd` → pad 1, `snare`/`sd` → 2, `CHH` → 3, …);
  two files that name the same drum (`kick_soft`, `kick_hard`) become
  **velocity layers**.
- **SoundFont (`.sf2`, `.dls`)** — one file with a multi-sampled kit;
  *Kits → Import SoundFont…* (plus macOS's built-in General MIDI drums).
- **Ableton Drum Racks (`.adg`)** — read live from the installed Live library.
- **A KATLab kit (`.json`)** — portable, editable, shareable.
- **Machine banks** — folders under
  `~/Library/Application Support/KATLab/banks/` with a `bank.json` + samples.

## Other screenshots

![KATLab about panel](docs/screenshot-about.png)

![KATLab MIDI monitor](docs/screenshot-monitor.png)

## Run it / build it

Download the latest build from
[GitHub Releases](https://github.com/platonic-solid/katlab/releases) — a
universal macOS app (Apple Silicon + Intel, macOS 13+), ad-hoc signed (right-click
→ **Open** the first time), then:

```sh
open build/KATLab.app
```

Or build it — needs Xcode Command Line Tools, no package dependencies:

```sh
./build.sh
```

`build.sh` compiles arm64 + x86_64, `lipo`s them together, writes `Info.plist`
from `Sources/Version.swift` (current version **1.1.0**), and ad-hoc signs.

## Limits, honestly

- **macOS only.** SwiftUI/AppKit, AVFoundation, CoreMIDI, macOS system instruments.
  (A cross-platform Rust port is only a plan in [`ROADMAP.md`](ROADMAP.md).)
- **Unofficial / fan-made.** No manufacturer affiliation; bundles no owner's
  manual, factory firmware, factory samples or artwork. Bring your own samples
  or SoundFonts. "drumKAT" is used only to describe compatibility.
- **Notes only.** The EZ doesn't transmit CC except from foot/breath and doesn't
  receive notes — KATLab can't change the unit's trigger curves, thresholds or kits.
- **One audio output** (the system default device).
- Which ear half is 7 vs 8 (9 vs 0) follows the instrument's layout — if your
  unit is numbered the other way, the pad *labels* swap, not the audio.
- Ableton racks are read live from the installed Live library; uninstall Live
  and those kits lose their samples.
- Not yet importable: `.sfz`, and the drumKAT's own `.syx` kit dumps.
- Slider edits are written to the kit ~0.6 s after you stop moving them.

## Self-tests (for the curious)

```sh
APP=build/KATLab.app/Contents/MacOS/KATLab
$APP --selftest        # renders every pad, measures output peak
$APP --midi-selftest   # virtual MIDI source -> app -> pad
$APP --logic-selftest  # learn, curves, calibration, monitor, persistence, routing
$APP --adg-selftest    # finds the Live library and loads a test rack
```

Full usage table and kit format: [`README.md`](README.md). Roadmap (incl. the
Rust port plan): [`ROADMAP.md`](ROADMAP.md).
