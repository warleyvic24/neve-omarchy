#!/bin/bash
# Desenha as telas fora da tela, com as cores de um tema, e salva um PNG.
# Uso: testes/vistas.sh neve|neve-noite saida.png
# Não usa o shell em execução nem muda o tema atual.
set -u
tema=${1:?tema}
saida=$(realpath -m "${2:?arquivo de saída}")
plugin=$(dirname "$(dirname "$(realpath "$0")")")
omarchy=${OMARCHY_PATH:-/usr/share/omarchy}

pasta=$(mktemp -d)
mkdir -p "$pasta/config" "$pasta/casa/.local/state/omarchy/current"
ln -s "$HOME/.config/omarchy/themes/$tema" "$pasta/casa/.local/state/omarchy/current/theme"
for item in "$omarchy"/shell/*; do
  [[ $(basename "$item") == shell.qml ]] || ln -s "$item" "$pasta/config/$(basename "$item")"
done

cat >"$pasta/config/shell.qml" <<EOF
import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "file://$plugin"

ShellRoot {
  FloatingWindow {
    implicitWidth: 1180
    implicitHeight: 600
    color: Commons.Color.background

    Rectangle {
      id: palco
      width: 1180
      height: 600
      color: Commons.Color.background

      TelaEncaixe { id: encaixe; x: 24; y: 24; Component.onCompleted: ir(1) }
      TelaEncerrar {
        id: encerrar
        x: 640; y: 24
        apps: [
          { pid: 11, classe: "foot", titulo: "Terminal", janelas: 1 },
          { pid: 12, classe: "google-chrome", titulo: "Navegador", janelas: 3 },
          { pid: 13, classe: "mpv", titulo: "Vídeo de exemplo", janelas: 1 }
        ]
        Component.onCompleted: { ir(1); enter() }
      }
      Rectangle {
        x: 24; y: 340; width: 564; height: 220; radius: 12
        color: "transparent"
        border.width: 1
        border.color: Util.alpha(Commons.Color.foreground, 0.2)
        QuedaFlocos { anchors.fill: parent }
      }
      Row {
        x: 660; y: 440; spacing: 28
        Cores { id: cores }
        Repeater {
          model: [14, 28, 64]
          Floco { required property int modelData; tamanho: modelData; cor: cores.floco }
        }
      }
    }
  }

  Timer {
    interval: 400
    running: true
    onTriggered: palco.grabToImage(function(foto) { foto.saveToFile("$saida"); Qt.quit() })
  }
}
EOF

HOME="$pasta/casa" XDG_CONFIG_HOME="$HOME/.config" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
  OMARCHY_PATH="$omarchy" timeout 25 quickshell -p "$pasta/config" >"$pasta/saida.log" 2>&1
grep -E "WARN|ERROR" "$pasta/saida.log" | grep -vE "qmlscanner|Could not register|DBus|portal" | head -15
[[ -s $saida ]] && echo "salvo: $saida" || { echo "sem imagem; veja $pasta/saida.log"; exit 1; }
