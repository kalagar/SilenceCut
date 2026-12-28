# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users
Primary: social video creators who post talking videos to platforms such as YouTube, TikTok and Instagram, and want the pauses gone quickly.

## Product Purpose
SilenceCut is a Mac app that removes the silent parts from videos. It succeeds when a creator can add videos, cut the pauses and get finished files back without speech being cut.

## Positioning
Private and local: videos stay on the user's computer.

## Operating Context
- Mac-only Swift app using Apple's design system. Needs macOS 26 and nothing else installed.
- One video is open at a time; a sidebar for several is planned.

## Capabilities and Constraints
- Opens MP4, MOV and M4V only.
- Users set how quiet and how long a pause must be before it is cut, and the breathing room left around each cut.
- Single pauses can be kept, and the result previewed before export.
- Preview and export run at 1× to 2× speed.
- Results are saved as `<name>-cut.mp4`, next to the video or in a chosen folder. Existing files are never replaced.
- Export is H.264 or HEVC, at Apple's highest quality, a platform preset (YouTube, Instagram, TikTok, Facebook, X, LinkedIn) or a custom bitrate.
- Distribution goal: a ready-to-use download that non-technical creators can just open. Not true yet: it is built from source.
- Main screen plan: `docs/main-screen-plan.md`.

## Brand Commitments
- The confirmed name is SilenceCut.

## Evidence on Hand
- Product facts: `README.md`. Current interface: `mac/Sources/SilenceCut/`.
- No testimonials, usage numbers, logo or press in the repository; do not invent any.

## Product Principles
- Keep videos on the user's computer.
- Put the social video creator's job first: from raw talking video to a file ready to post.
- Never put the user's original files at risk.
