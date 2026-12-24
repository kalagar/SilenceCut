const $ = (id) => document.getElementById(id);
let input = null;
let busy = false;

const setStatus = (text, isError = false) => {
  $("status").textContent = text;
  $("status").classList.toggle("error", isError);
};

const setInput = (file) => {
  if (!file) return;
  input = file;
  $("file-name").textContent = file.split(/[\\/]/).pop();
  $("file-hint").textContent = "Click or drop to change";
  $("start").disabled = false;
  $("show").hidden = true;
  setStatus("");
};

const setBusy = (value) => {
  busy = value;
  $("controls").disabled = value;
  $("start").disabled = value;
  $("cancel").hidden = !value;
  $("progress").hidden = !value;
  $("progress").removeAttribute("value");
};

$("choose").addEventListener("click", async () => setInput(await window.cutter.chooseInput()));

document.addEventListener("dragover", (event) => {
  event.preventDefault();
  document.body.classList.toggle("dragging", !busy);
});
document.addEventListener("dragleave", () => document.body.classList.remove("dragging"));
document.addEventListener("drop", (event) => {
  event.preventDefault();
  document.body.classList.remove("dragging");
  const file = event.dataTransfer.files[0];
  if (file && !busy) setInput(window.cutter.pathForFile(file));
});

window.cutter.onProgress((line) => {
  if (!busy) return;
  setStatus(line);
  const percent = line.match(/(\d+)%$/);
  if (percent) $("progress").value = Number(percent[1]);
});

$("form").addEventListener("submit", async (event) => {
  event.preventDefault();
  $("show").hidden = true;
  setStatus("");
  setBusy(true);
  const result = await window.cutter.process({
    input,
    level: -$("level").valueAsNumber,
    duration: $("duration").valueAsNumber,
  });
  setBusy(false);
  if (result.status === "done") {
    setStatus(`Done. ${result.message}`);
    $("show").hidden = false;
  } else if (result.status === "cancelled") {
    setStatus("Cancelled.");
  } else {
    setStatus(result.message, true);
  }
});

$("cancel").addEventListener("click", () => window.cutter.cancel());
$("show").addEventListener("click", () => window.cutter.showOutput());
