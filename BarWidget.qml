import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.thestandardissue.fbdl"

  readonly property string scriptPath: Qt.resolvedUrl("scripts/fbdl").toString().replace("file://", "")
  readonly property string downloadLocation: setting("downloadLocation", "~/Downloads/facebook")
  readonly property string cookiesBrowser: setting("cookiesBrowser", "none")

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Progress reported by scripts/fbdl while it runs.
  property string downloadPart: ""   // "video", "audio" or "file"
  property int downloadPercent: -1   // -1 until a size is known
  property bool merging: false

  readonly property string progressLabel: {
    if (merging) return "Merging video and audio…"
    var what = downloadPart === "audio" ? "audio" : "video"
    return downloadPercent >= 0
      ? "Downloading " + what + "… " + downloadPercent + "%"
      : "Downloading…"
  }

  function startDownload() {
    if (download.running) return
    downloadPart = ""
    downloadPercent = -1
    merging = false
    download.running = true
  }

  // Lines look like "progress video 45" or "merging"; anything else is ignored.
  function readProgress(line) {
    var words = String(line || "").trim().split(" ")
    if (words[0] === "merging" && words.length === 1) {
      merging = true
    } else if (words[0] === "progress" && words.length === 3
               && ["video", "audio", "file"].indexOf(words[1]) !== -1
               && /^-?[0-9]{1,3}$/.test(words[2])) {
      downloadPart = words[1]
      downloadPercent = Math.max(-1, Math.min(100, parseInt(words[2], 10)))
      merging = false
    }
  }

  // Empty URL argument = read the link from the clipboard.
  Process {
    id: download
    command: [root.scriptPath, "", root.downloadLocation, root.cookiesBrowser]
    stdout: SplitParser {
      onRead: function (line) { root.readProgress(line) }
    }
  }

  // Create the folder first so opening it works before the first download.
  Process {
    id: openFolder
    command: ["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh",
              root.downloadLocation.replace(/^~/, Quickshell.env("HOME"))]
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: !download.running ? "󰇚"
      : (root.downloadPercent >= 0 && !root.merging) ? "󰇚 " + root.downloadPercent + "%"
      : "󰇚…"
    active: download.running
    tooltipText: download.running
      ? root.progressLabel + " (middle-click: cancel)"
      : "Download Facebook video from clipboard (right-click: open folder)"

    onPressed: function (buttonCode) {
      if (buttonCode === Qt.LeftButton) {
        root.startDownload()
      } else if (buttonCode === Qt.RightButton) {
        openFolder.running = true
      } else if (buttonCode === Qt.MiddleButton) {
        // Sends SIGTERM; the script then stops yt-dlp too.
        download.running = false
      }
    }
  }
}
