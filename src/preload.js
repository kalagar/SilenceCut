const { contextBridge, ipcRenderer, webUtils } = require("electron");

contextBridge.exposeInMainWorld("cutter", {
  chooseInputs: () => ipcRenderer.invoke("choose-inputs"),
  chooseFolder: () => ipcRenderer.invoke("choose-folder"),
  pathForFile: (file) => webUtils.getPathForFile(file),
  process: (job) => ipcRenderer.invoke("process-video", job),
  cancel: () => ipcRenderer.invoke("cancel"),
  showOutput: (output) => ipcRenderer.invoke("show-output", output),
  onProgress: (callback) => ipcRenderer.on("progress", (_event, line) => callback(line)),
});
