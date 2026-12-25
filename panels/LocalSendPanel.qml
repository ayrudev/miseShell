import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property var transfer: LocalSend.transfer
  property var shown: ({}) // the last one, or it would be empty while it slides back in
  property bool hidden: false // it's still receiving
  property bool covered: false // another panel is there, wait until it closes

  readonly property bool isText: typeof shown.text === "string"
  readonly property bool isLink: isText && /^https?:\/\/\S+$/.test(shown.text.trim())

  readonly property string title: {
    const files = shown.count === 1 ? "a file" : `${shown.count} files`;

    if (shown.state === "receiving") {
      return `Receiving ${files}`;
    } else if (shown.state === "done") {
      if (shown.failed > 0) {
        return shown.count === 1 ? "The file didn't arrive" : `${shown.failed} of ${shown.count} files didn't arrive`;
      }

      return `Received ${files}`;
    } else if (isText) {
      return `${shown.device} sent ${isLink ? "a link" : "a text"}`;
    }

    return `${shown.device} wants to send ${files}`;
  }

  panelWidth: 380
  atTop: true
  modal: true
  open: transfer !== null && !hidden && !covered && !Places.asking
  WlrLayershell.layer: WlrLayer.Overlay // over fullscreen windows too

  onTransferChanged: {
    if (!transfer) {
      hidden = false;
      return;
    }

    if (transfer.state !== "receiving") {
      hidden = false;
    }

    shown = transfer;
  }

  function formatSize(bytes) {
    const units = ["B", "KB", "MB", "GB", "TB"];
    let unit = 0;

    while (bytes >= 1000 && unit < units.length - 1) {
      bytes /= 1000;
      unit++;
    }

    return `${bytes < 10 && unit > 0 ? bytes.toFixed(1) : Math.round(bytes)} ${units[unit]}`;
  }

  function openPath(path) {
    Quickshell.execDetached(["xdg-open", path]);
    LocalSend.close();
  }

  Timer {
    interval: 10000
    running: root.open && root.transfer?.state === "done" && !hover.hovered
    onTriggered: LocalSend.close()
  }

  Item {
    width: parent.width
    height: content.height

    HoverHandler {
      id: hover
    }

    Column {
      id: content

      width: parent.width
      spacing: 12

      Row {
        width: parent.width
        spacing: 12

        LocalSendIcon {
          id: icon
          size: 24
          color: Colors.primary
          active: root.open // so it also spins when it comes and goes
          busy: LocalSend.busy
        }

        Column {
          width: parent.width - icon.width - parent.spacing
          spacing: 6

          StyledText {
            width: parent.width
            text: root.title
            textFormat: Text.PlainText // devices choose their own names
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 16
            font.bold: true
          }

          Column {
            visible: !root.isText
            width: parent.width
            opacity: 0.6

            Repeater {
              model: root.shown.names ?? []

              StyledText {
                required property string modelData
                width: parent.width
                text: modelData
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
              }
            }

            StyledText {
              readonly property int more: (root.shown.count ?? 0) - (root.shown.names?.length ?? 0)
              visible: more > 0
              text: `and ${more} more`
            }
          }

          StyledText {
            visible: root.isText
            width: parent.width
            text: root.shown.text ?? ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 8
            elide: Text.ElideRight
            opacity: 0.6
          }

          StyledText {
            visible: !root.isText
            text: root.shown.state === "receiving" ? `${root.formatSize(root.shown.received)} of ${root.formatSize(root.shown.size)}` : root.formatSize(root.shown.size ?? 0)
            opacity: 0.6
          }
        }
      }

      Rectangle {
        visible: root.shown.state === "receiving"
        width: parent.width
        height: 4
        radius: 2
        color: Qt.alpha(Colors.surfaceText, 0.2)

        Rectangle {
          width: parent.width * Math.min(1, root.shown.received / Math.max(1, root.shown.size))
          height: parent.height
          radius: 2
          color: Colors.primary

          Behavior on width {
            NumberAnimation {
              duration: 200
            }
          }
        }
      }

      Row {
        anchors.right: parent.right
        spacing: 8

        TextButton {
          visible: root.shown.state === "ask"
          text: root.isText ? "Close" : "Decline"
          onClicked: LocalSend.cancel()
        }

        TextButton {
          visible: root.shown.state === "ask" && root.isLink
          text: "Open"
          onClicked: {
            Quickshell.execDetached(["xdg-open", root.shown.text.trim()]);
            LocalSend.accept();
          }
        }

        TextButton {
          visible: root.shown.state === "ask"
          text: root.isText ? "Copy" : "Accept"
          selected: true
          onClicked: {
            if (root.isText) {
              Quickshell.execDetached(["wl-copy", "--", root.shown.text]);
            }

            LocalSend.accept();
          }
        }

        TextButton {
          visible: root.shown.state === "receiving"
          text: "Cancel"
          onClicked: LocalSend.cancel()
        }

        TextButton {
          visible: root.shown.state === "receiving"
          text: "Hide"
          onClicked: root.hidden = true
        }

        TextButton {
          visible: root.shown.state === "done"
          text: "Close"
          onClicked: LocalSend.close()
        }

        TextButton {
          visible: root.shown.state === "done" && root.shown.files.length > 0
          icon: "folder-open"
          text: "Show folder"
          onClicked: root.openPath(root.shown.files[0].replace(/\/[^/]*$/, ""))
        }

        TextButton {
          visible: root.shown.state === "done" && root.shown.files.length === 1
          text: "Open"
          selected: true
          onClicked: root.openPath(root.shown.files[0])
        }
      }
    }
  }
}
