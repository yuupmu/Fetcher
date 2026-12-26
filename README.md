# Fetcher

A Mac app for finding the samples you already have. Search your whole library in one place, preview instantly, and drag what you need into your DAW.

**[Download for Mac](https://github.com/yuupmu/Fetcher/releases/latest/download/Fetcher.zip)** (macOS 14 or later, Apple silicon and Intel)

![Fetcher showing search results for "bass"](docs/screenshot.png)

*The packs in the screenshot are made-up demo packs with generated sounds.*

## What it does

- **Search** by name, pack, folder, tag, key or BPM. Try `174 bass`, `snare` or `F#m`.
- **Search in other languages.** `스네어`, `スネア`, `军鼓` and `caisse claire` all find snares.
- **Preview** by clicking a sample. Click anywhere on a waveform to play from that point.
- **Drag** a sample straight into your DAW or Finder.
- **Tags in a tree.** A snare is also tagged as drums, so either one finds it.
- **Edit tags, BPM and key** with a right-click, for one sample or many. You can add your own tags.
- **Save BPM ranges.** Right-click in the BPM menu to save or delete them.
- **Likes, collections and packs**, plus a list of recently added samples.
- **New samples** in your folders show up while the app is open.
- **Interface languages:** English, Korean, Japanese, Chinese (Simplified and Traditional), Spanish, French and German.

Fetcher never renames, moves or changes your samples. Edits are stored in the app only. It makes no network requests.

## Install

1. [Download Fetcher.zip](https://github.com/yuupmu/Fetcher/releases/latest/download/Fetcher.zip), open it, and move Fetcher to your Applications folder.
2. Open Fetcher. macOS will block it the first time, because the app is not notarized by Apple. Close that message.
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**. You only need to do this once.
4. Click **+** next to SOURCES to add your sample folders.

## Shortcuts

| Key | Action |
| --- | --- |
| `↑` `↓` | Move through the list and play |
| `Space` | Play or pause |
| `Return` | Play from the start |
| `L` | Like |
| `R` | Repeat |
| `M` | Mute |
| `⌘F` | Search |
| `⌘,` | Settings |

## Good to know

- Splice downloads and the factory samples of Ableton Live and FL Studio are added automatically if they are in their usual locations.
- Tags, BPM and key come from file and folder names, using fixed rules. If the name says nothing, they stay empty until you add them. Only the length and waveform are read from the audio.
- Fetcher starts at 80% volume the first time and remembers what you set after that.
- It reads WAV, AIFF, MP3, FLAC, OGG, Opus, WavPack, M4A (AAC and Apple Lossless), CAF, AU, SD2 and Wave64 files, plus less common ones such as MP2, AC-3 and AMR. Files your version of macOS cannot decode are left out of the list.
- WAV, AIFF and MP3 files are dragged out as they are. Everything else is converted to WAV when you drag it, so any DAW can use it. The copies are saved in `~/Music/Fetcher/Converted WAV`.
- Your edits, likes and collections are saved in `~/Library/Application Support/Fetcher`.
- The translations have not been checked by native speakers. Corrections are welcome in `Sources/Fetcher/L10n.swift` (interface) and `Sources/Fetcher/Words.swift` (tags and search words).

## Development

Fetcher is written in Swift with SwiftUI and AppKit, and has no dependencies. You need Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/yuupmu/Fetcher.git
cd Fetcher
./build_app.sh        # builds Fetcher.app for this Mac
./scripts/check.sh    # tests it with a generated demo library (needs Python 3)
```

The checks play no sound and do not touch your samples or app data. `./build_app.sh --release` makes `Fetcher.zip` for Apple silicon and Intel.

## License

[MIT](LICENSE). Fetcher is not affiliated with Splice, Ableton or Image-Line.
