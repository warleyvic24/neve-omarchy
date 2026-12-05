import QtQuick
import qs.Ui

// Lupa na barra: abre o Spotlight.
BarWidget {
  id: root
  moduleName: "neve.busca"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰍉"
    tooltipText: "Buscar · Super + Espaço"
    onPressed: function() { if (root.bar) root.bar.run("omarchy-shell shell toggle io.github.maajix.spotlight '{}'") }
  }
}
