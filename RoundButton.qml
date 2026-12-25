import QtQuick
import qs.Commons
import qs.Commons as Commons

// A glyph on a circle that fills on hover, large enough to hit without aiming:
// the close button on rows and group headers, and a row's full-text chevron.
Rectangle {
  id: root

  required property string glyph
  property real glyphSize: Style.font.display
  property real glyphRotation: 0
  // Dimmed until hovered, or until its row is the keyboard selection.
  property bool emphasised: false

  signal clicked()

  width: Style.space(28)
  height: width
  radius: width / 2
  color: hover.hovered
    ? Util.alpha(Commons.Color.popups.text, 0.14)
    : "transparent"

  Behavior on color {
    ColorAnimation {
      duration: 90
    }
  }

  Text {
    anchors.centerIn: parent
    text: root.glyph
    rotation: root.glyphRotation
    color: hover.hovered || root.emphasised
      ? Commons.Color.popups.text
      : Util.alpha(Commons.Color.popups.text, 0.45)
    font.family: Style.font.family
    font.pixelSize: root.glyphSize
    textFormat: Text.PlainText
  }

  HoverHandler {
    id: hover
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
