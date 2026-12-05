import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// Cartões das janelas, da mais recente à mais antiga. Quem anda é o Hyprland;
// esta tela só mostra e aceita clique.
Rectangle {
  id: tela
  property var janelas: []
  property int atual: 0
  property int passo: 0
  property int larguraMaxima: 1200
  signal escolhido(int indice)

  readonly property int celulaL: 204
  readonly property int celulaA: 172
  readonly property int colunas: Math.max(1, Math.min(janelas.length, Math.floor((larguraMaxima - 24) / celulaL)))

  width: colunas * celulaL + 24
  height: Math.max(1, Math.ceil(janelas.length / colunas)) * celulaA + 24
  radius: 18
  color: Commons.Color.menu.background
  border.width: 1
  border.color: cores.bordaGelo
  Cores { id: cores }
  onAtualChanged: passo += 1

  function janelaViva(address) {
    var todas = Hyprland.toplevels ? Hyprland.toplevels.values : []
    for (var i = 0; i < todas.length; i++)
      if ("0x" + todas[i].address === address) return todas[i].wayland
    return null
  }

  MouseArea { anchors.fill: parent }

  SeloGelo {
    visible: tela.janelas.length > 0
    passo: tela.passo
    x: 12 + (tela.atual % tela.colunas) * tela.celulaL + 4
    y: 12 + Math.floor(tela.atual / tela.colunas) * tela.celulaA + 4
    width: tela.celulaL - 8
    height: tela.celulaA - 8
  }

  Grid {
    x: 12
    y: 12
    columns: tela.colunas

    Repeater {
      model: tela.janelas
      Item {
        id: cartao
        required property int index
        required property var modelData
        readonly property string icone: {
          var entrada = DesktopEntries.heuristicLookup(modelData.classe)
          return Quickshell.iconPath(entrada && entrada.icon ? entrada.icon : modelData.classe, "application-x-executable")
        }
        width: tela.celulaL
        height: tela.celulaA

        Item {
          id: foto
          x: 16
          y: 18
          width: parent.width - 32
          height: 108

          ScreencopyView {
            id: miniatura
            anchors.centerIn: parent
            constraintSize: Qt.size(foto.width, foto.height)
            captureSource: tela.janelaViva(cartao.modelData.address)
            paintCursor: false
            opacity: cartao.modelData.minimizada ? 0.55 : 1
          }
          // Sem miniatura (janela guardada, por exemplo): ícone grande.
          IconImage {
            anchors.centerIn: parent
            implicitSize: 56
            visible: !miniatura.hasContent
            source: cartao.icone
          }
          Rectangle {
            visible: cartao.modelData.minimizada
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: marca.implicitWidth + 14
            height: marca.implicitHeight + 4
            radius: height / 2
            color: Commons.Color.menu.background
            border.width: 1
            border.color: cores.bordaGelo
            Text {
              id: marca
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: "minimizada"
              color: Commons.Color.menu.text
              font.family: Style.font.family
              font.pixelSize: 9
            }
          }
        }

        Row {
          x: 16
          y: 138
          width: parent.width - 32
          spacing: 6
          IconImage { implicitSize: 16; source: cartao.icone; anchors.verticalCenter: parent.verticalCenter }
          Text {
            textFormat: Text.PlainText
            width: parent.width - 22
            elide: Text.ElideRight
            text: cartao.modelData.titulo || cartao.modelData.classe
            color: Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: 11
          }
        }

        MouseArea {
          anchors.fill: parent
          onClicked: tela.escolhido(cartao.index)
        }
      }
    }
  }
}
