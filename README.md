<img src="assets/icon.png" alt="" width="96">

# SilenceCut

A Mac app that removes the silent parts from videos. Videos stay on your computer.

* See the pauses on a waveform, and change what counts as one.
* Hear the result before you export.

## Run the app

Needs macOS 26. Building it needs Xcode with Swift 6.2 or later.

```bash
./mac/run.sh              # build and open
./mac/run.sh talk.mov     # the same, with a video open
```

To install it, run this after `run.sh`:

```bash
cp -R mac/.build/SilenceCut.app /Applications/
```

## Use the app

1. Drop an MP4, MOV or M4V video on the window, or press ⌘O.
2. Adjust the cuts:
   * **Silence below**: how quiet a pause must be. If speech gets cut, lower it, for example to -40 dB.
   * **Longer than**: the shortest pause to cut.
   * **Breathing room**: how much of the pause to leave at each side of a cut.
3. Click a pause on the waveform to keep it. Click it again to cut it.
4. Switch between **Original** and **Cut** to compare. Pick a speed from 1× to 2× if you want;
   it applies to the export too.
5. Press ⌘E to export.

The result is saved as `<name>-cut.mp4` next to the video. Existing files are never replaced.

| Key | Action |
| --- | --- |
| Space | Play or pause |
| ← / → | Previous or next pause |
| Return | Keep or cut the pause at the playhead |
| ⌘+ / ⌘− / ⌘0 | Zoom in, zoom out, show the whole video |

The app opens one video at a time. Exports are H.264 at Apple's highest quality, with no other
formats or bitrates to choose from yet.

## Tests

```bash
swift test --package-path mac
```

## License

MIT
