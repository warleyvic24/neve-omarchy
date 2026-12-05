import QtQuick
import Quickshell.Io
import qs.Ui

BarWidget {
  id: root
  moduleName: "neve.minimizadas"

  property var janelas: []

  visible: janelas.length > 0
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight

  Process {
    id: lista
    command: ["hyprctl", "clients", "-j"]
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

  Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!lista.running) lista.running = true
  }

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
