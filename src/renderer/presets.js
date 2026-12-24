// Encoding only. Silence settings stay separate: quality must not change what gets cut.
const QUALITIES = {
  low: { name: "Low", encoderPreset: "fast", profile: "main" },
  medium: { name: "Medium", encoderPreset: "medium", profile: "high" },
  high: { name: "High", encoderPreset: "slow", profile: "high" },
  ultra: { name: "Ultra", encoderPreset: "slow", profile: "high" },
};

// quality: [video Mbps, audio kbps, sample rate]
const PLATFORMS = {
  youtube: {
    name: "YouTube",
    low: [2, 128, 44100],
    medium: [8, 192, 48000],
    high: [16, 256, 48000],
    ultra: [35, 320, 48000],
  },
  instagram: {
    name: "Instagram",
    low: [1, 128, 44100],
    medium: [3, 128, 44100],
    high: [5, 192, 48000],
    ultra: [8, 256, 48000],
  },
  tiktok: {
    name: "TikTok",
    low: [1.5, 128, 44100],
    medium: [3, 128, 48000],
    high: [5, 192, 48000],
    ultra: [8, 256, 48000],
  },
  facebook: {
    name: "Facebook",
    low: [1, 128, 44100],
    medium: [2, 128, 48000],
    high: [4, 192, 48000],
    ultra: [8, 256, 48000],
  },
  twitter: {
    name: "X (Twitter)",
    low: [1, 128, 44100],
    medium: [2, 128, 48000],
    high: [4, 192, 48000],
    ultra: [6, 256, 48000],
  },
  linkedin: {
    name: "LinkedIn",
    low: [1.5, 128, 44100],
    medium: [3, 192, 48000],
    high: [6, 256, 48000],
    ultra: [12, 320, 48000],
  },
};

const presetSettings = (platform, quality) => {
  const [videoBitrate, audioBitrate, sampleRate] = PLATFORMS[platform][quality];
  const { profile } = QUALITIES[quality];
  // YouTube ultra is the one preset that trades a lot of time for quality.
  const encoderPreset =
    platform === "youtube" && quality === "ultra" ? "veryslow" : QUALITIES[quality].encoderPreset;
  return { videoBitrate, encoderPreset, profile, audioBitrate, sampleRate };
};

// Loaded by a <script> tag in the app and by require() in the test.
if (typeof module !== "undefined") module.exports = { PLATFORMS, QUALITIES, presetSettings };
