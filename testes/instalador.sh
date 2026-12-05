#!/bin/bash
# instalar.sh e desinstalar.sh numa pasta pessoal falsa, com os comandos do sistema simulados.
repo=$(realpath "${1:-$(dirname "$0")/..}"); raiz=$(mktemp -d); trap 'rm -rf "$raiz"' EXIT; falhas=0
checa() { if [[ $2 == "$3" ]]; then echo "ok      $1"; else echo "FALHOU  $1 (esperado $3, veio $2)"; falhas=$((falhas+1)); fi; }
mkdir -p $raiz/bin
for c in omarchy omarchy-shell omarchy-notification-send systemctl fc-cache gsettings make g++ pkg-config; do printf '#!/bin/bash\nexit 0\n' >$raiz/bin/$c; done
cat >$raiz/bin/hyprctl <<'S'
#!/bin/bash
case "$*" in "monitors -j") echo '[{"width":5120,"height":1440}]' ;; "plugin load "*) echo ok ;; configerrors) echo "no errors" ;; esac
S
printf '#!/bin/bash\necho JetBrainsMono Nerd Font\n' >$raiz/bin/fc-list
printf '#!/bin/bash\ntouch "${@: -1}"\n' >$raiz/bin/magick
printf '#!/bin/bash\ntouch "$HOME/.local/share/nevebotoes/nevebotoes.so"\n' >$raiz/bin/make
printf '#!/bin/bash\n' >$raiz/bin/sleep
chmod +x $raiz/bin/*; export PATH=$raiz/bin:$PATH
echo 'versao' >$raiz/version.h; export NEVE_HYPR_HEADER=$raiz/version.h
foto() { (cd $HOME && find .config .local/bin .local/share -type f -print0 | sort -z | xargs -0 sha256sum); }
nova() { export HOME=$raiz/$1; mkdir -p $HOME/.config/{hypr,omarchy,foot} $HOME/.local/{bin,share,state}; echo meu-foot >$HOME/.config/foot/foot.ini; echo '{"meu":1}' >$HOME/.config/omarchy/shell.json; echo '-- meu' >$HOME/.config/hypr/autostart.lua; }

nova completa; echo '-- principal' >$HOME/.config/hypr/hyprland.lua
antes=$(foto)
$repo/instalar.sh --sim >$raiz/log 2>&1; checa "instala" $? 0
checa "liga o Neve uma vez" "$(grep -c 'hypr.neve' $HOME/.config/hypr/hyprland.lua)" 1
/bin/sleep 1.1  # cada instalação guarda a cópia numa pasta com a hora
$repo/instalar.sh --sim >>$raiz/log 2>&1; checa "reinstala" $? 0
checa "continua uma vez só" "$(grep -c 'hypr.neve' $HOME/.config/hypr/hyprland.lua)" 1
$repo/desinstalar.sh --sim >>$raiz/log 2>&1; checa "desinstala" $? 0
checa "volta exatamente ao que era" "$(diff <(echo "$antes") <(foto) >$raiz/dif && echo sim || { cat $raiz/dif >&2; echo não; })" sim

nova sem-principal; antes=$(foto)
$repo/instalar.sh --sim >$raiz/log 2>&1; checa "sem hyprland.lua recusa" "$(($? != 0))" 1
checa "e não mexe em nada" "$([[ $(foto) == "$antes" ]] && echo sim || echo não)" sim
echo "falhas: $falhas"; exit $((falhas>0))
