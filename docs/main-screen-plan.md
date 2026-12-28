# SilenceCut for Mac: main screen plan

Status: approved 2026-12-24. A Swift prototype of the riskiest parts is in `mac/`. The Electron app it replaces has been removed.

## Job

A social video creator has just recorded a talking video. They want the pauses gone, want to be sure no words were lost, and want a file ready to post.

**Success:** add a video, see and hear the result, fix the odd wrong cut, export. No editing skills needed.

## Direction

**See the silence, hear the result.** The waveform is the main control, not a picture beside a form. Every change shows up in it at once.

The app uses Apple's design system throughout: standard window, sidebar, toolbar, controls, system font, SF Symbols, and light and dark appearance. Its character comes from the waveform and how it moves, not from custom buttons.

## Chosen look

"Combined", in light and dark, from the Stitch project "SilenceCut for Mac: main screen looks". The pictures are references for mood and layout; Apple's real controls and font replace what they show.

- The video is shown whole, with nothing covering it.
- One glass panel below it holds playback, waveform, overview and the three cut controls.
- The new length (9:05) is the standout number.
- Waveform bars rise from a baseline. Speech stands above the silence line and pauses stay under it, so the line shows exactly what counts as silence.
- One accent: gold, from the Obsidian Gold design system. Dark uses `#F8CE5C` on `#0B0C10`; light uses a deeper gold, `#966800`, on `#F4F5F8`. Main buttons are `#F8CE5C` with `#0B0C10` text in both.
- Unlike the pictures: a taller waveform with no loose gaps around it, and an overview frame that shows the true visible part but never gets too small to grab.

## Layout

```text
┌──────────────┬──────────────────────────────────────────────────┐
│ Sidebar   +  │ Lesson 4.mov       [YouTube · Medium ▾] [Export]  │
├──────────────┼──────────────────────────────────────────────────┤
│ Lesson 4     │                                                  │
│ 12:40 → 9:05 │                  Video preview                   │
│              │                                                  │
│ Intro        │                                                  │
│ Exporting 40%│     ▶  3:12       [ Original | Cut ]             │
│              ├──────────────────────────────────────────────────┤
│ Q&A          │ 12:40 → 9:05      3:35 removed · 84 cuts          │
│ Exported     │ ▂▅▇▅▂····▃▆▇▆▃···▂▅▇▇▅▂·····▃▅▆▃   close-up      │
│              │ ─ ─ ─ ─ ─ ─ silence line ─ ─ ─ ─ ─ ─ ─ ─ ─ ─     │
│              │ ▁▃▅▂▃▅▁▂▅▃▂▅▃▁▂[▃▅▂]▃▅▂▃▁▅▃▂▅▃▂▁   whole video   │
│              │ Silence below ●  Longer than ●  Breathing room ● │
└──────────────┴──────────────────────────────────────────────────┘
```

In order of importance: the preview and waveform, the time saved, the three cut controls, Export, then the other videos.

- **Two waveforms.** In a 10-minute video about 900 points wide, a half-second pause is less than one point: too small to see or click. The top strip therefore shows about 30 seconds around the playhead. The lower strip shows the whole video, and dragging its frame moves the close-up. Pinch, the buttons beside the lower strip, or ⌘+ and ⌘− zoom; ⌘0 shows the whole video.
- **The cut controls sit under the waveform**, because that is what they change. In a narrow window their titles move above the sliders.
- **Export settings stay out of the way.** The toolbar menu picks platform and quality. Save folder, codec and bitrates are in that menu's "Export Settings…" popover.
- **Window:** opens around 1100 × 760, no smaller than 760 × 560. The sidebar can be hidden, and hides itself when space is tight.
- **Vertical video** is a normal case, not an exception. It fits the preview height on a plain background.

## Interaction

- **Tune:** drag the silence line up or down on the waveform, or use the slider or number field. Cuts and time saved update during the drag.
- **Breathing room:** each cut leaves a little of the original sound at both sides, so it doesn't land right on a word. 0.1 seconds a side to start with, adjustable from 0 to 0.5; 0 cuts exactly where the sound crosses the line. It never changes which pauses are found. A pause too short for it is not cut or counted. None is left at the very start or end of the video. The shaded area shows what is really removed; clicking anywhere in the pause still keeps or cuts it.
- **Keep a pause:** click a cut to keep it, click again to cut it. Undo works.
- **Kept pauses survive tuning.** If a slider moves, a pause that overlaps one the user kept stays kept.
- **Preview:** "Cut" plays the result, skipping the cuts, with no export needed. "Original" plays everything.
- **Speed:** 1× to 2×, for both previews and the exported video. Voices keep their pitch, and the new length counts it.
- **Focal moment:** switching to "Cut" closes the gaps and the speech slides together, so the time saved is visible. With Reduce Motion on, it crossfades.
- **Keyboard:** Space plays, ←/→ jump between pauses, Return keeps or cuts the selected one, ⌘O adds videos, ⌘E exports.
- **Several videos:** each keeps its own silence settings and kept pauses; a new one starts with the last settings used. "Export All" is in the File menu and beside Export. Exports run one at a time while the user carries on checking others.
- **Cuts never rely on color alone:** speech is a solid waveform, a cut is flat and recessed, and a kept pause has an outline.

## States

| State | What the user sees |
|---|---|
| First run | The whole window accepts a drop: "Drop a video to find its pauses", an Add Videos button, and "Videos stay on your Mac" |
| Analyzing | The preview plays right away; the waveform fills in from left to right |
| No pauses found | "No pauses at these settings", with the silence line still draggable |
| Everything is silent | "The whole video is below the silence line"; Export is off |
| No audio track | "This video has no sound, so there are no pauses to find" |
| Unsupported file | Names the file, and says SilenceCut opens MP4, MOV and M4V |
| Exporting | Progress in the sidebar row, with Cancel; that export keeps the settings it started with |
| Exported | "Show in Finder" on the row and in the toolbar |
| Export failed | The reason and "Try Again" on the row; no partial file is left behind |
| File moved or deleted | The row says so and offers "Locate…" |

Plan for 1 to 20 videos (typically 1 to 3), lengths from 15 seconds to 2 hours, and zero to well over 1,000 pauses.

## Must hold

- Videos never leave the Mac.
- Originals are never changed. Results are saved as `<name>-cut`, and existing files are never replaced.
- Opens MP4, MOV and M4V only. Needs nothing else installed: no Python, no FFmpeg.
- Starts at −30 dB, 0.5 seconds and 0.1 seconds of breathing room, with the platform bitrates listed below.
- Audio is analyzed once per video, so moving a slider never rescans the file.
- The old app's "Encoding speed" setting and the software H.264 option come from FFmpeg. They have no direct match in Apple's tools, so they are dropped.

## Platform bitrates

Carried over from the Electron app. Each cell is video Mbps / audio kbps / sample rate in kHz.

| Platform | Low | Medium | High | Ultra |
|---|---|---|---|---|
| YouTube | 2 / 128 / 44.1 | 8 / 192 / 48 | 16 / 256 / 48 | 35 / 320 / 48 |
| Instagram | 1 / 128 / 44.1 | 3 / 128 / 44.1 | 5 / 192 / 48 | 8 / 256 / 48 |
| TikTok | 1.5 / 128 / 44.1 | 3 / 128 / 48 | 5 / 192 / 48 | 8 / 256 / 48 |
| Facebook | 1 / 128 / 44.1 | 2 / 128 / 48 | 4 / 192 / 48 | 8 / 256 / 48 |
| X | 1 / 128 / 44.1 | 2 / 128 / 48 | 4 / 192 / 48 | 6 / 256 / 48 |
| LinkedIn | 1.5 / 128 / 44.1 | 3 / 192 / 48 | 6 / 256 / 48 | 12 / 320 / 48 |

## Not in this version

Dragging the edges of a cut, trimming, captions, effects, a multi-track timeline, accounts or uploads. SilenceCut is not a video editor.

## Prototype results

Run it with `mac/run.sh`, or `mac/run.sh some-video.mov`. Measured on an M1 Pro with generated test videos, not yet with real recordings:

1. **"Cut" preview is smooth.** 1080p and 4K played at a steady 30 frames a second across cuts, including one every 0.8 seconds. The longest single wait between frames was about 0.12 seconds.
2. **Long videos stay quick.** A 2-hour video with 2,314 pauses is read in about 5 seconds; each slider step takes under 10 ms.
3. **Detection matches the old Electron app.** The same 60 pauses, with edges within 0.001 seconds. The one difference: picture that runs on after the sound ends is now cut too.

The prototype has no sidebar yet. Export settings are in one popover beside Export: platform and quality, or a custom bitrate; H.264 or HEVC; and the save folder.

## Open decisions

- **Oldest macOS supported.** Suggested: macOS 26, the first with Apple's current Liquid Glass look. Going older reaches more people but means maintaining two looks.
- **Breathing room default.** The control is in the prototype, but 0.1 seconds is a starting guess. It still needs judging by ear with real recordings.
- **HDR video.** Today it is reduced to standard color. Suggested: decide after the prototype.
