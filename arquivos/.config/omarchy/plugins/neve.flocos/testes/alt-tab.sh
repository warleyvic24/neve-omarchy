#!/bin/bash
# Alt+Tab de ponta a ponta num Hyprland isolado: o neve-flocos.lua e o plugin de
# verdade, teclas digitadas. Uso: testes/alt-tab.sh [neve-flocos.lua]
# Só mexe em janelas abertas dentro dele. Não apaga nada.
set -u
plugin=$(dirname "$(dirname "$(realpath "$0")")")
lua=$(realpath "${1:-$HOME/.config/hypr/neve-flocos.lua}")
omarchy=${OMARCHY_PATH:-/usr/share/omarchy}
pasta=$(mktemp -d)
mkdir -p "$pasta/config"
# cópia do plugin com um interruptor para fazer a consulta falhar
cp -r "$plugin" "$pasta/plugin"
sed -i "1a [ -e '$pasta/quebrar' ] \\&\\& exit 1" "$pasta/plugin/consulta.sh"
for item in "$omarchy"/shell/*; do
  [[ $(basename "$item") == shell.qml ]] || ln -s "$item" "$pasta/config/$(basename "$item")"
done
cat >"$pasta/config/shell.qml" <<QML
import QtQuick
import Quickshell
import Quickshell.Io
import "file://$pasta/plugin"

ShellRoot {
  Flocos { id: flocos; shell: QtObject { function hide(id) { flocos.close() } } }
  IpcHandler {
    target: "teste"
    function abrir(json: string): void { flocos.open(json) }
  }
}
QML
cat >"$pasta/t.lua" <<LUA
hl.config({ misc = { disable_hyprland_logo = true }, input = { resolve_binds_by_sym = true } })
o = { bind = function(teclas, _, acao) if type(acao) == "string" then acao = hl.dsp.exec_cmd(acao) end hl.bind(teclas, acao) end }
dofile("$lua")
LUA

source "$plugin/testes/isolado.sh"
NEVE_FLOCOS_CHAMA="quickshell ipc -p $pasta/config call teste abrir" \
  abrir_isolado "$pasta/t.lua" "$pasta/h.log"
export HYPRLAND_INSTANCE_SIGNATURE=$I WAYLAND_DISPLAY=$W
quickshell -p "$pasta/config" >"$pasta/qs.log" 2>&1 &
qs=$!
trap 'kill $qs 2>/dev/null; fechar_isolado' EXIT
sleep 2

for nome in A B C; do
  hyprctl dispatch "hl.dsp.exec_cmd(\"foot -T $nome -o locked-title=yes sh -c 'sleep 600'\")" >/dev/null
  sleep 1.2
done

ativa() { hyprctl -j activewindow | jq -r .title; }
submapa() { hyprctl submap; }
falhas=0
confere() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "FALHA $1: esperava $3, veio $2"; falhas=$((falhas + 1)); fi; }
tecla() { wtype "$@"; sleep 1; }
alt=(-P Alt_L -M alt); solta=(-p Alt_L -m alt)

confere "começa na última aberta" "$(ativa)" C
confere "configuração sem erros" "$(hyprctl configerrors | tr -d '[:space:]')" ""
tecla "${alt[@]}" -k Tab "${solta[@]}"
confere "toque rápido vai para a anterior" "$(ativa)" B
confere "teclado volta ao normal" "$(submapa)" default
tecla "${alt[@]}" -k Tab "${solta[@]}"
confere "outro toque volta" "$(ativa)" C
tecla "${alt[@]}" -k Tab -s 400 -k Tab -s 400 "${solta[@]}"
confere "dois Tab segurando vão para a terceira" "$(ativa)" A
# agora a ordem é A, C, B
tecla "${alt[@]}" -M shift -k Tab -s 400 -m shift "${solta[@]}"
confere "Shift volta pela outra ponta" "$(ativa)" B
tecla "${alt[@]}" -k Tab -s 400 -k Escape -s 300 "${solta[@]}"
confere "Esc cancela" "$(ativa)" B
confere "e solta o teclado" "$(submapa)" default

# guarda A como o botão de minimizar faz e escolhe-a pelo Alt+Tab (ordem B, A, C)
A=$(hyprctl -j clients | jq -r '.[]|select(.title=="A")|.address')
hyprctl dispatch "hl.dsp.window.move({ workspace = \"special:minimizadas\", follow = false, window = \"address:$A\" })" >/dev/null
sleep 1
wtype "${alt[@]}" -k Tab -s 1500 "${solta[@]}" &
sleep 0.9; grim "$pasta/alternar.png"; wait $!; sleep 1
confere "escolher a minimizada a foca" "$(ativa)" A
confere "e a devolve à área de trabalho" "$(hyprctl -j clients | jq -r '.[]|select(.title=="A")|.workspace.name')" 1

# uma consulta que falha não pode deixar o Alt+Tab mudo
antes=$(ativa)
touch "$pasta/quebrar"; tecla "${alt[@]}" -k Tab "${solta[@]}"; rm "$pasta/quebrar"
confere "consulta falhando não troca de janela" "$(ativa)" "$antes"
sleep 1
tecla "${alt[@]}" -k Tab "${solta[@]}"
confere "e o toque seguinte volta a funcionar" "$([[ $(ativa) != "$antes" ]] && echo sim || echo não)" sim

grep -E "ERROR|TypeError|ReferenceError" "$pasta/qs.log" | head -5
echo "falhas: $falhas  (captura e registros em $pasta)"
exit $((falhas > 0))
