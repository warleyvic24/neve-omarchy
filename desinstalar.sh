#!/bin/bash
# Desfaz o instalar.sh: devolve os arquivos antigos e apaga só os que o Neve criou.
# Uso: ./desinstalar.sh [--sim]
set -uo pipefail
shopt -s nullglob

base=$HOME/.local/state/neve-instalacao
copias=("$base"/*/)   # em ordem de data: a primeira é o estado original
(( EUID != 0 )) || { echo "ERRO: rode como seu usuário, sem sudo." >&2; exit 1; }
(( ${#copias[@]} )) || { echo "Não há instalação registrada em $base"; exit 1; }

if [[ ${1:-} != --sim ]]; then
  read -rp "Remover o Neve e voltar ao que era antes? [s/N] " r
  [[ $r == [sS]* ]] || exit 0
fi

systemctl --user disable --now neve-horario.timer 2>/dev/null
[[ -x $HOME/.local/bin/neve-botoes ]] && "$HOME/.local/bin/neve-botoes" desligar >/dev/null 2>&1

declare -A feito
falhas=0
for copia in "${copias[@]}"; do
  [[ -f $copia/arquivos.txt ]] || continue
  while IFS= read -r rel; do
    # só caminhos relativos e sem ".." (nunca sai do $HOME)
    [[ -n $rel && $rel != /* && $rel != *..* ]] || continue
    [[ -z ${feito[$rel]:-} ]] || continue
    feito[$rel]=1
    antes=${copia}antes/$rel
    if [[ -e $antes || -L $antes ]]; then
      cp -a --remove-destination "$antes" "$HOME/$rel" || { echo "AVISO: não restaurei $rel"; falhas=$((falhas + 1)); }
    else
      rm -f -- "$HOME/$rel"
    fi
  done <"$copia/arquivos.txt"
done

# Linhas que o instalador acrescentou (o resto desses arquivos fica como está).
for f in "$HOME/.config/hypr/hyprland.lua" "$HOME/.config/hypr/autostart.lua"; do
  [[ -f $f ]] && sed -i --follow-symlinks '/-- neve-instalacao$/d' "$f"
done

# Spotlight: só se foi o instalador que baixou.
for copia in "${copias[@]}"; do
  [[ -f ${copia}spotlight-baixado ]] && rm -rf -- "$HOME/.config/omarchy/plugins/io.github.maajix.spotlight"
done

# Plugin compilado e pastas que ficaram vazias.
rm -f -- "$HOME/.local/share/nevebotoes/nevebotoes.so" "$HOME/.local/share/nevebotoes/compilacao.log" "$HOME/.local/share/nevebotoes/compilado-para"
for d in "$HOME"/.config/omarchy/plugins/neve.* "$HOME"/.config/omarchy/themes/neve "$HOME"/.config/omarchy/themes/neve-noite "$HOME/.local/share/nevebotoes"; do
  [[ -d $d ]] && find "$d" -depth -type d -empty -delete
done

tema=$(cat "${copias[0]}tema-anterior" 2>/dev/null)
omarchy theme set "${tema:-tokyo-night}" || echo "AVISO: escolha um tema com: omarchy theme set <nome>"
systemctl --user daemon-reload 2>/dev/null
gsettings reset org.gnome.desktop.interface cursor-theme 2>/dev/null
gsettings reset org.gnome.desktop.interface font-name 2>/dev/null
fc-cache -f >/dev/null 2>&1
hyprctl reload >/dev/null 2>&1
omarchy restart shell

if (( falhas )); then
  echo "Terminou com $falhas falha(s). As cópias continuam em $base"
  exit 1
fi
mv "$base" "$base.removida-$(date +%Y%m%d-%H%M%S)"
echo "Neve removido. Os pacotes instalados ficaram. Saia da sessão e entre de novo."
