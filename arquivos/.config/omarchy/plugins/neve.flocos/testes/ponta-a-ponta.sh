#!/bin/bash
# Roda o plugin num Hyprland isolado, digita as teclas e confere o efeito nas janelas.
# Só mexe em janelas abertas dentro dele. Não apaga nada.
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
  id: raiz
  Flocos { id: flocos; shell: QtObject { function hide(id) { console.log("fechou") } } }
  Timer { interval: 600; running: true; onTriggered: flocos.open(Quickshell.env("PEDIDO")) }
}
QML
printf 'hl.config({ misc = { disable_hyprland_logo = true } })\n' >"$pasta/t.lua"

source "$plugin/testes/isolado.sh"
abrir_isolado "$pasta/t.lua" "$pasta/h.log"
export HYPRLAND_INSTANCE_SIGNATURE=$I WAYLAND_DISPLAY=$W

hyprctl dispatch 'hl.dsp.exec_cmd("foot")' >/dev/null; sleep 2
A=$(hyprctl -j clients | jq -r '.[0].address')
[[ $(hyprctl -j clients | jq length) == 1 ]] || { echo "esperava só uma janela"; exit 1; }
janela() { hyprctl -j clients | jq -c '[.[]|{at,size,floating}]'; }

falhas=0
confere() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "FALHA $1: esperava $3, veio $2"; falhas=$((falhas + 1)); fi; }

abrir() { # abrir <json> <teclas do wtype...>
  local pedido=$1; shift
  PEDIDO=$pedido timeout 8 quickshell -p "$pasta/config" >>"$pasta/qs.log" 2>&1 &
  sleep 3
  grim "$pasta/tela-$((++n)).png" 2>/dev/null
  wtype "$@"; sleep 2
  kill $! 2>/dev/null; wait $! 2>/dev/null
}
n=0

inicial=$(janela)
abrir "{\"tela\":\"encaixe\",\"janela\":\"$A\"}" -k Escape
confere "Esc não mexe na janela" "$(janela)" "$inicial"

abrir '{"tela":"encaixe"}' -k Right -s 200 -k Return
opcoes=$("$plugin/consulta.sh")
esperado=$(node -e '
  const vm=require("vm"),fs=require("fs"),c={}
  vm.runInNewContext(fs.readFileSync(process.argv[1],"utf8").replace(/^\.pragma.*$/m,""),c)
  const r=JSON.parse(process.argv[2]), q=c.encaixe(c.area(r.monitores[0]),"metade-dir",r.opcoes)
  console.log(JSON.stringify([{at:[q.x,q.y],size:[q.w,q.h],floating:true}]))' "$plugin/Geometria.js" "$opcoes")
confere "seta e Enter encaixam na metade direita" "$(janela)" "$esperado"

abrir '{"tela":"encaixe"}' -k Right -s 200 -k Right -s 200 -k Right -s 200 -k Right -s 200 -k Return
confere "mosaico devolve a janela" "$(janela | jq '.[0].floating')" false

abrir '{"tela":"encerrar"}' -k Return
confere "um Enter não encerra" "$(hyprctl -j clients | jq length)" 1
abrir '{"tela":"encerrar"}' -k Return -s 300 -k Return
confere "dois Enter encerram" "$(hyprctl -j clients | jq length)" 0

grep -E "ERROR|TypeError|ReferenceError" "$pasta/qs.log" | head -5
echo "falhas: $falhas  (capturas e registros em $pasta)"
exit $((falhas > 0))
