import QtQuick
import qs.services
import qs.widgets

FocusScope {
  id: root

  required property var lock

  width: 340
  height: 54

  Connections {
    target: root.lock

    function onFailed() {
      input.clear();
      shake.restart();
    }

    function onFingerprintFailed() {
      shake.restart(); // and keep what you typed
    }
  }

  Rectangle {
    id: box

    width: parent.width
    height: 40
    radius: 8
    color: Qt.alpha(Colors.surfaceText, 0.1)
    border.width: root.lock.error ? 1 : 0
    border.color: Colors.error

    SequentialAnimation {
      id: shake

      loops: 2

      NumberAnimation {
        target: box
        property: "x"
        to: -8
        duration: 50
      }

      NumberAnimation {
        target: box
        property: "x"
        to: 8
        duration: 100
      }

      NumberAnimation {
        target: box
        property: "x"
        to: 0
        duration: 50
      }
    }

    Icon {
      id: lockIcon

      anchors.verticalCenter: parent.verticalCenter
      x: 12
      name: "lock"
      opacity: 0.6
    }

    TextInput {
      id: input

      anchors {
        top: parent.top
        bottom: parent.bottom
        left: lockIcon.right
        leftMargin: 10
        right: parent.right
        rightMargin: 12
      }
      focus: true
      readOnly: root.lock.checking
      echoMode: TextInput.Password
      passwordCharacter: "●"
      verticalAlignment: TextInput.AlignVCenter
      clip: true
      color: Colors.surfaceText
      selectionColor: Colors.primary
      selectedTextColor: Colors.surface
      font.family: "Fira Code"
      font.pixelSize: 12
      onAccepted: root.lock.tryPassword(text)
      onTextEdited: root.lock.error = ""
      Keys.onEscapePressed: clear()

      StyledText {
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text === ""
        text: root.lock.error || (root.lock.fingerprintReady ? "Password or fingerprint" : "Password")
        textFormat: Text.PlainText
        color: root.lock.error ? Colors.error : Qt.alpha(Colors.surfaceText, 0.5)
      }
    }
  }
}
