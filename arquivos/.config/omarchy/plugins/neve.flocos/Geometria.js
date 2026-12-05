.pragma library

// [primeira coluna, quantas colunas ocupa, total de colunas]
var FATIAS = {
  "metade-esq": [0, 1, 2], "metade-dir": [1, 1, 2],
  "terco-esq": [0, 1, 3], "terco-centro": [1, 1, 3], "terco-dir": [2, 1, 3],
  "dois-tercos-esq": [0, 2, 3], "dois-tercos-dir": [1, 2, 3],
  "tela": [0, 1, 1]
}

// area: parte livre do monitor {x, y, w, h}. opcoes: {fora, entre, barra, borda}.
// Devolve a posição e o tamanho do conteúdo da janela, ou null.
function encaixe(area, nome, opcoes) {
  var x = area.x + opcoes.fora, y = area.y + opcoes.fora
  var w = area.w - 2 * opcoes.fora, h = area.h - 2 * opcoes.fora
  var esquerda, largura

  if (nome === "centro") {
    largura = Math.min(w, Math.round(h * 3 / 2))
    esquerda = x + Math.round((w - largura) / 2)
  } else {
    var fatia = FATIAS[nome]
    if (!fatia) return null
    var coluna = (w - (fatia[2] - 1) * opcoes.entre) / fatia[2]
    esquerda = x + Math.round(fatia[0] * (coluna + opcoes.entre))
    largura = Math.round(fatia[1] * coluna + (fatia[1] - 1) * opcoes.entre)
  }

  return {
    x: esquerda + opcoes.borda,
    y: y + opcoes.borda + opcoes.barra,
    w: largura - 2 * opcoes.borda,
    h: h - 2 * opcoes.borda - opcoes.barra
  }
}

// Parte livre de um monitor, na saída de `hyprctl monitors -j`.
function area(m) {
  var deitado = m.transform % 2 === 1
  var w = Math.round((deitado ? m.height : m.width) / m.scale)
  var h = Math.round((deitado ? m.width : m.height) / m.scale)
  var r = m.reserved // esquerda, topo, direita, base
  return { x: m.x + r[0], y: m.y + r[1], w: w - r[0] - r[2], h: h - r[1] - r[3] }
}

// O endereço entra num texto Lua: só passa o formato do `hyprctl`.
function alvo(address) {
  return /^0x[0-9a-f]+$/.test(address) ? 'window = "address:' + address + '"' : null
}

function comandos(address, c) {
  var a = alvo(address)
  if (!a || !c) return []
  return [
    "hl.dsp.window.fullscreen_state({ internal = 0, client = 0, " + a + " })",
    'hl.dsp.window.float({ action = "on", ' + a + " })",
    "hl.dsp.window.resize({ x = " + c.w + ", y = " + c.h + ", " + a + " })",
    "hl.dsp.window.move({ x = " + c.x + ", y = " + c.y + ", " + a + " })"
  ]
}

function mosaico(address) {
  var a = alvo(address)
  return a ? ['hl.dsp.window.float({ action = "off", ' + a + " })"] : []
}
