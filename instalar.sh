#!/bin/bash
# Instala o Neve para Omarchy no usuário atual. Tudo que for substituído é copiado antes.
# Uso: ./instalar.sh [--sim] [--sem-terminal] [--com-spotlight]
set -euo pipefail
shopt -s nullglob

aqui=$(cd "$(dirname "$0")" && pwd)
origem=$aqui/arquivos
estado=$HOME/.local/state/neve-instalacao/$(date +%Y%m%d-%H%M%S)

diz() { printf '\n==> %s\n' "$*"; }
aviso() { printf 'AVISO: %s\n' "$*" >&2; avisos+=("$*"); }
falha() { printf 'ERRO: %s\n' "$*" >&2; exit 1; }
avisos=()
# Acrescenta uma linha marcada, sem juntar com a última linha do arquivo.
acrescenta() { [[ -z $(tail -c1 "$1") ]] || echo >>"$1"; echo "$2 -- neve-instalacao" >>"$1"; }

sim=0 terminal=1 spotlight=0
for a in "$@"; do
  case $a in
    --sim) sim=1 ;;
    --sem-terminal) terminal=0 ;;
    --com-spotlight) spotlight=1 ;;
    *) echo "Uso: ./instalar.sh [--sim] [--sem-terminal] [--com-spotlight]"; exit 2 ;;
  esac
done

(( EUID != 0 )) || falha "rode como seu usuário, sem sudo."
for c in omarchy hyprctl; do
  command -v "$c" >/dev/null || falha "'$c' não encontrado. O Neve só funciona no Omarchy."
done
hyprctl monitors >/dev/null 2>&1 || falha "abra um terminal dentro da sessão do Hyprland e rode de novo."
principal=$HOME/.config/hypr/hyprland.lua
[[ -f $principal ]] || falha "não achei $principal. Nada foi alterado."

if (( ! sim )); then
  echo "O Neve vai trocar temas, barra, atalhos e fonte do seu usuário."
  echo "Os arquivos substituídos ficam em $estado"
  read -rp "Continuar? [s/N] " r
  [[ $r == [sS]* ]] || exit 0
fi

diz "Pacotes (pode pedir sua senha)"
command -v jq >/dev/null || omarchy pkg add jq || falha "não consegui instalar o jq."
if ! command -v make >/dev/null || ! command -v g++ >/dev/null || ! command -v pkg-config >/dev/null; then
  omarchy pkg add base-devel || aviso "sem compilador: os botões de janela não vão carregar."
fi
fc-list | grep -qi 'JetBrainsMono Nerd Font' || omarchy pkg add ttf-jetbrains-mono-nerd || aviso "fonte JetBrains Mono não instalada."
[[ -d /usr/share/icons/WhiteSur-dark ]] || omarchy pkg aur add whitesur-icon-theme || aviso "ícones WhiteSur não instalados."
[[ -d /usr/share/icons/macOS ]] || omarchy pkg aur add apple_cursor || aviso "cursor estilo macOS não instalado."

# Busca opcional: plugin de terceiro, numa versão fixa. Quem já instalou com ele continua com ele.
[[ -f $HOME/.config/hypr/neve-spotlight.lua ]] && spotlight=1
plugin=$HOME/.config/omarchy/plugins/io.github.maajix.spotlight
versao=953e8b4c15493e1a8d952980c58446dec2d290ad
clonado=0
if (( spotlight )) && [[ ! -e $plugin ]]; then
  diz "Baixando o Spotlight"
  command -v git >/dev/null || omarchy pkg add git || true
  temp=$(mktemp -d)
  if git clone --quiet https://github.com/maajix/omarchy-spotlight.git "$temp/p" &&
    git -C "$temp/p" checkout --quiet "$versao"; then
    mkdir -p "$(dirname "$plugin")" && mv "$temp/p" "$plugin" && clonado=1
  fi
  rm -rf "$temp"
  (( clonado )) || { aviso "não baixei o Spotlight; o resto será instalado sem ele."; spotlight=0; }
fi

# Lista do que será escrito (caminhos relativos ao $HOME).
mapfile -t lista < <(cd "$origem" && find . -type f | sed 's|^\./||' | sort)
instalar=()
for rel in "${lista[@]}"; do
  if (( ! terminal )) && [[ $rel == .config/foot/foot.ini || $rel == .config/starship.toml ]]; then continue; fi
  # O menu que você já personalizou continua seu.
  [[ $rel == .config/omarchy/extensions/omarchy-menu.jsonc && -e $HOME/$rel ]] && continue
  instalar+=("$rel")
done

opcionais=()
if (( spotlight )); then
  mapfile -t opcionais < <(cd "$aqui/opcionais/spotlight" && find . -type f | sed 's|^\./||' | sort)
  # Configuração de busca que você já tenha continua sua.
  [[ -e $HOME/.config/omarchy/spotlight.json ]] &&
    mapfile -t opcionais < <(printf '%s\n' "${opcionais[@]}" | grep -vx '.config/omarchy/spotlight.json')
fi

# Papéis de parede: os seus (pasta papeis/) ou um degradê simples.
fundos=()   # pares "origem|destino"
for par in "claro neve" "escuro neve-noite"; do
  read -r pasta tema <<<"$par"
  destino=.config/omarchy/themes/$tema/backgrounds
  seus=("$aqui/papeis/$pasta"/*.{jpg,jpeg,png,JPG,PNG})
  if (( ${#seus[@]} )); then
    for f in "${seus[@]}"; do [[ -e $f ]] && fundos+=("$f|$destino/$(basename "$f")"); done
  else
    existentes=("$HOME/$destino"/*)
    (( ${#existentes[@]} )) || fundos+=("degrade-$pasta|$destino/1-degrade.jpg")
  fi
done

diz "Cópia de segurança"
mkdir -p "$estado/antes"
cat "$HOME/.local/state/omarchy/current/theme.name" >"$estado/tema-anterior" 2>/dev/null || true
destinos=("${instalar[@]}" "${opcionais[@]}" .config/hypr/neve-tela.lua)
for par in "${fundos[@]}"; do destinos+=("${par#*|}"); done
printf '%s\n' "${destinos[@]}" >"$estado/arquivos.txt"
# Marca que o plugin foi baixado por nós: só nesse caso o desinstalar.sh o apaga.
if (( clonado )); then : >"$estado/spotlight-baixado"; fi
for rel in "${destinos[@]}" .config/hypr/hyprland.lua .config/hypr/autostart.lua; do
  [[ -e $HOME/$rel || -L $HOME/$rel ]] || continue
  mkdir -p "$estado/antes/$(dirname "$rel")"
  cp -a "$HOME/$rel" "$estado/antes/$rel" || falha "não consegui copiar $rel; nada foi substituído."
done

diz "Copiando os arquivos"
for rel in "${instalar[@]}"; do
  mkdir -p "$HOME/$(dirname "$rel")"
  # --remove-destination: se o destino for um atalho (dotfiles), o original não é alterado.
  cp --remove-destination --preserve=mode "$origem/$rel" "$HOME/$rel"
done

for par in "${fundos[@]}"; do
  de=${par%%|*} para=$HOME/${par#*|}
  mkdir -p "$(dirname "$para")"
  case $de in
    degrade-claro)  magick -size 3840x2160 gradient:'#bcd8f5-#f5f5f7' "$para" || aviso "não gerei o fundo claro." ;;
    degrade-escuro) magick -size 3840x2160 gradient:'#233252-#0b1020' "$para" || aviso "não gerei o fundo escuro." ;;
    *) cp --remove-destination "$de" "$para" ;;
  esac
done

for rel in "${opcionais[@]}"; do
  mkdir -p "$HOME/$(dirname "$rel")"
  cp --remove-destination --preserve=mode "$aqui/opcionais/spotlight/$rel" "$HOME/$rel"
done

diz "Ajustando à sua tela"
tela=$HOME/.config/hypr/neve-tela.lua
if [[ $(hyprctl monitors -j | jq -r '.[0] | .width / .height > 2') == true ]]; then
  printf '%s\n' '-- Tela larga: janela sozinha fica centralizada em 3:2.' \
    'hl.config({ layout = { single_window_aspect_ratio = { 3, 2 } } })' >"$tela"
else
  echo '-- Tela comum: nenhum ajuste.' >"$tela"
fi

# Liga o Neve na configuração do Hyprland. A marca no fim é o que o desinstalar.sh remove.
grep -qF 'require("hypr.neve")' "$principal" || acrescenta "$principal" 'require("hypr.neve")'
if (( spotlight )); then
  grep -qF 'require("hypr.neve-spotlight")' "$principal" || acrescenta "$principal" 'require("hypr.neve-spotlight")'
  barra=$HOME/.config/omarchy/shell.json
  if novo=$(jq '.bar.layout.right |= (map(.id) as $ids
        | if ($ids | index("neve.busca")) then . else
          ($ids | index("neve.control-center") // length) as $i | .[:$i] + [{id: "neve.busca"}] + .[$i:] end)
      | .plugins |= (if any(.[]?; .id == "io.github.maajix.spotlight") then . else . + [{id: "io.github.maajix.spotlight"}] end)' "$barra") && [[ -n $novo ]]; then
    printf '%s\n' "$novo" >"$barra"
  else
    aviso "não pus a busca na barra."
  fi
  if (( clonado )); then
    python3 "$HOME/.local/bin/neve-spotlight-pt" "$plugin" >/dev/null 2>&1 || aviso "parte do Spotlight ficou em inglês."
  fi
fi
inicio=$HOME/.config/hypr/autostart.lua
if [[ -f $inicio ]] && ! grep -v '^\s*--' "$inicio" | grep -q 'hyprsunset'; then
  acrescenta "$inicio" 'o.launch_on_start("hyprsunset")'
fi

diz "Ativando"
{ systemctl --user daemon-reload && systemctl --user enable --now neve-horario.timer; } || aviso "troca automática claro/escuro não ativada."
fc-cache -f >/dev/null 2>&1 || true
omarchy theme set neve-noite || aviso "não troquei o tema; rode: omarchy theme set neve-noite"
omarchy restart shell || aviso "não reiniciei a barra; rode: omarchy restart shell"
"$HOME/.local/bin/neve-botoes" carregar || aviso "botões de janela não carregaram. Veja ~/.local/share/nevebotoes/compilacao.log"
hyprctl reload >/dev/null || true
erros=$(hyprctl configerrors | tr -d '[:space:]')
[[ -z $erros || $erros == noerrors ]] || aviso "o Hyprland acusa erro de configuração: rode hyprctl configerrors"

diz "Pronto"
if (( ${#avisos[@]} )); then
  echo "Instalado com ${#avisos[@]} aviso(s):"
  printf ' - %s\n' "${avisos[@]}"
fi
echo "Saia da sessão e entre de novo para a fonte dos menus e o cursor valerem em tudo."
echo "Para desfazer: ./desinstalar.sh"
