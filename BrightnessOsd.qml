import Quickshell.Io

Osd {
  id: root

  // one folder per backlight, named after the driver
  readonly property string folder: "/sys/class/backlight"
  property string backlight: "" // stays empty if there is none

  readonly property int current: Number(currentFile.text())
  readonly property int max: Number(maxFile.text())

  value: max > 0 ? current / max : 0
  icon: "\u{f0599}" // sun
  label: `${Math.round(value * 100)}%`
  onValueChanged: show()

  // just use the first backlight
  Process {
    command: ["ls", root.folder]
    running: true
    stdout: StdioCollector {
      onStreamFinished: root.backlight = text.trim().split("\n")[0]
    }
  }

  FileView {
    id: currentFile
    path: root.backlight ? `${root.folder}/${root.backlight}/brightness` : ""
    blockLoading: true // wait for the file, so the value is never empty
    watchChanges: true
    onFileChanged: reload()
  }

  FileView {
    id: maxFile
    path: root.backlight ? `${root.folder}/${root.backlight}/max_brightness` : ""
    blockLoading: true
  }
}
