#!/bin/bash
# Com mais apps do que cabem, a linha escolhida em "Forçar encerrar" precisa ficar à vista.
# Roda fora da tela; não toca no shell em uso. Não apaga nada.
set -u
plugin=$(dirname "$(dirname "$(realpath "$0")")")
omarchy=${OMARCHY_PATH:-/usr/share/omarchy}
pasta=$(mktemp -d)
mkdir -p "$pasta/config"
for item in "$omarchy"/shell/*; do
  [[ $(basename "$item") == shell.qml ]] || ln -s "$item" "$pasta/config/$(basename "$item")"
done
cat >"$pasta/config/shell.qml" <<QML
import QtQuick
import Quickshell
import "file://$plugin"

ShellRoot {
  FloatingWindow {
    implicitWidth: 520
    implicitHeight: 600
    TelaEncerrar { id: tela }
  }
  function lista() {
    for (var i = 0; i < tela.children.length; i++)
      if (tela.children[i].positionViewAtIndex) return tela.children[i]
  }
  function confere(rotulo) {
    var l = lista(), topo = tela.atual * tela.linha - (l.contentY - l.originY)
    var visivel = topo >= -1 && topo + tela.linha <= l.height + 1
    console.log((visivel ? "ok    " : "FALHA ") + rotulo + " (linha em " + Math.round(topo) + " de " + l.height + ")")
  }
  Timer {
    interval: 300; running: true
    onTriggered: {
      var apps = []
      for (var i = 0; i < 14; i++) apps.push({ pid: 100 + i, classe: "app" + i, titulo: "App " + i, janelas: 1 })
      tela.apps = apps
      passos.start()
    }
  }
  Timer {
    id: passos; interval: 200; repeat: true
    property int n: 0
    onTriggered: {
      n += 1
      if (n === 1) tela.ir(12)
      else if (n === 2) { confere("descer até a 13ª linha"); tela.ir(0) }
      else if (n === 3) { confere("voltar à 1ª linha"); tela.ir(13) }
      else { confere("dar a volta até a última"); Qt.quit() }
    }
  }
}
QML
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 20 quickshell -p "$pasta/config" >"$pasta/saida.log" 2>&1
grep -oE "(ok   |FALHA) .*" "$pasta/saida.log"
[[ $(grep -c "ok    " "$pasta/saida.log") == 3 ]]
