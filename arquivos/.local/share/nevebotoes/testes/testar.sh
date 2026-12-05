#!/bin/bash
# Testa o nevebotoes num Hyprland dentro de uma janela; o desktop não é tocado.
# Uso: testes/testar.sh [pasta-das-capturas]
aqui=$(cd "$(dirname "$0")" && pwd)
so=$aqui/../nevebotoes.so
out=${1:-$(mktemp -d)}; mkdir -p "$out"
falhas=0
cat >"$out/teste.lua" <<'LUA'
hl.monitor({ output = "", mode = "1600x900", position = "auto", scale = 1 })
-- o teclado simulado usa códigos próprios: os atalhos precisam casar pelo símbolo
hl.config({ input = { resolve_binds_by_sym = true } })
hl.config({ misc = { disable_hyprland_logo = true }, animations = { enabled = false }, general = { gaps_out = 20 }, decoration = { rounding = 20 } })
dofile(os.getenv("HOME") .. "/.config/hypr/neve-botoes.lua")
LUA
# o menu do verde vira uma linha num arquivo, para conferir quem pediu
cat >>"$out/teste.lua" <<LUA
if hl.plugin and hl.plugin.nevebotoes then
  hl.config({ plugin = { nevebotoes = { menu_command = [==[echo "\$1" >> $out/menu]==] } } })
end
LUA
: >"$out/menu"
# identifica a instância pelo arquivo de configuração e a fecha em qualquer saída
fechar() { pkill -f "^Hyprland -c $out/teste.lua\$"; }
trap fechar EXIT
setsid -f Hyprland -c "$out/teste.lua" >"$out/hyprland.log" 2>&1
I="" W=""
for _ in {1..40}; do
  sleep 0.25
  pid=$(pgrep -f "^Hyprland -c $out/teste.lua\$" | head -1)
  [[ -n $pid ]] || continue
  read -r I W < <(hyprctl instances -j | jq -r ".[]|select(.pid==$pid)|\"\(.instance) \(.wl_socket)\"")
  [[ -n $I && -n $W ]] && hyprctl -i "$I" -j monitors >/dev/null 2>&1 && break
done
[[ -n $I && -n $W ]] || { echo "não consegui abrir a sessão de teste"; exit 1; }
sleep 1

h() { hyprctl -i "$I" "$@"; }
d() { h dispatch "$1" >/dev/null; sleep 0.8; }
clientes() { h clients -j; }
n() { clientes | jq length; }
# campo da janela com o título dado: j TITULO FILTRO
j() { clientes | jq -r --arg t "$1" ".[]|select(.initialTitle==\$t)|$2"; }
# o tamanho da sessão acompanha a janela onde ela abre: ler a cada clique
clique() { python3 -I "$aqui/vclick.py" "$W" "$1" "$2" $(h monitors -j | jq -r '.[0]|"\(.width) \(.height)"') "${@:3}"; sleep 0.6; }
# ponto de um botão (0 fechar, 1 minimizar, 2 maximizar) da janela
botao() { echo "$(( $(j "$1" '.at[0]') + 22 + $2 * 24 )) $(( $(j "$1" '.at[1]') - 17 ))"; }
meio() { echo "$(( $(j "$1" '.at[0]') + 220 )) $(( $(j "$1" '.at[1]') - 17 ))"; }
checa() { if [[ $2 == "$3" ]]; then echo "ok      $1"; else echo "FALHOU  $1 (esperado $3, veio $2)"; falhas=$((falhas + 1)); fi; }
abre() { d "hl.dsp.exec_cmd(\"foot -T $1 -o locked-title=yes sh -c 'sleep 600'\")"; sleep 1.2; }

checa "plugin carrega" "$(h plugin load "$so")" ok
sleep 1
checa "configuração sem erros" "$(h configerrors | tr -d '[:space:]')" ""
abre A
checa "barra reserva 34 px" "$(j A '.at[1]')" 55
clique $(botao A 1) hover; WAYLAND_DISPLAY=$W grim -g "0,0 800x120" "$out/botoes.png"
clique $(botao A 2) 1; checa "verde maximiza" "$(j A .fullscreen)" 1
clique $(botao A 2) 1; checa "verde volta" "$(j A .fullscreen)" 0
pedidos() { wc -l <"$out/menu"; }
clique $(botao A 2) right; checa "direito no verde pede o menu" "$(pedidos)" 1
checa "o menu recebe o endereço da janela" "$(tail -1 "$out/menu")" "$(j A .address)"
checa "direito no verde não maximiza" "$(j A .fullscreen)" 0
clique $(botao A 2) hold 700; checa "segurar o verde pede o menu" "$(pedidos)" 2
checa "segurar o verde não maximiza" "$(j A .fullscreen)" 0
clique $(botao A 2) holdoff 600 300; checa "sair do verde antes do tempo cancela" "$(pedidos)" 2
clique $(botao A 2) hold 120; checa "clique curto ainda maximiza" "$(j A .fullscreen)" 1
clique $(botao A 2) 1; checa "e volta" "$(j A .fullscreen)" 0
clique $(botao A 0) right; checa "direito no vermelho não faz nada" "$(n) $(pedidos)" "1 2"
clique $(meio A) right; checa "direito no título não pede menu" "$(pedidos)" 2
clique $(botao A 1) 1; checa "amarelo minimiza" "$(j A .workspace.name)" special:minimizadas
WAYLAND_DISPLAY=$W wtype -M logo -M alt -k m -m alt -m logo; sleep 1
checa "Super+Alt+M mostra as minimizadas" "$(h monitors -j | jq -r '.[0].specialWorkspace.name')" special:minimizadas
clique $(botao A 1) 1; checa "amarelo restaura" "$(j A .workspace.name)" 1
abre B
checa "duas janelas dividem a tela" "$(n)" 2
clique $(meio A) 2; checa "duplo clique maximiza" "$(j A .fullscreen)" 1
clique $(meio A) 2; checa "duplo clique volta" "$(j A .fullscreen)" 0
d 'hl.dsp.focus({ window = "title:B" })'
d 'hl.dsp.window.float({ action = "enable" })'; d 'hl.dsp.window.resize({ x = 600, y = 400 })'; d 'hl.dsp.window.move({ x = 300, y = 300 })'
x=$(j B '.at[0]')
clique $(meio B) drag $((x + 420)) 360; checa "arrastar move a janela" "$([[ $(j B '.at[0]') -gt $x ]] && echo sim || echo não)" sim
clique $(botao B 0) drag 900 500; checa "soltar fora do vermelho não fecha" "$(n)" 2
clique $(botao B 0) 1; checa "vermelho fecha" "$(n)" 1
for i in 1 2 3 4 5 6; do abre "C$i"; done
for i in 1 2 3 4 5 6; do d "hl.dsp.window.close({ window = \"title:C$i\" })"; done
checa "abrir e fechar 6 janelas" "$(n)" 1
for i in 1 2 3 4 5 6 7 8; do h reload >/dev/null; sleep 0.2; done
checa "8 recargas de configuração" "$(h configerrors | tr -d '[:space:]')" ""
for i in 1 2 3 4 5; do h plugin unload "$so" >/dev/null; sleep 0.4; h plugin load "$so" >/dev/null; sleep 0.4; done
checa "5 ciclos de descarregar e carregar" "$(h plugin list | grep -c nevebotoes)" 1
sleep 1; checa "janela segue viva com a barra" "$(j A '.at[1]')" 55
h plugin unload "$so" >/dev/null; h reload >/dev/null; sleep 1
checa "sem plugin a barra some" "$(j A '.at[1]')" 21

# Chrome com perfil vazio, para ver se aparecem botões em dobro (conferir a captura).
h plugin load "$so" >/dev/null; sleep 1
d "hl.dsp.exec_cmd(\"google-chrome-stable --user-data-dir=$out/chrome --no-first-run --no-default-browser-check --ozone-platform=wayland about:blank\")"
sleep 5; WAYLAND_DISPLAY=$W grim "$out/chrome.png"
checa "sessão de teste continua de pé" "$(h plugin list | grep -c nevebotoes)" 1
echo "falhas: $falhas   capturas: $out"
exit $((falhas > 0))
