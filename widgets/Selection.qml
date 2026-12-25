import QtQuick
import qs.services

// glides to the selected item of a list or grid
Rectangle {
  required property Flickable view
  property bool animated: true
  readonly property Item item: view.currentItem

  parent: view.contentItem // so it scrolls along
  visible: item !== null
  x: item?.x ?? 0
  y: item?.y ?? 0
  width: item?.width ?? 0
  height: item?.height ?? 0
  radius: 8
  color: Qt.alpha(Colors.surfaceText, 0.12)

  component Glide: NumberAnimation {
    duration: 150
    easing.type: Easing.OutCubic
  }

  Behavior on x {
    enabled: animated
    Glide {}
  }

  Behavior on y {
    enabled: animated
    Glide {}
  }

  Behavior on height {
    enabled: animated
    Glide {}
  }
}
