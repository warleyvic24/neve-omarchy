# Abre um Hyprland isolado para os testes (use com `source`).
# abrir_isolado <config.lua> <registro>: define I (instância) e W (socket Wayland),
# e fecha a instância quando o script sair, por qualquer motivo.
abrir_isolado() {
  CONFIG_ISOLADO=$1
  trap fechar_isolado EXIT
  setsid -f Hyprland -c "$1" >"$2" 2>&1
  I="" W=""
  local pid n
  for n in {1..40}; do
    sleep 0.25
    pid=$(pgrep -f "^Hyprland -c $1\$" | head -1)
    [[ -n $pid ]] || continue
    read -r I W < <(hyprctl instances -j | jq -r ".[]|select(.pid==$pid)|\"\(.instance) \(.wl_socket)\"")
    [[ -n $I && -n $W ]] && hyprctl -i "$I" -j monitors >/dev/null 2>&1 && break
  done
  [[ -n $I && -n $W ]] || { echo "O Hyprland isolado não abriu: $2"; exit 1; }
  sleep 1
}
fechar_isolado() {
  [[ -n ${I:-} ]] && hyprctl -i "$I" dispatch 'hl.dsp.exit()' >/dev/null 2>&1
  local n
  for n in {1..40}; do
    pgrep -f "^Hyprland -c $CONFIG_ISOLADO\$" >/dev/null || return 0
    sleep 0.25
  done
  pkill -f "^Hyprland -c $CONFIG_ISOLADO\$"
}
