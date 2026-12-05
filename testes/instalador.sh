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
# Spotlight: opcional, desligado por padrão
cat >$raiz/bin/git <<'S'
#!/bin/bash
[[ -n $GIT_FALHA ]] && exit 1
if [[ $1 == clone ]]; then mkdir -p "${@: -1}"; echo plugin >"${@: -1}/manifest.json"; fi
S
chmod +x $raiz/bin/git
tem() { grep -c "$1" "$HOME/$2" 2>/dev/null || true; }
plug=.config/omarchy/plugins/io.github.maajix.spotlight

nova sem-opcao; echo '-- principal' >$HOME/.config/hypr/hyprland.lua
$repo/instalar.sh --sim >$raiz/log 2>&1
checa "sem a opção não baixa o Spotlight" "$([[ -e $HOME/$plug ]] && echo sim || echo não)" não
checa "sem a opção não há lupa na barra" "$(tem neve.busca .config/omarchy/shell.json)" 0

nova com-opcao; echo '-- principal' >$HOME/.config/hypr/hyprland.lua
antes=$(foto)
$repo/instalar.sh --sim --com-spotlight >$raiz/log 2>&1; checa "instala com Spotlight" $? 0
checa "baixa o plugin" "$([[ -f $HOME/$plug/manifest.json ]] && echo sim || echo não)" sim
checa "lupa na barra" "$(tem neve.busca .config/omarchy/shell.json)" 1
checa "plugin ligado" "$(tem io.github.maajix.spotlight .config/omarchy/shell.json)" 1
checa "atalho carregado" "$(tem hypr.neve-spotlight .config/hypr/hyprland.lua)" 1
checa "área de transferência só com cb" "$(jq .clipboardSearchAlways $HOME/.config/omarchy/spotlight.json)" false
/bin/sleep 1.1
$repo/instalar.sh --sim >>$raiz/log 2>&1
checa "reinstalar sem a opção mantém a lupa" "$(tem neve.busca .config/omarchy/shell.json)" 1
checa "e o atalho uma vez só" "$(tem hypr.neve-spotlight .config/hypr/hyprland.lua)" 1
$repo/desinstalar.sh --sim >>$raiz/log 2>&1; checa "desinstala com Spotlight" $? 0
checa "remove o plugin baixado" "$([[ -e $HOME/$plug ]] && echo sim || echo não)" não
checa "volta ao que era" "$([[ $(foto) == "$antes" ]] && echo sim || echo não)" sim

nova ja-tinha; echo '-- principal' >$HOME/.config/hypr/hyprland.lua
mkdir -p $HOME/$plug; echo meu >$HOME/$plug/manifest.json; echo '{"meu":true}' >$HOME/.config/omarchy/spotlight.json
$repo/instalar.sh --sim --com-spotlight >$raiz/log 2>&1
$repo/desinstalar.sh --sim >>$raiz/log 2>&1
checa "não apaga Spotlight que já existia" "$(cat $HOME/$plug/manifest.json)" meu
checa "nem a configuração dele" "$(cat $HOME/.config/omarchy/spotlight.json)" '{"meu":true}'

nova sem-rede; echo '-- principal' >$HOME/.config/hypr/hyprland.lua
GIT_FALHA=1 $repo/instalar.sh --sim --com-spotlight >$raiz/log 2>&1; checa "sem download ainda instala" $? 0
checa "e não deixa lupa quebrada" "$(tem neve.busca .config/omarchy/shell.json)$(tem hypr.neve-spotlight .config/hypr/hyprland.lua)" 00
echo "falhas: $falhas"; exit $((falhas>0))
