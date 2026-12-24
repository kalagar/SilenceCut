const path = require("path");

const ENCODER_PRESETS = [
  "ultrafast", "superfast", "veryfast", "faster", "fast", "medium", "slow", "slower", "veryslow",
];

const oneOf = (...values) => (value) => values.includes(value);
const between = (min, max) => (value) => Number.isFinite(value) && value >= min && value <= max;

// setting: [label, cutter flag, check, format]
const FIELDS = {
  level: ["silence level", "-sl", (v) => Number.isInteger(v) && between(-90, -1)(v), (v) => `${-v}`],
  duration: ["silence length", "-sd", between(0.1, 60), String],
  videoCodec: ["video codec", "-vc", oneOf("h264", "libx264", "libx265"), String],
  videoBitrate: ["video bitrate", "-vb", between(0.1, 200), (v) => `${Math.round(v * 1000)}k`],
  encoderPreset: ["encoding speed", "-vp", oneOf(...ENCODER_PRESETS), String],
  profile: ["H.264 profile", "-vpr", oneOf("baseline", "main", "high"), String],
  audioBitrate: ["audio bitrate", "-ab", between(32, 512), (v) => `${v}k`],
  sampleRate: ["sample rate", "-asr", oneOf(44100, 48000), String],
};

const cutterArgs = (settings) =>
  Object.entries(FIELDS).flatMap(([key, [label, flag, isValid, format]]) => {
    const value = settings?.[key];
    if (!isValid(value)) throw new Error(`Check the ${label} setting.`);
    return [flag, format(value)];
  });

// These containers hold H.264/H.265 + AAC. Anything else (webm, avi…) becomes mp4.
const KEPT_CONTAINERS = [".mp4", ".mov", ".mkv", ".m4v"];

// "<name>-cut.<ext>", numbered so that it never replaces an existing file.
const outputPath = (input, folder, exists) => {
  const { dir, name, ext } = path.parse(input);
  const extension = KEPT_CONTAINERS.includes(ext.toLowerCase()) ? ext : ".mp4";
  const numbered = (n) =>
    path.join(folder || dir, `${name}-cut${n > 1 ? `-${n}` : ""}${extension}`);
  let n = 1;
  while (exists(numbered(n))) n += 1;
  return numbered(n);
};

module.exports = { cutterArgs, outputPath };
