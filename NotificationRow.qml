import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Commons as Commons

import "Fonts.js" as Fonts

// One notification: hover, new and unread fills, the new bar, the unread dot,
// the app thumbnail, the metadata and text, the relative time, and the per-row
// close. A title or body too long for its one line gets a chevron that opens
// the row to its full text. It reads the row it is given and reports gestures;
// it never acts on one itself.
Rectangle {
  id: rowItem

  required property var tr
  property var row: ({})
  property bool isUnread: false
  // Arrived since the panel last closed: drawn stronger than unread, with an
  // accent bar on the left edge and a bold title. New rows are unread too.
  property bool isNew: false
  // Height of a closed row; an open one is as tall as its text needs.
  property real rowHeight: Style.space(88)
  // Whether the title and body show in full instead of one line each.
  property bool textOpen: false
  // Whether there is more text than a closed row shows. `truncated` is only
  // true while the text is cut, so an open row keeps its chevron through
  // textOpen.
  readonly property bool clipped: rowItem.textOpen || title.truncated || body.truncated
  readonly property real fullHeight: rowItem.textOpen
    ? Math.max(rowItem.rowHeight, rowCol.implicitHeight + 2 * rowCol.y)
    : rowItem.rowHeight
  // How long opening or closing the text takes; 0 for no animation, so a row
  // scrolled back into view does not replay it.
  property int foldDuration: 0
  // The image the notification itself carried (ImageCapture); "" for none.
  property string imageUrl: ""

  // The app's icon: the notification's own app_icon when it sent one (a path
  // or a theme name), else the icon of the desktop entry its app name matches.
  // Omarchy's history rarely carries app_icon, so the lookup does most of the
  // work. "" when neither resolves; the tile then shows the row's glyph.
  readonly property string iconSource: {
    var icon = String(rowItem.row.appIcon || "")
    if (icon === "") {
      var name = String(rowItem.row.app || "")
      var entry = name !== "" ? DesktopEntries.heuristicLookup(name) : null
      icon = entry ? String(entry.icon || "") : ""
    }
    if (icon === "") return ""
    if (icon.charAt(0) === "/") return "file://" + icon
    if (/^(file|image):\/\//.test(icon)) return icon
    return Quickshell.iconPath(icon, true)
  }

  signal activated()
  signal removeRequested()
  signal textToggled()

  // Relative time, in the reader's language.
  function ago(ts) {
    var t = Number(ts || 0);
    if (t <= 0)
      return "";
    var d = Math.max(0, Date.now() / 1000 - t);
    if (d < 60)
      return root.tr.t("time.now");
    if (d < 3600)
      return root.tr.t("time.minutes").arg(Math.trunc(d / 60));
    if (d < 86400)
      return root.tr.t("time.hours").arg(Math.trunc(d / 3600));
    return root.tr.t("time.days").arg(Math.trunc(d / 86400));
  }

  // Text's own "no limit", for maximumLineCount.
  readonly property int allLines: 2147483647

  // The keyboard selection: an accent fill and outline, stronger than hover.
  property bool selected: false

  width: parent ? parent.width : 0
  height: fullHeight
  // The full text is laid out at once; cut it at the row's edge while the row
  // is still growing to it.
  clip: rowItem.textOpen
  radius: Style.space(3)
  color: rowItem.selected
         ? Util.alpha(Commons.Color.accent, 0.16)
         : rowHover.hovered
           ? Util.alpha(Commons.Color.popups.text, 0.06)
           : rowItem.isNew
             ? Util.alpha(Commons.Color.accent, 0.14)
             : (rowItem.isUnread ? Util.alpha(Commons.Color.accent, 0.07) : "transparent")
  border.width: rowItem.selected ? 1 : 0
  border.color: Util.alpha(Commons.Color.accent, 0.6)

  Behavior on color {
    ColorAnimation {
      duration: 90
    }
  }

  Behavior on height {
    enabled: rowItem.foldDuration > 0
    NumberAnimation {
      duration: rowItem.foldDuration
      easing.type: Easing.OutCubic
    }
  }

  HoverHandler {
    id: rowHover
  }

  // Resolving the target is the panel's job: this only reports the gesture.
  MouseArea {
    anchors.fill: parent
    onClicked: rowItem.activated()
  }

  // New bar, along the left edge inside the row's rounding.
  Rectangle {
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.topMargin: Style.space(8)
    anchors.bottomMargin: Style.space(8)
    width: Style.space(3)
    radius: width / 2
    color: Commons.Color.accent
    visible: rowItem.isNew
  }

  // Unread dot
  Rectangle {
    id: dot
    anchors.left: parent.left
    anchors.leftMargin: Style.space(10)
    anchors.top: parent.top
    anchors.topMargin: Style.space(14)
    width: Style.space(5)
    height: width
    radius: width / 2
    color: Commons.Color.accent
    visible: rowItem.isUnread
  }

  // Thumbnail: the image the notification carried (a screenshot, a cover),
  // with the app's icon as a corner badge; else the app's icon; else the row's
  // glyph (or a bell) on a tile. An image that fails to load falls back to the
  // icon.
  Rectangle {
    id: thumb
    anchors.left: dot.right
    anchors.leftMargin: Style.space(8)
    // Centred in a closed row, and staying there when the row opens.
    y: Math.round((rowItem.rowHeight - height) / 2)
    width: Style.space(40)
    height: width
    radius: Style.space(6)
    readonly property bool showArt: cover.status === Image.Ready
    color: thumb.showArt || icon.status === Image.Ready
      ? "transparent" : Util.alpha(Commons.Color.popups.text, 0.08)

    // A photo fills its square and is rounded like the card, the way the
    // notification popup draws one (Toast.qml).
    Image {
      id: cover
      anchors.fill: parent
      source: rowItem.imageUrl
      sourceSize.width: width * 2
      sourceSize.height: height * 2
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      smooth: true
      visible: thumb.showArt
      layer.enabled: visible
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: coverMask
      }
    }

    Rectangle {
      id: coverMask
      anchors.fill: parent
      visible: false
      layer.enabled: true
      radius: thumb.radius
      color: "black"
    }

    Image {
      id: icon
      // Full size on its own; a corner badge over a cover.
      width: thumb.showArt ? Style.space(18) : parent.width
      height: width
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.rightMargin: thumb.showArt ? -Style.space(4) : 0
      anchors.bottomMargin: thumb.showArt ? -Style.space(4) : 0
      source: rowItem.iconSource
      sourceSize.width: Style.space(40) * 2
      sourceSize.height: Style.space(40) * 2
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      smooth: true
      visible: status === Image.Ready
    }

    Text {
      anchors.centerIn: parent
      visible: !thumb.showArt && icon.status !== Image.Ready
      text: String(rowItem.row.glyph || "\uf0f3")
      color: Util.alpha(Commons.Color.popups.text, 0.7)
      font.family: Style.font.family
      font.pixelSize: Style.font.heading
      textFormat: Text.PlainText
    }
  }

  Column {
    id: rowCol
    anchors.left: thumb.right
    anchors.leftMargin: Style.space(12)
    anchors.right: parent.right
    anchors.rightMargin: Style.space(40)
    // Centred in a closed row. Worked out from one line of title and body
    // whether the row is open or not, so opening adds lines below and moves
    // nothing already on screen.
    readonly property real closedHeight: meta.height
      + rowCol.spacing + title.height / Math.max(1, title.lineCount)
      + (body.visible ? rowCol.spacing + body.height / Math.max(1, body.lineCount) : 0)
    y: Math.round((rowItem.rowHeight - closedHeight) / 2)
    spacing: Style.space(2)

    Item {
      id: meta
      width: parent.width
      height: appText.implicitHeight

      Text {
        id: appText
        anchors.left: parent.left
        anchors.right: timeText.left
        anchors.rightMargin: Style.space(8)
        text: String(rowItem.row.app || rowItem.row.source || "")
        color: Util.alpha(Commons.Color.popups.text, 0.7)
        font.family: Fonts.text
        font.pixelSize: Fonts.px(Style.font.body, Fonts.meta)
        elide: Text.ElideRight
        textFormat: Text.PlainText
      }

      Text {
        id: timeText
        anchors.right: parent.right
        text: rowItem.ago(rowItem.row.ts)
        color: Util.alpha(Commons.Color.popups.text, 0.6)
        font.family: Fonts.text
        font.pixelSize: Fonts.px(Style.font.body, Fonts.meta)
        textFormat: Text.PlainText
      }
    }

    Text {
      id: title
      width: parent.width
      text: String(rowItem.row.summary || "")
      color: Commons.Color.popups.text
      font.family: Fonts.text
      font.pixelSize: Fonts.px(Style.font.body, Fonts.summary)
      font.weight: rowItem.isNew ? Font.Bold : Font.DemiBold
      // Wrap, not WordWrap: a long URL has no word break to wrap at.
      wrapMode: Text.Wrap
      maximumLineCount: rowItem.textOpen ? rowItem.allLines : 1
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }

    Text {
      id: body
      width: parent.width
      visible: String(rowItem.row.body || "") !== ""
      text: String(rowItem.row.body || "")
      color: Util.alpha(Commons.Color.popups.text, 0.8)
      font.family: Fonts.text
      font.pixelSize: Fonts.px(Style.font.body, Fonts.body)
      wrapMode: Text.Wrap
      maximumLineCount: rowItem.textOpen ? rowItem.allLines : 1
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }
  }

  // Per-row close
  DismissButton {
    anchors.right: parent.right
    anchors.rightMargin: Style.space(6)
    anchors.top: parent.top
    anchors.topMargin: Style.space(6)
    emphasised: rowItem.selected
    onClicked: rowItem.removeRequested()
  }

  // Full text, under the close button in the space the text already leaves.
  RoundButton {
    anchors.right: parent.right
    anchors.rightMargin: Style.space(6)
    y: rowItem.rowHeight - height - Style.space(6)
    visible: rowItem.clipped
    // nf-fa chevron_down: down for more, up to close.
    glyph: "\uf078"
    glyphSize: Fonts.px(Style.font.body, Fonts.meta)
    glyphRotation: rowItem.textOpen ? 180 : 0
    emphasised: rowItem.selected
    onClicked: rowItem.textToggled()
  }
}
