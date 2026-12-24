import QtQuick
import qs.services

Item {
  id: root

  property bool choosing: false // the city
  property int current: 0 // the selected result

  signal cancelled

  function reset() {
    choosing = Weather.city === "";
    input.text = "";
    Weather.forget();

    if (choosing) {
      input.focusInput();
    }
  }

  function pick(result) {
    Weather.choose(result);
    reset();
  }

  implicitWidth: 220

  Column {
    anchors.fill: parent
    visible: !root.choosing
    spacing: 8

    // as tall as the month beside it
    Item {
      width: parent.width
      height: 36

      HoverBackground {
        area: cityArea
      }

      Row {
        anchors.centerIn: parent
        spacing: 6

        Icon {
          anchors.verticalCenter: parent.verticalCenter
          name: "map-pin"
          size: 14
          opacity: 0.6
        }

        StyledText {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, root.width - 24)
          text: Weather.city
          textFormat: Text.PlainText
          elide: Text.ElideRight
        }
      }

      MouseArea {
        id: cityArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          root.choosing = true;
          input.focusInput();
        }
      }
    }

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: Weather.now !== null
      spacing: 14

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: Weather.now?.icon ?? ""
        size: 44
        color: Colors.primary
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter

        StyledText {
          text: `${Weather.now?.temperature}°`
          font.pixelSize: 26
        }

        StyledText {
          text: Weather.now?.text ?? ""
          opacity: 0.6
        }
      }
    }

    Item {
      visible: Weather.now !== null
      width: parent.width
      height: 28

      Row {
        anchors.centerIn: parent
        spacing: 12

        StyledText {
          text: `Feels ${Weather.now?.feelsLike}°`
        }

        Repeater {
          model: [
            { icon: "drop", text: `${Weather.now?.humidity}%` },
            { icon: "wind", text: `${Weather.now?.wind} km/h` }
          ]

          Row {
            id: detail

            required property var modelData

            spacing: 4

            Icon {
              anchors.verticalCenter: parent.verticalCenter
              name: detail.modelData.icon
              size: 14
              opacity: 0.6
            }

            StyledText {
              text: detail.modelData.text
            }
          }
        }
      }
    }

    Column {
      width: parent.width

      Repeater {
        model: Weather.days

        Item {
          id: day

          required property int index
          required property var modelData

          width: parent.width
          height: 29

          StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: day.index === 0 ? "Today" : Qt.formatDate(day.modelData.date, "ddd")
            opacity: 0.6
          }

          Icon {
            anchors.verticalCenter: parent.verticalCenter
            x: 56
            name: day.modelData.icon
          }

          // chance of rain
          StyledText {
            anchors.verticalCenter: parent.verticalCenter
            x: 82
            visible: day.modelData.rain >= 10
            text: `${day.modelData.rain}%`
            color: Colors.primary
          }

          StyledText {
            anchors {
              right: high.left
              verticalCenter: parent.verticalCenter
            }
            text: `${day.modelData.low}°`
            opacity: 0.6
          }

          StyledText {
            id: high

            anchors {
              right: parent.right
              verticalCenter: parent.verticalCenter
            }
            width: 42
            horizontalAlignment: Text.AlignRight
            text: `${day.modelData.high}°`
          }
        }
      }
    }
  }

  StyledText {
    anchors.centerIn: parent
    visible: !root.choosing && Weather.now === null
    text: Weather.failed ? "Couldn't get the weather" : "Getting the weather..."
    opacity: 0.6
  }

  Column {
    anchors.fill: parent
    visible: root.choosing
    spacing: 8

    SearchField {
      id: input

      width: parent.width
      placeholder: "Your city, then enter"
      onTextChanged: Weather.forget()
      onAccepted: {
        if (Weather.results.length > 0) {
          root.pick(Weather.results[root.current]);
        } else if (text.trim() !== "" && !Weather.searching) {
          root.current = 0;
          Weather.search(text.trim());
        }
      }
      onUp: root.current = Math.max(0, root.current - 1)
      onDown: root.current = Math.min(Weather.results.length - 1, root.current + 1)
      onCancelled: {
        if (Weather.city === "") {
          root.cancelled();
        } else {
          root.choosing = false;
        }
      }
    }

    Repeater {
      model: Weather.results

      Rectangle {
        id: result

        required property int index
        required property var modelData

        width: parent.width
        height: 34
        radius: 8
        color: Qt.alpha(Colors.surfaceText, index === root.current ? 0.12 : 0)

        Column {
          anchors {
            left: parent.left
            right: parent.right
            margins: 8
            verticalCenter: parent.verticalCenter
          }

          StyledText {
            width: parent.width
            text: result.modelData.name
            textFormat: Text.PlainText
            elide: Text.ElideRight
          }

          StyledText {
            width: parent.width
            text: result.modelData.region
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: 10
            opacity: 0.6
          }
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onPositionChanged: root.current = result.index
          onClicked: root.pick(result.modelData)
        }
      }
    }

    StyledText {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      visible: text !== ""
      text: Weather.searching ? "Searching..." : Weather.searchMessage
      opacity: 0.6
    }
  }
}
