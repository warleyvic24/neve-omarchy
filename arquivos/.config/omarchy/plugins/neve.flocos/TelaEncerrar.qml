import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons
import "Lista.js" as Lista

// Lista de apps abertos. Um Enter arma, o segundo encerra.
Rectangle {
  id: tela
  property var apps: []
  property int atual: 0
  property int armado: -1
  property int passo: 0
  signal encerrar(int pid)
  signal cancelado()

  readonly property int linha: 48
  readonly property int visiveis: Math.max(1, Math.min(apps.length, 8))

  width: 480
  height: 52 + visiveis * linha + 62
  radius: 16
  color: Commons.Color.menu.background
  border.width: 1
  border.color: cores.bordaGelo
  focus: true
  Cores { id: cores }

  function nome(app) {
    var entrada = DesktopEntries.heuristicLookup(app.classe)
    return entrada && entrada.name ? entrada.name : (app.classe || app.titulo)
  }
  function ir(indice) {
    if (apps.length === 0 || indice === atual) return
    atual = indice
    armado = -1
    passo += 1
  }
  function enter() {
    if (apps.length === 0) return
    var estado = Lista.confirmar(armado, atual)
    armado = estado.armado
    if (estado.encerrar) tela.encerrar(apps[atual].pid)
  }

  Keys.onPressed: function(tecla) {
    if (tecla.key === Qt.Key_Escape) tela.cancelado()
    else if (tecla.key === Qt.Key_Up) tela.ir(Lista.andar(tela.atual, -1, tela.apps.length))
    else if (tecla.key === Qt.Key_Down || tecla.key === Qt.Key_Tab) tela.ir(Lista.andar(tela.atual, 1, tela.apps.length))
    else if (!tecla.isAutoRepeat && (tecla.key === Qt.Key_Return || tecla.key === Qt.Key_Enter)) tela.enter()
    else return
    tecla.accepted = true
  }

  MouseArea { anchors.fill: parent }

  Row {
    x: 20
    y: 18
    spacing: 8
    Floco { tamanho: 16; cor: cores.floco; anchors.verticalCenter: parent.verticalCenter }
    Text {
      textFormat: Text.PlainText
      text: "Forçar encerrar"
      color: Commons.Color.menu.text
      font.family: Style.font.family
      font.pixelSize: 15
      font.bold: true
    }
  }

  ListView {
    id: lista
    x: 12
    y: 52
    width: tela.width - 24
    height: tela.visiveis * tela.linha
    clip: true
    model: tela.apps
    currentIndex: tela.atual
    // A linha escolhida fica sempre à vista: não se encerra o que não se vê.
    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
    highlightFollowsCurrentItem: false
    highlight: SeloGelo {
      passo: tela.passo
      width: lista.width
      height: tela.linha - 4
      y: lista.currentItem ? lista.currentItem.y + 2 : 0
    }

    delegate: Item {
      id: item
      required property int index
      required property var modelData
      width: lista.width
      height: tela.linha

      IconImage {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 28
        source: {
          var entrada = DesktopEntries.heuristicLookup(item.modelData.classe)
          return Quickshell.iconPath(entrada && entrada.icon ? entrada.icon : item.modelData.classe, "application-x-executable")
        }
      }
      Column {
        x: 52
        width: parent.width - 80
        anchors.verticalCenter: parent.verticalCenter
        Text {
          textFormat: Text.PlainText
          width: parent.width
          elide: Text.ElideRight
          text: tela.nome(item.modelData)
          color: Commons.Color.menu.text
          font.family: Style.font.family
          font.pixelSize: 13
        }
        Text {
          textFormat: Text.PlainText
          width: parent.width
          elide: Text.ElideRight
          text: item.modelData.janelas > 1 ? item.modelData.janelas + " janelas" : item.modelData.titulo
          color: Util.alpha(Commons.Color.menu.text, 0.62)
          font.family: Style.font.family
          font.pixelSize: 11
        }
      }
      MouseArea {
        anchors.fill: parent
        onClicked: tela.ir(item.index)
        onDoubleClicked: { tela.ir(item.index); tela.enter() }
      }
    }
  }

  Text {
    textFormat: Text.PlainText
    x: 20
    width: tela.width - 40
    anchors { bottom: parent.bottom; bottomMargin: 14 }
    wrapMode: Text.WordWrap
    maximumLineCount: 3
    elide: Text.ElideRight
    color: tela.armado >= 0 ? Commons.Color.urgent : Util.alpha(Commons.Color.menu.text, 0.62)
    font.family: Style.font.family
    font.pixelSize: 11
    text: {
      if (tela.apps.length === 0) return "Nenhum app aberto. Esc para sair."
      if (tela.armado < 0) return "Enter encerra o app escolhido. Esc para sair."
      var app = tela.apps[tela.armado]
      var quantas = app.janelas > 1 ? " e suas " + app.janelas + " janelas" : ""
      return "Enter de novo para encerrar " + tela.nome(app) + quantas + ". O que não foi salvo se perde."
    }
  }
}
