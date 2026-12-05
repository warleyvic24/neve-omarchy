import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import qs.Ui

BarWidget {
  id: root
  moduleName: "neve.minimizadas"

  property var janelas: []

  visible: janelas.length > 0
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight

  property bool pendente: false

  // Se chegar um evento durante a leitura, lê de novo quando ela terminar.
  function atualizar() {
    if (lista.running) pendente = true
    else lista.running = true
  }

  Process {
    id: lista
    command: ["hyprctl", "clients", "-j"]
    onExited: if (root.pendente) { root.pendente = false; Qt.callLater(root.atualizar) }
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.janelas = JSON.parse(text).filter(w => w.workspace.name === "special:minimizadas")
            .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
        } catch (e) {
          root.janelas = []
        }
      }
    }
  }

  // Só lê quando alguma janela abre, fecha, muda de área ou de título.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["openwindow", "closewindow", "movewindowv2", "windowtitlev2"].indexOf(event.name) < 0) return
      if (event.name === "windowtitlev2" && root.janelas.length === 0) return
      root.atualizar()
    }
  }

  Component.onCompleted: atualizar()

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "▾ " + root.janelas.length
    tooltipText: root.janelas.length ? "Restaurar: " + root.janelas.map(w => w.title).join(" · ") : ""
    onPressed: function() {
      const w = root.janelas[0]
      if (!w || !root.bar || !/^0x[0-9a-f]+$/.test(w.address)) return
      root.bar.run("a=$(hyprctl activeworkspace -j | jq -r .id); hyprctl dispatch \"hl.dsp.window.move({ workspace = \\\"$a\\\", window = \\\"address:" + w.address + "\\\" })\"")
    }
  }
}
