import QtQuick
import qs.Commons

// Marca de seleção: placa de gelo com um floco que gira a cada troca de item.
Rectangle {
  id: selo
  property int passo: 0
  Cores { id: cores }

  radius: Math.max(10, Style.cornerRadius)
  color: cores.gelo
  border.width: 1
  border.color: cores.bordaGelo

  Behavior on x { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
  Behavior on y { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }

  Floco {
    anchors { top: parent.top; right: parent.right; margins: 5 }
    tamanho: 11
    cor: cores.floco
    rotation: selo.passo * 60
    Behavior on rotation { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
  }
}
