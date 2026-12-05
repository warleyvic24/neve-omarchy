#!/bin/bash
# Testa o neve-botoes numa pasta pessoal falsa, com hyprctl e make simulados.
# Uso: testes/testar-carregador.sh [caminho-do-neve-botoes]
alvo=$(realpath "${1:-$(dirname "$0")/../../../bin/neve-botoes}")
raiz=$(mktemp -d); trap 'rm -rf "$raiz"' EXIT
falhas=0
export HOME=$raiz/casa NEVE_HYPR_HEADER=$raiz/version.h CHAMADAS=$raiz/chamadas
dir=$HOME/.local/share/nevebotoes
mkdir -p "$dir" "$HOME/.local/state" "$raiz/bin"
cat >"$raiz/bin/make" <<'S'
#!/bin/bash
echo make >>"$CHAMADAS"
[[ -z $FALHAR_MAKE ]] || exit 1
touch "$HOME/.local/share/nevebotoes/nevebotoes.so"
S
cat >"$raiz/bin/hyprctl" <<'S'
#!/bin/bash
[[ "$1 $2" == "plugin load" ]] && echo ok
exit 0
S
for c in omarchy-notification-send sleep; do printf '#!/bin/bash\n' >"$raiz/bin/$c"; done
chmod +x "$raiz"/bin/*; export PATH=$raiz/bin:$PATH

compilou() { : >"$CHAMADAS"; "$alvo" "$@" >/dev/null 2>&1; grep -c make "$CHAMADAS"; }
checa() { if [[ $2 == "$3" ]]; then echo "ok      $1"; else echo "FALHOU  $1 (esperado $3, veio $2)"; falhas=$((falhas + 1)); fi; }

echo 'hyprland A' >"$NEVE_HYPR_HEADER"; touch -d 2020-01-01 "$NEVE_HYPR_HEADER"
echo fonte >"$dir/main.cpp"; touch -d 2020-01-01 "$dir/main.cpp"
checa "primeira vez compila" "$(compilou)" 1
checa "sem mudança não recompila" "$(compilou)" 0
# O pacote atualizado traz a data de montagem, que pode ser anterior à compilação.
echo 'hyprland B' >"$NEVE_HYPR_HEADER"; touch -d 2020-01-02 "$NEVE_HYPR_HEADER"
checa "Hyprland atualizado com data antiga recompila" "$(compilou)" 1
checa "depois disso não recompila de novo" "$(compilou)" 0
checa "'carregar' sempre recompila" "$(compilou carregar)" 1
echo 'hyprland C' >"$NEVE_HYPR_HEADER"
FALHAR_MAKE=1 "$alvo" >/dev/null 2>&1; checa "falha de compilação sai com erro" "$?" 1
checa "após falha tenta compilar de novo" "$(compilou)" 1
touch "$dir/main.cpp"; touch -d 2020-01-01 "$dir/nevebotoes.so"
checa "fonte alterada recompila" "$(compilou)" 1
echo "falhas: $falhas"; exit $((falhas > 0))
