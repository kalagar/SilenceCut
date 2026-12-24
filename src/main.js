const { app, BrowserWindow, dialog, ipcMain, shell } = require("electron");
const path = require("path");
const { spawn } = require("child_process");

const VIDEO_EXTENSIONS = ["mp4", "mov", "mkv", "m4v"];

let mainWindow;
let currentJob = null;
let lastOutput = null;

const createWindow = () => {
  mainWindow = new BrowserWindow({
    width: 560,
    height: 520,
    minWidth: 420,
    minHeight: 480,
    webPreferences: { preload: path.join(__dirname, "preload.js") },
  });

  mainWindow.loadFile(path.join(__dirname, "renderer/index.html"));
};

app.on("ready", createWindow);

app.on("window-all-closed", () => {
  if (process.platform !== "darwin") {
    app.quit();
  }
});

app.on("activate", () => {
  if (BrowserWindow.getAllWindows().length === 0) {
    createWindow();
  }
});

app.on("will-quit", () => currentJob?.kill());

const scriptPath = () =>
  app.isPackaged
    ? path.join(process.resourcesPath, "silence_cutter.py")
    : path.join(__dirname, "../python/silence_cutter.py");

// Apps opened from Finder don't get the shell's PATH, so add the usual install folders.
const toolEnv = () =>
  process.platform === "darwin"
    ? { ...process.env, PATH: `${process.env.PATH}:/opt/homebrew/bin:/usr/local/bin` }
    : process.env;

const runCutter = (args, onProgress) =>
  new Promise((resolve) => {
    const python = process.platform === "win32" ? "python" : "python3";
    const job = spawn(python, [scriptPath(), ...args], { env: toolEnv() });
    let lastLine = "";
    let errors = "";
    currentJob = job;

    job.stdout.setEncoding("utf8").on("data", (data) => {
      lastLine = data.trim().split(/\r?\n/).pop() || lastLine;
      onProgress(lastLine);
    });
    job.stderr.setEncoding("utf8").on("data", (data) => {
      errors += data;
    });
    job.on("error", (error) => {
      currentJob = null;
      resolve({
        status: "failed",
        message:
          error.code === "ENOENT"
            ? "Python 3 was not found. Install it and try again."
            : error.message,
      });
    });
    job.on("close", (code) => {
      currentJob = null;
      if (job.killed) resolve({ status: "cancelled" });
      else if (code === 0) resolve({ status: "done", message: lastLine });
      else resolve({ status: "failed", message: errors.trim() || "Processing failed." });
    });
  });

ipcMain.handle("choose-input", async () => {
  const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
    properties: ["openFile"],
    filters: [{ name: "Videos", extensions: VIDEO_EXTENSIONS }],
  });
  return canceled ? null : filePaths[0];
});

ipcMain.handle("process-video", async (event, { input, level, duration }) => {
  if (currentJob) return { status: "failed", message: "A video is already being processed." };
  if (typeof input !== "string" || !path.isAbsolute(input)) {
    return { status: "failed", message: "Choose a video first." };
  }
  if (!Number.isInteger(level) || !(duration > 0)) {
    return { status: "failed", message: "Check the silence settings." };
  }

  const { dir, name, ext } = path.parse(input);
  const { canceled, filePath } = await dialog.showSaveDialog(mainWindow, {
    defaultPath: path.join(dir, `${name}-cut${ext}`),
    filters: [{ name: "Videos", extensions: VIDEO_EXTENSIONS }],
  });
  if (canceled) return { status: "cancelled" };

  // The save dialog has already confirmed replacing an existing file, hence -y.
  const args = ["-i", input, "-o", filePath, "-sl", `${level}`, "-sd", `${duration}`, "-y"];
  const result = await runCutter(args, (line) => {
    if (!event.sender.isDestroyed()) event.sender.send("progress", line);
  });
  if (result.status === "done") lastOutput = filePath;
  return result;
});

ipcMain.handle("cancel", () => currentJob?.kill());
ipcMain.handle("show-output", () => lastOutput && shell.showItemInFolder(lastOutput));
