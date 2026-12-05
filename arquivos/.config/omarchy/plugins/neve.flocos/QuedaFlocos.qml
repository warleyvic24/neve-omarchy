import QtQuick
import qs.Commons

// Seis flocos caem do topo da janela encaixada, por menos de 1 s.
Item {
  id: queda
  signal fim()
  Cores { id: cores }

  Repeater {
    model: 6
    Floco {
      id: um
      required property int index
      tamanho: 11 + (index * 5) % 9
      cor: cores.floco
      x: (index + 0.5) * queda.width / 6 + (index % 2 ? 14 : -10)

      ParallelAnimation {
        running: true
        NumberAnimation { target: um; property: "y"; from: 4; to: 90 + (um.index * 37) % 70; duration: 620 + (um.index * 53) % 230; easing.type: Easing.OutCubic }
        NumberAnimation { target: um; property: "rotation"; from: 0; to: um.index % 2 ? 90 : -90; duration: 800 }
        SequentialAnimation {
          PauseAnimation { duration: 450 }
          NumberAnimation { target: um; property: "opacity"; from: 1; to: 0; duration: 400 }
        }
      }
    }
  }

  Timer { interval: Style.duration(900); running: true; onTriggered: queda.fim() }
}
