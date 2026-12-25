import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  // Pinentry or Polkit. stays on one until it's done, or you'd type into the wrong one
  property var service: Pinentry
  readonly property var request: service.request
  readonly property bool checking: service === Polkit && Polkit.checking
  readonly property bool typing: request?.type === "pin"
  readonly property bool repeating: typing && request.repeat !== undefined
  property var shown: ({}) // the last request, or it would be empty while it slides back in
  property string error: ""
  property bool paused: false // something else has the keyboard, it only comes back when asked again

  panelWidth: 380
  atTop: true
  modal: true
  asks: true
  open: request !== null || checking
  WlrLayershell.layer: WlrLayer.Overlay // over fullscreen windows too
  WlrLayershell.keyboardFocus: open && !paused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  onRequestChanged: {
    pinField.text = "";
    repeatField.text = "";

    if (!request) {
      return;
    }

    shown = request;
    error = request.error ?? "";
    (request.type === "pin" ? pinField : buttons).forceActiveFocus(); // typing may not be updated yet

    if (error) {
      shake.restart();
    }
  }

  // "_OK" is a shortcut for O in other programs
  function label(text, fallback) {
    return (text ?? fallback).replace(/_(.)/, "$1");
  }

  function pickService() {
    const other = service === Pinentry ? Polkit : Pinentry;

    if (!open && other.request) {
      service = other;
    }
  }

  onOpenChanged: Qt.callLater(pickService)
  Component.onCompleted: pickService() // could be waiting already

  Connections {
    target: Pinentry

    function onRequestChanged() {
      Qt.callLater(root.pickService);
    }
  }

  Connections {
    target: Polkit

    function onRequestChanged() {
      Qt.callLater(root.pickService);
    }
  }

  function accept() {
    if (!request) {
      return;
    }

    if (repeating && pinField.text !== repeatField.text) {
      error = request.repeatError || "They're not the same";
      repeatField.text = "";
      repeatField.forceActiveFocus();
      shake.restart();
      return;
    }

    error = "";
    root.service.answer({
      answer: "ok",
      pin: pinField.text
    });
  }

  function cancel() {
    if (open) {
      root.service.answer({
        answer: "cancel"
      });
    }
  }

  component Field: Rectangle {
    id: field

    property alias text: input.text
    property string placeholder
    property bool echo: false // show what you type

    signal accepted

    width: parent.width
    height: 40
    radius: 8
    color: Qt.alpha(Colors.surfaceText, 0.1)
    border.width: input.activeFocus ? 1 : 0
    border.color: root.error ? Colors.error : Colors.primary

    function forceActiveFocus() {
      input.forceActiveFocus();
    }

    TextInput {
      id: input

      anchors {
        fill: parent
        leftMargin: 12
        rightMargin: 12
      }
      echoMode: field.echo ? TextInput.Normal : TextInput.Password
      readOnly: root.checking
      passwordCharacter: "●"
      passwordMaskDelay: 0
      verticalAlignment: TextInput.AlignVCenter
      clip: true
      color: Colors.surfaceText
      selectionColor: Colors.primary
      selectedTextColor: Colors.surface
      font.family: "Fira Code"
      font.pixelSize: 12
      activeFocusOnTab: field.visible
      onAccepted: field.accepted()
      onTextEdited: root.error = ""
      Keys.onEscapePressed: root.cancel()

      StyledText {
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text === ""
        text: field.placeholder
        textFormat: Text.PlainText
        color: Qt.alpha(Colors.surfaceText, 0.5)
      }
    }
  }

  Item {
    width: parent.width
    height: content.height

    Column {
      id: content

      width: parent.width
      spacing: 12

      SequentialAnimation {
        id: shake

        loops: 2

        NumberAnimation {
          target: content
          property: "x"
          to: -8
          duration: 50
        }

        NumberAnimation {
          target: content
          property: "x"
          to: 8
          duration: 100
        }

        NumberAnimation {
          target: content
          property: "x"
          to: 0
          duration: 50
        }
      }

      Row {
        spacing: 12

        Icon {
          id: keyIcon
          name: root.shown.icon ?? "key"
          size: 24
          color: Colors.primary
        }

        Column {
          width: content.width - keyIcon.width - parent.spacing
          spacing: 6

          StyledText {
            visible: text !== ""
            width: parent.width
            text: root.shown.reason ?? ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 16
            font.bold: true
          }

          StyledText {
            width: parent.width
            text: (root.shown.description ?? "").trim()
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            opacity: root.shown.reason ? 0.6 : 1
          }
        }
      }

      StyledText {
        visible: text !== ""
        width: parent.width
        text: root.error
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Colors.error
      }

      Field {
        id: pinField
        visible: root.shown.type === "pin"
        placeholder: root.checking ? "Checking..." : root.label(root.shown.prompt, "PIN").replace(/: *$/, "")
        echo: root.shown.echo ?? false
        onAccepted: {
          if (root.repeating && repeatField.text === "") {
            repeatField.forceActiveFocus();
          } else {
            root.accept();
          }
        }
      }

      Field {
        id: repeatField
        visible: root.shown.type === "pin" && root.shown.repeat !== undefined
        placeholder: root.label(root.shown.repeat || undefined, "Repeat it").replace(/:$/, "")
        onAccepted: root.accept()
      }

      Row {
        id: buttons

        anchors.right: parent.right
        spacing: 8
        Keys.onReturnPressed: root.accept()
        Keys.onEnterPressed: root.accept()
        Keys.onEscapePressed: root.cancel()

        TextButton {
          visible: root.shown.type !== "message"
          text: root.label(root.shown.cancel, "Cancel")
          onClicked: root.cancel()
        }

        TextButton {
          visible: root.shown.type === "confirm" && root.shown.notOk !== undefined
          text: root.label(root.shown.notOk, "No")
          onClicked: root.service.answer({
            answer: "notOk"
          })
        }

        TextButton {
          text: root.label(root.shown.ok, "OK")
          selected: true
          onClicked: root.accept()
        }
      }
    }
  }
}
