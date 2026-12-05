#!/bin/sh
# Um retrato do Hyprland em JSON, para o plugin.
numero() { hyprctl -j getoption "$1" 2>/dev/null | jq -r "$2" 2>/dev/null || echo 0; }
primeiro='(.css // .custom // (.int|tostring)) | tostring | split(" ")[0]'
barra=0
[ "$(numero plugin:nevebotoes:enabled '.bool // (.int == 1)')" = true ] &&
  barra=$(numero plugin:nevebotoes:height '.int // 0')

jq -n \
  --argjson janelas "$(hyprctl -j clients)" \
  --argjson ativa "$(hyprctl -j activewindow)" \
  --argjson monitores "$(hyprctl -j monitors)" \
  --argjson fora "$(numero general:gaps_out "$primeiro")" \
  --argjson dentro "$(numero general:gaps_in "$primeiro")" \
  --argjson borda "$(numero general:border_size '.int')" \
  --argjson barra "${barra:-0}" \
  '{janelas: $janelas, ativa: ($ativa.address // ""), monitores: $monitores,
    opcoes: {fora: $fora, entre: (2 * $dentro), borda: $borda, barra: $barra}}'
