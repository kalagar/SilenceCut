const { app, BrowserWindow, dialog, ipcMain, shell } = require("electron");
const fs = require("fs");
const path = require("path");
const { spawn } = require("child_process");

const { cutterArgs, outputPath } = require("./settings");

const VIDEO_EXTENSIONS = ["mp4", "mov", "mkv", "m4v", "avi", "wmv", "flv", "webm"];

let mainWindow;
let currentJob = null;
let outputFolder = null; // null means beside each video
const outputs = new Set();

const createWindow = () => {
  mainWindow = new BrowserWindow({
    width: 620,
    height: 720,
    minWidth: 420,
    minHeight: 480,
    webPreferences: { preload: path.join(__dirname, "preload.js") },
  });

  mainWindow.loadFile(path.join(__dirname, "renderer/index.html"));
  // The queue lives in the window, so its job must not outlive it.
  mainWindow.on("closed", () => currentJob?.kill());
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

ipcMain.handle("choose-inputs", async () => {
  const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
    properties: ["openFile", "multiSelections"],
    filters: [{ name: "Videos", extensions: VIDEO_EXTENSIONS }],
  });
  return canceled ? [] : filePaths;
});

ipcMain.handle("choose-folder", async () => {
  const { canceled, filePaths } = await dialog.showOpenDialog(mainWindow, {
    properties: ["openDirectory", "createDirectory"],
  });
  if (!canceled) outputFolder = filePaths[0];
  return outputFolder;
});

ipcMain.handle("process-video", async (event, { input, settings }) => {
  if (currentJob) return { status: "failed", message: "A video is already being processed." };
  if (typeof input !== "string" || !path.isAbsolute(input)) {
    return { status: "failed", message: "Choose a video first." };
  }
  let args;
  try {
    args = cutterArgs(settings);
  } catch (error) {
    return { status: "failed", message: error.message };
  }

  const output = outputPath(input, outputFolder, fs.existsSync);
  const result = await runCutter(["-i", input, "-o", output, ...args], (line) => {
    if (!event.sender.isDestroyed()) event.sender.send("progress", line);
  });
  if (result.status !== "done") return result;
  outputs.add(output);
  return { ...result, output };
});

ipcMain.handle("cancel", () => currentJob?.kill());
ipcMain.handle("show-output", (_event, output) => {
  if (outputs.has(output)) shell.showItemInFolder(output);
});
