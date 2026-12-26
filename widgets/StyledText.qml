import QtQuick
import qs.services

Text {
  font.family: "Fira Code"
  font.pixelSize: 12 // without it, the size depends on the system's font
  color: Colors.surfaceText
  // the normal one stretches small letters, so big ones get round corners and wobbly curves
  renderType: font.pixelSize >= 40 ? Text.CurveRendering : Text.QtRendering
}
