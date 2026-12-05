.pragma library

// Recebe a saída de `hyprctl clients -j`.
function visiveis(janelas) {
  return janelas.filter(function(j) { return j.mapped })
    .sort(function(a, b) { return a.focusHistoryID - b.focusHistoryID })
}

function paraTrocar(janelas) {
  return visiveis(janelas).map(function(j) {
    var area = j.workspace.name
    return {
      address: j.address, titulo: j.title, classe: j.class,
      minimizada: area === "special:minimizadas" || area === "special:minimized"
    }
  })
}

function andar(indice, passo, total) {
  return total > 0 ? ((indice + passo) % total + total) % total : 0
}

// Um item por processo: encerrar um processo fecha todas as janelas dele.
function paraEncerrar(janelas) {
  var porPid = {}, ordem = []
  visiveis(janelas).forEach(function(j) {
    if (!(j.pid > 1)) return
    if (!porPid[j.pid]) {
      porPid[j.pid] = { pid: j.pid, classe: j.class, titulo: j.title, janelas: 0 }
      ordem.push(porPid[j.pid])
    }
    porPid[j.pid].janelas += 1
  })
  return ordem
}

// Forçar encerrar: o primeiro Enter arma o item, o segundo no mesmo item encerra.
function confirmar(armado, indice) {
  return armado === indice ? { armado: -1, encerrar: true } : { armado: indice, encerrar: false }
}

// Comandos do Hyprland para a janela escolhida no Alt+Tab.
function escolher(item, area) {
  if (!item || !/^0x[0-9a-f]+$/.test(item.address)) return []
  var alvo = 'window = "address:' + item.address + '"'
  var comandos = [
    "hl.dsp.focus({ " + alvo + " })",
    'hl.dsp.window.alter_zorder({ mode = "top", ' + alvo + " })"
  ]
  if (item.minimizada)
    comandos.unshift('hl.dsp.window.move({ workspace = "' + (area | 0) + '", follow = false, ' + alvo + " })")
  return comandos
}
