import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "Geometria.js" as Geometria
import "Lista.js" as Lista

// omarchy-shell shell summon neve.flocos '{"tela":"encaixe"|"encerrar"}'
// Com "janela":"0x..." o encaixe vale para ela; sem, para a janela ativa.
// Alt+Tab: {"tela":"alternar","passo":1|-1} e depois {"acao":"confirmar"|"cancelar"};
// quem manda é o neve-flocos.lua.
Item {
  id: root
  property var shell
  property var manifest

  property string pedida: ""
  property string janelaPedida: ""
  property string tela: ""
  property var retrato: null
  property var janela: null
  property var monitor: null
  property var caindo: null // onde os flocos caem: {x, y, w} no monitor

  // Estado do Alt+Tab. Os pedidos podem chegar antes da lista de janelas.
  property var trocaveis: []
  property int indice: 0
  property int passos: 0
  property bool confirmarJa: false
  property bool maduro: false // um toque rápido troca sem piscar a tela
  property double confirmacaoAdiantada: 0

  function open(payloadJson) {
    var pedido = {}
    try { pedido = JSON.parse(payloadJson || "{}") || {} } catch (e) { return }
    if (pedido.tela === "alternar") return alternar(pedido)
    if (pedido.tela !== "encaixe" && pedido.tela !== "encerrar") return
    caindo = null
    tela = ""
    pedida = pedido.tela
    janelaPedida = String(pedido.janela || "")
    consultar()
  }

  function alternar(pedido) {
    if (pedido.acao === "cancelar") return sair()
    if (pedido.acao === "confirmar") {
      if (pedida !== "alternar") confirmacaoAdiantada = Date.now() // passou à frente do 1º Tab
      else if (tela === "alternar") escolher(indice)
      else confirmarJa = true
      return
    }
    var passo = pedido.passo < 0 ? -1 : 1
    if (pedida === "alternar") {
      if (tela === "alternar") indice = Lista.andar(indice, passo, trocaveis.length)
      else passos += passo
      return
    }
    caindo = null
    tela = ""
    pedida = "alternar"
    passos = passo
    confirmarJa = Date.now() - confirmacaoAdiantada < 400
    confirmacaoAdiantada = 0
    maduro = false
    espera.restart()
    consultar()
  }

  function consultar() {
    limite.restart()
    consulta.running = false
    consulta.running = true
  }

  function escolher(i) {
    var monitorAtual = retrato.monitores.filter(function(m) { return m.focused })[0] || retrato.monitores[0]
    var comandos = Lista.escolher(trocaveis[i], monitorAtual.activeWorkspace.id)
    // No clique o Alt segue apertado: o submapa precisa ser encerrado aqui.
    executar(['hl.dsp.submap("reset")'].concat(comandos))
    sair()
  }

  Timer { id: espera; interval: 130; onTriggered: root.maduro = true }
  // Consulta que falha ou trava não responde: sem desistir, o Alt+Tab ficaria mudo.
  Timer { id: limite; interval: 1500; onTriggered: root.sair() }

  function close() {
    espera.stop()
    limite.stop()
    consulta.running = false
    pedida = ""
    tela = ""
    caindo = null
  }

  function sair() {
    close()
    if (shell && typeof shell.hide === "function")
      shell.hide((manifest && manifest.id) || "neve.flocos")
  }

  function mostrar(texto) {
    limite.stop()
    var r
    try { r = JSON.parse(texto) } catch (e) { return sair() }
    retrato = r
    if (pedida === "alternar") {
      trocaveis = Lista.paraTrocar(r.janelas)
      if (trocaveis.length === 0) return sair() // o Alt solto devolve o teclado
      indice = Lista.andar(0, passos, trocaveis.length)
      tela = pedida
      if (confirmarJa) escolher(indice)
      return
    }
    if (pedida === "encaixe") {
      var endereco = janelaPedida || r.ativa
      janela = r.janelas.filter(function(j) { return j.address === endereco })[0] || null
      if (!janela) return sair()
      monitor = r.monitores.filter(function(m) { return m.id === janela.monitor })[0] || r.monitores[0]
    }
    tela = pedida
  }

  function executar(comandos) {
    if (comandos.length > 0)
      Quickshell.execDetached(["sh", "-c", 'for c; do hyprctl dispatch "$c"; done', "sh"].concat(comandos))
  }

  function encaixar(nome) {
    if (nome === "mosaico") {
      executar(Geometria.mosaico(janela.address))
      return sair()
    }
    var caixa = Geometria.encaixe(Geometria.area(monitor), nome, retrato.opcoes)
    executar(Geometria.comandos(janela.address, caixa))
    tela = ""
    if (!caixa || Style.reduceMotion) return sair()
    caindo = { x: caixa.x - monitor.x, y: caixa.y - monitor.y - retrato.opcoes.barra, w: caixa.w }
  }

  // Só encerra se o processo ainda tiver janela: o número pode ter sido reusado.
  function encerrar(pid) {
    Quickshell.execDetached(["sh", "-c",
      'hyprctl -j clients | jq -e --argjson p "$1" "any(.pid == \\$p)" >/dev/null && kill -KILL "$1"',
      "sh", String(pid)])
    sair()
  }

  Process {
    id: consulta
    command: [Qt.resolvedUrl("consulta.sh").toString().replace(/^file:\/\//, "")]
    stdout: StdioCollector {
      onStreamFinished: if (root.pedida !== "" && text.length > 0) root.mostrar(text)
    }
  }

  OverlayWindow {
    id: painel
    shown: root.tela !== "" && (root.tela !== "alternar" || root.maduro)
    // No Alt+Tab o teclado é do Hyprland: o foco não sai da janela.
    shownKeyboardFocus: root.pedida === "alternar" ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "neve-flocos"

    MouseArea {
      anchors.fill: parent
      onClicked: {
        if (root.tela === "alternar") root.executar(['hl.dsp.submap("reset")'])
        root.sair()
      }
    }

    Loader {
      active: root.tela === "alternar"
      anchors.fill: parent
      sourceComponent: Item {
        TelaAlternar {
          anchors.centerIn: parent
          larguraMaxima: parent.width - 48
          // Muitas janelas, ou tela pequena: encolhe em vez de cortar.
          scale: Math.min(1, (parent.height - 48) / height)
          janelas: root.trocaveis
          atual: root.indice
          onEscolhido: function(i) { root.escolher(i) }
        }
      }
    }

    Loader {
      active: root.tela === "encaixe"
      focus: active
      anchors.fill: parent
      sourceComponent: Item {
        TelaEncaixe {
          focus: true
          // Perto do botão verde: canto de cima da janela, sem sair da tela.
          x: Math.max(12, Math.min(root.janela.at[0] - root.monitor.x, parent.width - width - 12))
          y: Math.max(56, Math.min(root.janela.at[1] - root.monitor.y + 6, parent.height - height - 12))
          onEscolhido: function(nome) { root.encaixar(nome) }
          onCancelado: root.sair()
        }
      }
    }

    Loader {
      active: root.tela === "encerrar"
      focus: active
      anchors.fill: parent
      sourceComponent: Item {
        TelaEncerrar {
          anchors.centerIn: parent
          focus: true
          apps: Lista.paraEncerrar(root.retrato.janelas)
          onEncerrar: function(pid) { root.encerrar(pid) }
          onCancelado: root.sair()
        }
      }
    }
  }

  // Janela separada e atravessável: os flocos não pegam clique nem teclado.
  OverlayWindow {
    shown: root.caindo !== null
    shownKeyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "neve-flocos-queda"
    mask: Region {}

    Loader {
      active: root.caindo !== null
      x: active ? root.caindo.x : 0
      y: active ? root.caindo.y : 0
      sourceComponent: QuedaFlocos {
        width: root.caindo ? root.caindo.w : 0
        height: 200
        onFim: root.sair()
      }
    }
  }
}
