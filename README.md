# SilenceCut

A desktop app that removes the silent parts from videos. Videos stay on your computer.

* Add one video or a whole queue, by file picker or drag and drop.
* Choose how quiet and how long a pause must be before it is cut.
* Use encoding presets for YouTube, Instagram, TikTok, Facebook, X and LinkedIn, or set
  the codec, bitrate and other options yourself.

The same cutter also works from the command line.

## Prerequisites

* [Python 3](https://www.python.org/downloads/)
* [FFmpeg](https://ffmpeg.org/download.html), with `ffmpeg` and `ffprobe` on your `PATH`
* [Node.js](https://nodejs.org/), to run or build the app from source

On macOS: `brew install python3 ffmpeg node`

On Ubuntu/Debian: `sudo apt install python3 ffmpeg nodejs npm`

On Windows, add FFmpeg to your `PATH` with this
[guide](https://www.wikihow.com/Install-FFmpeg-on-Windows).

## Run the app

```bash
npm install
npm start
```

`npm run make` builds an installable package in `out/`. Python and FFmpeg are not bundled,
so they must be installed on any computer that runs it.

Results are saved as `<name>-cut`, next to each video or in a folder you choose. Existing
files are never replaced. Formats other than MP4, MOV, M4V and MKV are saved as MP4.

## Command line

```bash
python3 python/silence_cutter.py -i input.mp4 -o output.mp4
```

| Option | Meaning | Default |
| --- | --- | --- |
| `-i`, `--input` | Input video (required) | |
| `-o`, `--output` | Output video (required) | |
| `-y`, `--overwrite` | Replace the output file if it exists | off |
| `-sl`, `--silence_level` | Sound below minus this many dB is silence | `30` |
| `-sd`, `--silence_duration` | Shortest silence to cut, in seconds | `0.5` |
| `-vc`, `--video_codec` | Video codec. `h264` uses the Mac's hardware encoder and falls back to `libx264`; elsewhere it is `libx264` | `h264` |
| `-vb`, `--video_bitrate` | Video bitrate | `8M` |
| `-vp`, `--video_preset` | Encoding speed (ignored by the Mac's hardware encoder) | `medium` |
| `-vpr`, `--video_profile` | H.264 profile (ignored for `libx265`) | `high` |
| `-ac`, `--audio_codec` | Audio codec | `aac` |
| `-ab`, `--audio_bitrate` | Audio bitrate | `128k` |
| `-asr`, `--audio_sample_rate` | Audio sample rate | `48000` |

If speech gets cut, raise `--silence_level` (in the app, use a lower number such as -40 dB).
If pauses are left in, do the opposite.

## Known limits

* Video is converted to 8-bit 4:2:0, so HDR and 4:2:2 detail is not kept.
* Videos with a variable frame rate, such as some phone and screen recordings, may drift
  out of sync.

## Tests

```bash
npm test
```

## License

MIT
