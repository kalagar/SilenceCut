const { contextBridge, ipcRenderer, webUtils } = require("electron");

contextBridge.exposeInMainWorld("cutter", {
  chooseInput: () => ipcRenderer.invoke("choose-input"),
  pathForFile: (file) => webUtils.getPathForFile(file),
  process: (job) => ipcRenderer.invoke("process-video", job),
  cancel: () => ipcRenderer.invoke("cancel"),
  showOutput: () => ipcRenderer.invoke("show-output"),
  onProgress: (callback) => ipcRenderer.on("progress", (_event, line) => callback(line)),
});
