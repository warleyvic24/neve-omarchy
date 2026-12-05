import QtQuick

// Floco de seis braços desenhado, para não depender da fonte.
Item {
  id: floco
  property real tamanho: 14
  property color cor: "white"
  readonly property real traco: Math.max(1, tamanho * 0.072)

  width: tamanho
  height: tamanho

  Repeater {
    model: 6
    Item {
      required property int index
      anchors.fill: parent
      rotation: index * 60

      Rectangle {
        x: (floco.tamanho - floco.traco) / 2
        width: floco.traco
        height: floco.tamanho / 2
        radius: width / 2
        color: floco.cor
        antialiasing: true
      }
      Repeater {
        model: [-48, 48]
        Rectangle {
          required property int modelData
          x: (floco.tamanho - floco.traco) / 2
          y: floco.tamanho * 0.16 - height
          width: floco.traco
          height: floco.tamanho * 0.16
          radius: width / 2
          color: floco.cor
          antialiasing: true
          transformOrigin: Item.Bottom
          rotation: modelData
        }
      }
    }
  }
}
