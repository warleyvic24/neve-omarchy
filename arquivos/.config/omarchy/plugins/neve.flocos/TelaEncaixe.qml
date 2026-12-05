import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Geometria.js" as Geometria

// Cartão com as posições de encaixe, em duas fileiras de cinco.
Rectangle {
  id: tela
  signal escolhido(string nome)
  signal cancelado()
  property int atual: 0
  property int passo: 0

  readonly property var opcoes: [
    { nome: "metade-esq", rotulo: "Metade esquerda" },
    { nome: "metade-dir", rotulo: "Metade direita" },
    { nome: "tela", rotulo: "Tela toda" },
    { nome: "centro", rotulo: "Centro" },
    { nome: "mosaico", rotulo: "Mosaico" },
    { nome: "terco-esq", rotulo: "Terço esquerdo" },
    { nome: "terco-centro", rotulo: "Terço do meio" },
    { nome: "terco-dir", rotulo: "Terço direito" },
    { nome: "dois-tercos-esq", rotulo: "2/3 esquerda" },
    { nome: "dois-tercos-dir", rotulo: "2/3 direita" }
  ]
  readonly property int colunas: 5
  readonly property int celulaL: 108
  readonly property int celulaA: 92

  width: colunas * celulaL + 24
  height: 2 * celulaA + 24
  radius: 16
  color: Commons.Color.menu.background
  border.width: 1
  border.color: cores.bordaGelo
  focus: true
  Cores { id: cores }
  // Ponteiro parado embaixo do menu não escolhe nada.
  PointerMoveGate { id: ponteiro; referenceItem: tela }

  function ir(indice) {
    if (indice < 0 || indice >= opcoes.length || indice === atual) return
    atual = indice
    passo += 1
  }

  Keys.onPressed: function(tecla) {
    if (tecla.key === Qt.Key_Escape) tela.cancelado()
    else if (tecla.key === Qt.Key_Left) tela.ir(tela.atual - 1)
    else if (tecla.key === Qt.Key_Right || tecla.key === Qt.Key_Tab) tela.ir(tela.atual + 1)
    else if (tecla.key === Qt.Key_Up) tela.ir(tela.atual - tela.colunas)
    else if (tecla.key === Qt.Key_Down) tela.ir(tela.atual + tela.colunas)
    else if (tecla.key === Qt.Key_Return || tecla.key === Qt.Key_Enter || tecla.key === Qt.Key_Space)
      tela.escolhido(tela.opcoes[tela.atual].nome)
    else return
    tecla.accepted = true
  }

  // Engole o clique no fundo do cartão, para não fechar.
  MouseArea { anchors.fill: parent }

  SeloGelo {
    passo: tela.passo
    x: 12 + (tela.atual % tela.colunas) * tela.celulaL + 3
    y: 12 + Math.floor(tela.atual / tela.colunas) * tela.celulaA + 3
    width: tela.celulaL - 6
    height: tela.celulaA - 6
  }

  Grid {
    x: 12
    y: 12
    columns: tela.colunas

    Repeater {
      model: tela.opcoes
      Item {
        id: celula
        required property int index
        required property var modelData
        width: tela.celulaL
        height: tela.celulaA

        // Miniatura da tela com a posição pintada.
        Rectangle {
          id: mini
          anchors.horizontalCenter: parent.horizontalCenter
          y: 18
          width: 64
          height: 40
          radius: 5
          color: "transparent"
          border.width: 1
          border.color: Util.alpha(Commons.Color.menu.text, 0.35)

          Repeater {
            model: celula.modelData.nome === "mosaico"
              ? [{ x: 4, y: 4, w: 31, h: 32 }, { x: 38, y: 4, w: 22, h: 15 }, { x: 38, y: 22, w: 22, h: 14 }]
              : [Geometria.encaixe({ x: 0, y: 0, w: 64, h: 40 }, celula.modelData.nome, { fora: 4, entre: 3, barra: 0, borda: 0 })]
            Rectangle {
              required property var modelData
              x: modelData.x
              y: modelData.y
              width: modelData.w
              height: modelData.h
              radius: 2
              color: Util.alpha(cores.destaque, tela.atual === celula.index ? 0.95 : 0.6)
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          anchors.horizontalCenter: parent.horizontalCenter
          y: 66
          text: celula.modelData.rotulo
          color: Commons.Color.menu.text
          font.family: Style.font.family
          font.pixelSize: 10
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          onPositionChanged: function(mouse) { if (ponteiro.moved(this, mouse)) tela.ir(celula.index) }
          onClicked: tela.escolhido(celula.modelData.nome)
        }
      }
    }
  }
}
