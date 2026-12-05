import QtQuick
import qs.Commons
import qs.Commons as Commons

// Um botão da Central: círculo com ícone, nome e estado.
Rectangle {
  id: tile
  property string glyph: ""
  property string label: ""
  property string detail: ""
  property bool on: false
  signal clicked()

  readonly property color ink: Commons.Color.popups.text

  height: Style.space(52)
  radius: Math.max(0, Style.cornerRadius - Style.space(5))
  color: Qt.rgba(ink.r, ink.g, ink.b, area.containsMouse ? 0.10 : 0.055)
  scale: area.pressed ? 0.97 : 1
  Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }

  Rectangle {
    id: dot
    anchors.left: parent.left
    anchors.leftMargin: Style.space(10)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(32)
    height: width
    radius: width / 2
    color: tile.on ? Commons.Color.accent : Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.10)
    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: tile.glyph
      color: tile.on ? "#ffffff" : tile.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.iconLarge
    }
  }

  Column {
    anchors.left: dot.right
    anchors.leftMargin: Style.space(8)
    anchors.right: parent.right
    anchors.rightMargin: Style.space(6)
    anchors.verticalCenter: parent.verticalCenter
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: tile.label
      elide: Text.ElideRight
      color: tile.ink
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: Style.font.bodySmall
      font.weight: Font.DemiBold
    }
    Text {
      width: parent.width
      visible: tile.detail !== ""
      textFormat: Text.PlainText
      text: tile.detail
      elide: Text.ElideRight
      color: tile.ink
      opacity: 0.65
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: Style.font.caption
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: tile.clicked()
  }
}
