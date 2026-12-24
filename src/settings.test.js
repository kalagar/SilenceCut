const assert = require("node:assert");
const path = require("path");
const { cutterArgs, outputPath } = require("./settings");
const { PLATFORMS, QUALITIES, presetSettings } = require("./renderer/presets");

const silence = { level: -30, duration: 0.5 };
for (const platform of Object.keys(PLATFORMS)) {
  for (const quality of Object.keys(QUALITIES)) {
    const preset = presetSettings(platform, quality);
    assert(!("level" in preset) && !("duration" in preset)); // Quality must not change what is cut
    cutterArgs({ ...silence, videoCodec: "libx264", ...preset }); // Throws if invalid
  }
}

const valid = { ...silence, videoCodec: "libx264", ...presetSettings("tiktok", "low") };
assert.deepStrictEqual(cutterArgs(valid).slice(0, 8), [
  "-sl", "30", "-sd", "0.5", "-vc", "libx264", "-vb", "1500k",
]);
for (const bad of [{ level: 30 }, { level: NaN }, { videoCodec: "-y" }, { videoBitrate: "8M" }]) {
  assert.throws(() => cutterArgs({ ...valid, ...bad }), /Check the/);
}
assert.throws(() => cutterArgs(undefined), /Check the/);

const dir = path.resolve("/videos");
const taken = [path.join(dir, "a-cut.mp4"), path.join(dir, "a-cut-2.mp4")];
const name = (file, folder) => outputPath(path.join(dir, file), folder, (p) => taken.includes(p));
assert.strictEqual(name("a.mp4"), path.join(dir, "a-cut-3.mp4"));
assert.strictEqual(name("b.webm"), path.join(dir, "b-cut.mp4"));
assert.strictEqual(name("a.mp4", path.resolve("/out")), path.resolve("/out/a-cut.mp4"));
console.log("settings ok");
