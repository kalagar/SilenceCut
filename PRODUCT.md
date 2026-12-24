# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users
Primary: social video creators who post talking videos to platforms such as YouTube, TikTok and Instagram, and want the pauses gone quickly.

## Product Purpose
SilenceCut is a desktop app that removes the silent parts from videos. It succeeds when a creator can add videos, cut the pauses and get finished files back without speech being cut.

## Positioning
Private and local: videos stay on the user's computer.

## Operating Context
- Electron desktop app; its interface is HTML, CSS and JavaScript.
- Videos are added one at a time or as a queue, by file picker or drag and drop.
- The same cutter also works from the command line.

## Capabilities and Constraints
- Users set how quiet and how long a pause must be before it is cut.
- Encoding presets cover YouTube, Instagram, TikTok, Facebook, X and LinkedIn; codec, bitrate and other options can also be set by hand.
- Results are saved as `<name>-cut`, next to each video or in a chosen folder. Existing files are never replaced.
- Formats other than MP4, MOV, M4V and MKV are saved as MP4.
- Distribution goal: a ready-to-use download that non-technical creators can just open. Not true yet: Python 3 and FFmpeg are not bundled and must be installed on the computer.
- Video is converted to 8-bit 4:2:0, so HDR and 4:2:2 detail is not kept.
- Videos with a variable frame rate may drift out of sync.
- Decided 2026-12-24: the next version is a Mac-only Swift app using Apple's design system. It opens MP4, MOV and M4V only and needs no Python or FFmpeg. The facts above describe the current Electron app, which stays for now. Main screen plan: `docs/main-screen-plan.md`.

## Brand Commitments
- The confirmed name is SilenceCut. The app window still says "Silence Cutter".

## Evidence on Hand
- Product facts: `README.md`. Current interface: `src/renderer/`.
- No testimonials, usage numbers, logo or press in the repository; do not invent any.

## Product Principles
- Keep videos on the user's computer.
- Put the social video creator's job first: from raw talking video to a file ready to post.
- Never put the user's original files at risk.
