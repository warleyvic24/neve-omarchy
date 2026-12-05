import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Menu do canto, como o menu Apple do macOS.
BarWidget {
  id: root
  moduleName: "neve.menu-button"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false
  property string armed: ""   // item que pede um segundo clique
  readonly property color ink: Commons.Color.popups.text

  // Linha vazia ({}) vira separador.
  readonly property var items: [
    { id: "about", icon: "󰋽", label: "Sobre este computador", command: "omarchy-launch-about" },
    {},
    { id: "setup", icon: "󰒓", label: "Ajustes…", command: "omarchy-menu toggle setup" },
    { id: "apps", icon: "󰀻", label: "Aplicativos", command: "omarchy-shell omarchy.dock apps" },
    { id: "menu", icon: "󰍜", label: "Menu do Omarchy", command: "omarchy-menu toggle root" },
    { id: "force", icon: "󰅙", label: "Forçar encerrar…", command: "omarchy-shell shell summon neve.flocos '{\"tela\":\"encerrar\"}'" },
    {},
    { id: "lock", icon: "󰌾", label: "Bloquear tela", command: "omarchy-system-lock" },
    { id: "suspend", icon: "󰒲", label: "Repousar", command: "systemctl suspend" },
    { id: "reboot", icon: "󰜉", label: "Reiniciar…", command: "omarchy-system reboot", confirm: true },
    { id: "shutdown", icon: "󰐥", label: "Desligar…", command: "omarchy-system shutdown", confirm: true },
    {},
    { id: "logout", icon: "󰍃", label: "Encerrar sessão…", command: "omarchy-system logout", confirm: true }
  ]

  function close() { popupOpen = false; armed = "" }
  function toggle() { armed = ""; popupOpen = !popupOpen }
  function choose(item) {
    if (item.confirm && armed !== item.id) { armed = item.id; return }
    close()
    if (root.bar) root.bar.run(item.command)
  }

  ShellIpc {
    target: "neve.menu-button"
    function toggle(): void { root.toggle() }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰜗"
    tooltipText: "Menu · botão direito: aplicativos"
    onPressed: function(b) {
      if (b === Qt.RightButton) { root.close(); if (root.bar) root.bar.run("omarchy-shell omarchy.dock apps") }
      else root.toggle()
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(280))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width

      Repeater {
        model: root.items
        delegate: Item {
          id: line
          required property var modelData
          readonly property bool divider: !modelData.id
          width: column.width
          height: divider ? Style.space(11) : Style.space(34)

          Rectangle {
            visible: line.divider
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 1
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.14)
          }
          Rectangle {
            visible: !line.divider
            anchors.fill: parent
            radius: Style.space(7)
            color: area.containsMouse ? Commons.Color.accent : "transparent"
            Text {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: line.modelData.icon || ""
              color: area.containsMouse ? "#ffffff" : root.ink
              font.family: "JetBrainsMono Nerd Font"
              font.pixelSize: Style.font.body
            }
            Text {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(38)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: root.armed !== "" && root.armed === line.modelData.id ? "Clique de novo para confirmar" : (line.modelData.label || "")
              color: area.containsMouse ? "#ffffff" : root.ink
              font.family: "JetBrainsMono Nerd Font"
              font.pixelSize: Style.font.body
            }
            MouseArea {
              id: area
              anchors.fill: parent
              enabled: !line.divider
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.choose(line.modelData)
            }
          }
        }
      }
    }
  }
}
