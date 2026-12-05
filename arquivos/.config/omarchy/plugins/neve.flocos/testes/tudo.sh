#!/bin/bash
# Todos os testes do plugin. Abre Hyprlands isolados por alguns segundos; não apaga nada.
cd "$(dirname "$0")/.." || exit 1
falhas=0
passo() { echo "== $1"; shift; "$@" || falhas=$((falhas + 1)); }
passo "lógica" node --test testes/logica.test.js
passo "lista longa" testes/lista-longa.sh
passo "encaixe e forçar encerrar" testes/ponta-a-ponta.sh
passo "Alt+Tab" testes/alt-tab.sh
echo "grupos com falha: $falhas"
exit $((falhas > 0))
