const $ = (id) => document.getElementById(id);
const ENCODING_FIELDS = ["videoBitrate", "encoderPreset", "profile", "audioBitrate", "sampleRate"];
const NUMBER_FIELDS = ["level", "duration", "videoBitrate", "audioBitrate", "sampleRate"];

// { input, state: "waiting" | "working" | "done" | "failed" | "cancelled", message, output }
const queue = [];
let busy = false;
let cancelled = false;

const fileName = (file) => file.split(/[\\/]/).pop();

const el = (tag, props = {}, ...children) => {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
};

const render = () => {
  $("queue").replaceChildren(
    ...queue.map((item) => {
      const name = fileName(item.input);
      const row = el("li", { className: item.state }, el("strong", { textContent: name }));
      if (item.state === "done") {
        row.append(
          el("button", {
            type: "button",
            textContent: "Show file",
            ariaLabel: `Show ${fileName(item.output)}`,
            onclick: () => window.cutter.showOutput(item.output),
          })
        );
      }
      if (item.state !== "working") {
        row.append(
          el("button", {
            type: "button",
            textContent: "Remove",
            ariaLabel: `Remove ${name} from the list`,
            onclick: () => {
              queue.splice(queue.indexOf(item), 1);
              render();
            },
          })
        );
      }
      row.append(el("span", { className: "message", textContent: item.message }));
      if (item.state === "working") {
        row.append(el("progress", { max: 100, ariaLabel: `Progress for ${name}` }));
      }
      return row;
    })
  );
  $("controls").disabled = busy;
  $("start").disabled = busy || !queue.some((item) => item.state !== "done");
  $("cancel").hidden = !busy;
};

const update = (item, changes) => {
  Object.assign(item, changes);
  render();
};

const addInputs = (files) => {
  for (const input of files) {
    // A finished video can be added again, for example with other settings.
    if (input && !queue.some((item) => item.input === input && item.state !== "done")) {
      queue.push({ input, state: "waiting", message: "Waiting" });
    }
  }
  render();
};

const readSettings = () =>
  Object.fromEntries(
    ["level", "duration", "videoCodec", ...ENCODING_FIELDS].map((id) => [
      id,
      NUMBER_FIELDS.includes(id) ? Number($(id).value) : $(id).value,
    ])
  );

const applyPreset = () => {
  const custom = $("platform").value === "custom";
  $("quality").hidden = custom;
  if (custom) return;
  const settings = presetSettings($("platform").value, $("quality").value);
  for (const [id, value] of Object.entries(settings)) $(id).value = value;
};

for (const [key, { name }] of Object.entries(PLATFORMS)) $("platform").add(new Option(name, key));
$("platform").add(new Option("Custom", "custom"));
for (const [key, { name }] of Object.entries(QUALITIES)) $("quality").add(new Option(name, key));
$("quality").value = "medium";
$("platform").addEventListener("change", applyPreset);
$("quality").addEventListener("change", applyPreset);
for (const id of ENCODING_FIELDS) {
  $(id).addEventListener("input", () => {
    $("platform").value = "custom";
    applyPreset();
  });
}
$("videoCodec").addEventListener("change", () => {
  $("profile").disabled = $("videoCodec").value !== "libx264";
});
// A closed <details> would hide the browser's message about an invalid field in it.
document
  .querySelector("details")
  .addEventListener("invalid", (event) => (event.currentTarget.open = true), true);

$("choose").addEventListener("click", async () => addInputs(await window.cutter.chooseInputs()));
$("choose-folder").addEventListener("click", async () => {
  const folder = await window.cutter.chooseFolder();
  if (folder) $("folder").textContent = folder;
});

document.addEventListener("dragover", (event) => {
  event.preventDefault();
  document.body.classList.add("dragging");
});
document.addEventListener("dragleave", () => document.body.classList.remove("dragging"));
document.addEventListener("drop", (event) => {
  event.preventDefault();
  document.body.classList.remove("dragging");
  addInputs([...event.dataTransfer.files].map(window.cutter.pathForFile));
});

window.cutter.onProgress((line) => {
  const item = queue.find(({ state }) => state === "working");
  const row = document.querySelector("li.working");
  const percent = line.match(/(\d+)%$/);
  if (!item || !row || !percent) return;
  item.message = line;
  row.querySelector(".message").textContent = line;
  row.querySelector("progress").value = Number(percent[1]);
});

$("form").addEventListener("submit", async (event) => {
  event.preventDefault();
  const settings = readSettings();
  busy = true;
  cancelled = false;
  $("status").textContent = "";
  for (const item of queue) {
    if (item.state !== "done") Object.assign(item, { state: "waiting", message: "Waiting" });
  }

  // Looks the next one up each time, so videos can be added or removed meanwhile.
  let item;
  let done = 0;
  let failed = 0;
  while (!cancelled && (item = queue.find(({ state }) => state === "waiting"))) {
    update(item, { state: "working", message: "Starting" });
    const result = await window.cutter.process({ input: item.input, settings });
    if (result.status === "done") done += 1;
    if (result.status === "failed") failed += 1;
    update(item, {
      state: result.status,
      message: result.message || "Cancelled",
      output: result.output,
    });
  }

  busy = false;
  render();
  $("status").textContent = [
    cancelled && "Cancelled.",
    done && `${done} finished.`,
    failed && `${failed} failed.`,
  ]
    .filter(Boolean)
    .join(" ");
});

$("cancel").addEventListener("click", () => {
  cancelled = true;
  window.cutter.cancel();
});

applyPreset();
render();
