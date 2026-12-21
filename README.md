# KATLab

> **New here?** Read the [plain-English explainer](EXPLAINER.md) — the big picture, diagrams and screenshots — or the [agent notes](AGENTS.md).

A small, independent macOS host for the **drumKAT EZ** USB-MIDI pad controller.
Plug the pad in, launch KATLab, hit pads — sound comes out, with no DAW involved.

> **Unofficial / fan-made.** KATLab is not affiliated with or endorsed by the
> original manufacturer. It bundles no owner's manual, factory firmware, factory
> samples, or manufacturer artwork. Pad outlines are a measured layout for the
> on-screen instrument; bring your own samples or SoundFonts.

![KATLab icon](Assets/AppIcon-1024.png)

The window is laid out like the instrument: ten pads, six trigger inputs, a 16×2
character LCD, and an inspector for the selected pad. The pad outlines are stored
as compact contour data in `Sources/Traced.swift` so the on-screen board keeps the
instrument's proportions.

## Screenshots

Actual app, running with the built-in Demo Kit:

![KATLab main window](docs/screenshot-main.png)

![KATLab about panel](docs/screenshot-about.png)

![KATLab MIDI monitor](docs/screenshot-monitor.png)

Current version **1.1.0**. `build.sh` reads the version out of
`Sources/Version.swift`, so the title bar, About panel and bundle agree.

## Run it

Download the latest build from [GitHub Releases](https://github.com/platonic-solid/katlab/releases).

The release is a universal macOS app (Apple Silicon + Intel, macOS 13 or later),
ad-hoc signed. Because it is ad-hoc signed and not notarized, macOS may require
right-click → **Open** the first time.

```
open build/KATLab.app
```

Or install it:

```
cp -R build/KATLab.app /Applications/
```

After rebuilding, copy the new app again, or Launchpad may keep opening the old
copy with the same bundle identifier.

## Build

Needs Xcode Command Line Tools; there are no package dependencies.

```sh
./build.sh
```

`build.sh` compiles `arm64` and `x86_64`, combines them with `lipo`, writes the
bundle's `Info.plist`, and ad-hoc signs the result.

## Using it

| Action | Result |
|---|---|
| click a pad | plays it and selects it for editing |
| hit a real pad | plays the mapped sound and flashes the pad |
| drag a `.wav / .aiff / .mp3` onto a pad | assigns that sample |
| **choose sample…** | file picker for the selected pad |
| **built-in** | pick a synthesized sound instead |
| **learn** | next note arriving from the drumKAT is assigned to that pad |
| **panel** / **panel off** | folds the side panel away and shrinks the window to wrap the instrument |
| **back** / **front** | flips the board to an about panel and back |
| **monitor** | shows MIDI arriving — channel, note, velocity, filtered |
| **Kits** | new / save / open a kit, load a sample folder, browse Ableton racks, import a SoundFont |
| *Kits → Classic ▸ …* | kits from an installed machine bank |
| drag the curve's ends | sets where the pad starts responding and where it tops out |
| **shape** | bends the response between those two ends |
| **calibrate** | hit the pad eight times, soft to hard; the curve fits what you play |
| **reset** | back to a straight line |
| *Kits → Browse Ableton drum racks…* | loads a Drum Rack from the installed Live library |
| *Kits → Load sample folder…* | imports a sample pack, placing files on pads by name |
| *Kits → Import SoundFont…* | plays the kit from an `.sf2` / `.dls` bank |
| *Kits → Use built-in GM drums* | the General MIDI kit that ships inside macOS |
| *Kits → Save as…* | writes a portable `.json` kit anywhere |

Kits are stored in `~/Library/Application Support/KATLab/kits/`.

At launch KATLab starts audio, connects to **every** MIDI source, and loads the
last kit you used. The status bar shows the MIDI source count, the audio rate and
the last note received.

## Machine banks

A **bank** is a sample set plus as many kits as you want to make from it. Banks
are folders; drop one in and it appears under *Kits ▸ Classic*:

```
~/Library/Application Support/KATLab/banks/
  My Bank/
    bank.json
    samples/…
```

`bank.json` uses the app's kit format, with sample paths relative to the bank
folder:

```json
{
  "name": "My Bank",
  "note": "where these samples came from",
  "kits": [
    {
      "name": "Dry",
      "pads": [
        { "note": 36, "sound": "kick", "filePath": "samples/kick.wav" },
        { "note": 38, "sound": "snare", "filePath": "samples/snare.wav" }
      ],
      "triggers": []
    }
  ]
}
```

A bank kit contains up to ten pad entries and six trigger entries. `note` is
shown as the submenu's tooltip. There is no limit on kits per bank.

To scaffold a bank from a folder of samples:

```sh
build/KATLab.app/Contents/MacOS/KATLab --bank-scaffold ~/Music/My\ Samples --as "My Bank"
build/KATLab.app/Contents/MacOS/KATLab --bank-list
```

`--bank-scaffold` copies only the samples it maps and writes one starter kit.
Loading a bank kit makes it the current kit — a copy, so edits are yours and
saving never touches the bank.

## Importing kits

1. **SoundFont (`.sf2`, `.dls`)** — *Kits → Import SoundFont…*. One file carries
   a multi-sampled kit; the pads play its notes. Most drum SoundFonts are General
   MIDI, so the demo kit's note numbers line up immediately. *Use built-in GM
   drums* loads the bank macOS already has. Drum banks live at different bank
   numbers depending on who made the file — the small `0x78` button in the
   inspector cycles the usual ones (0x78, 0x80, 0x00, 0x79) if a kit loads but
   stays silent.
2. **A folder of samples** — *Kits → Load sample folder…*. Filenames decide
   placement: `kick`/`bd` → 1, `snare`/`sd` → 2, `CHH`/`hh` → 3, `OHH`/`open hat`
   → 4, `tom low` → 5, `tom` → 6, `tom high` → 7, `clap` → 8, `ride` → 9,
   `rim` → 0, `crash` → trigger 6, `shaker` → trigger 1, `cowbell` → trigger 2.
   Two files that name the same drum (`kick_soft`, `kick_hard`) become
   **velocity layers**, ordered soft → hard by the words in the name. Anything
   unrecognised fills the first empty pad rather than being dropped.
3. **Ableton Drum Rack (`.adg`)** — *Kits → Browse Ableton drum racks…* reads
   racks from the installed Live library. A rack's pads are placed by what they
   sound like (kick → pad 1, snare → pad 2, …) rather than by the rack's note
   numbers. *Open rack file…* reads a `.adg` from anywhere else.
4. **A KATLab kit (`.json`)** — *Kits → Save as…* writes a portable kit; *Open
   kit file…* reads one back. These are plain JSON and can be edited or shared.
   Loading a rack does not write a file; *Save* keeps the working snapshot.

### Why "learn" matters

The drumKAT sends whatever note numbers the currently loaded kit defines — not
fixed pad numbers. If hitting a physical pad plays the wrong sound, click the pad
you *want*, press **learn**, and hit the physical pad once. Unmapped notes show
up in the status bar instead of disappearing silently.

KATLab only receives notes from the EZ; it cannot change the unit's trigger
curves, thresholds or kits. Those live on the instrument.

## Built-in sounds

Thirteen synthesized drums (kick, snare, closed/open hat, three toms, clap, ride,
rim, shaker, cowbell, crash) so the app makes sound before you load a sample.
The demo kit maps them to General MIDI drum notes.

## Self-tests

```sh
APP=build/KATLab.app/Contents/MacOS/KATLab

$APP --selftest        # renders every pad, measures output peak
$APP --midi-selftest   # virtual MIDI source -> app -> pad
$APP --logic-selftest  # learn, curves, calibration, monitor, persistence, routing
$APP --adg-selftest    # finds the Live library and loads a test rack (needs Live)
$APP --import-folder DIR --as "Name"        # build a kit from one-shots, headless
$APP --bank-scaffold DIR --as "Name"        # turn a sample folder into a bank
$APP --bank-list                            # installed banks and their kits
$APP --bank-load "My Bank/Dry"              # make a bank kit the current kit
```

## Known limits

- **macOS only.** The current app uses SwiftUI/AppKit, AVFoundation, CoreMIDI and
  macOS system instruments. A cross-platform Rust plan is tracked in
  [`ROADMAP.md`](ROADMAP.md).
- **No bundled manual.** Use the official documentation for the instrument.
- Notes only. The EZ doesn't transmit CC except from foot/breath and doesn't
  receive notes, so KATLab cannot round-trip control the unit.
- Which ear half is 7 vs 8 (and 9 vs 0) follows the instrument's layout; if a
  physical unit is numbered the other way, the pad *labels* are swapped, not the
  audio.
- One audio output: the system default device.
- Slider edits are written to the kit about 0.6 s after you stop moving them.
- Ableton racks are read live from the installed Live library, and their samples
  live inside the app bundle. Uninstall Live and those kits stop finding their
  samples (saved kits hold absolute paths).
- Multi-sampled rack pads collapse to one sample each — a 16-variant 909 kick
  becomes a single hit, not velocity layers.
- Not yet importable: `.sfz`, and the drumKAT's own `.syx` kit dumps. Until then,
  **learn** maps a drumKAT kit to the app's pads in ten hits.

## License

MIT — see [`LICENSE`](LICENSE). "drumKAT" and "drumKAT EZ" are used only to
describe compatibility; no manufacturer affiliation or endorsement is claimed.
