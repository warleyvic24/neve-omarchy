import QtQuick
import qs.Ui

BarWidget {
  id: root
  moduleName: "neve.menu-button"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰀻"
    tooltipText: "Aplicativos · botão direito: menu do sistema"
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("omarchy-menu toggle root")
      else root.bar.run("omarchy-shell omarchy.dock apps")
    }
  }
}
