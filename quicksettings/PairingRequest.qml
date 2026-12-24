import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  readonly property var request: BluetoothAgent.request
  readonly property string type: request?.type ?? ""
  readonly property string name: BluetoothAgent.device?.name || request?.address || ""
  readonly property bool typing: type === "pin" || type === "passkey"

  onRequestChanged: {
    input.text = "";

    if (typing) {
      input.forceActiveFocus();
    }
  }

  function accept() {
    if (!typing) {
      BluetoothAgent.answer("yes");
    } else if (input.text !== "") {
      BluetoothAgent.answer(input.text);
    }
  }

  Column {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    spacing: 16

    StyledText {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.Wrap
      maximumLineCount: 4
      elide: Text.ElideRight
      textFormat: Text.PlainText // devices choose their own names
      text: {
        switch (root.type) {
        case "show":
          return `Type this code on ${root.name}, then press Enter on it`;
        case "confirm":
          return `Does ${root.name} show the same code?`;
        case "accept":
          return `${root.name} wants to pair`;
        case "pin":
          return `Enter the code of ${root.name}. It's often 0000 or 1234`;
        case "passkey":
          return `Enter the code that ${root.name} shows`;
        default:
          return "";
        }
      }
    }

    StyledText {
      visible: text !== ""
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: (root.request?.code ?? "").replace(/^(\d{3})(\d{3})$/, "$1 $2")
      color: Colors.primary
      font.pixelSize: 32
      font.bold: true
    }

    Rectangle {
      visible: root.typing
      anchors.horizontalCenter: parent.horizontalCenter
      width: 180
      height: 40
      radius: 8
      color: Qt.alpha(Colors.surfaceText, 0.1)

      TextInput {
        id: input

        anchors.fill: parent
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Colors.surfaceText
        selectionColor: Colors.primary
        selectedTextColor: Colors.surface
        font.family: "Fira Code"
        font.pixelSize: 20
        maximumLength: root.type === "passkey" ? 6 : 16
        validator: RegularExpressionValidator {
          regularExpression: root.type === "passkey" ? /\d*/ : /[ -~]*/ // [ -~]: any normal character
        }
        onAccepted: root.accept()
        onVisibleChanged: {
          if (!visible) {
            focus = false; // or it still gets esc
          }
        }
        Keys.onEscapePressed: BluetoothAgent.reject()
      }
    }

    Row {
      id: buttons

      width: parent.width
      spacing: 4

      TextButton {
        width: acceptButton.visible ? (buttons.width - buttons.spacing) / 2 : buttons.width
        text: root.type === "confirm" || root.type === "accept" ? "No" : "Cancel"
        onClicked: BluetoothAgent.reject()
      }

      TextButton {
        id: acceptButton

        visible: root.type !== "show"
        width: (buttons.width - buttons.spacing) / 2
        text: root.type === "confirm" ? "Yes" : "Pair"
        selected: true
        onClicked: root.accept()
      }
    }
  }
}
