# Neve flocos

Plugin do shell do Omarchy com três telas, nas cores do tema ativo e com flocos de neve.

| Recurso | Como usar |
|---|---|
| Encaixe de janelas | `Super+Alt+E`, ou segurar / clicar com o direito no botão verde |
| Alt+Tab visual | segurar `Alt`; `Tab` e `Shift+Tab` andam, soltar escolhe, `Esc` cancela |
| Forçar encerrar | `Super+Alt+Esc` ou o menu do floco; `Enter` duas vezes |

Animações respeitam `omarchy toggle animations`.

## Instalar
1. Copie esta pasta para `~/.config/omarchy/plugins/` e rode `omarchy plugin enable neve.flocos`.
2. Copie `neve-flocos.lua` para `~/.config/hypr/` e inclua `require("hypr.neve-flocos")`.
3. `hyprctl reload`.

O gesto no botão verde e os cristais dependem do plugin `nevebotoes`
(`menu_command` em `neve-botoes.lua`).

## Desligar
Apague `require("hypr.neve-flocos")`, rode `omarchy plugin disable neve.flocos` e
`hyprctl reload`. O Alt+Tab do Omarchy volta. Só o gesto do verde: apague o bloco do
`menu_command`.

## Como funciona
| Arquivo | Papel |
|---|---|
| `Flocos.qml` | recebe os pedidos e executa os comandos no Hyprland |
| `Tela*.qml` | as três telas |
| `Floco.qml`, `SeloGelo.qml`, `QuedaFlocos.qml`, `Cores.qml` | o visual |
| `Geometria.js`, `Lista.js` | cálculos puros, com testes |
| `consulta.sh` | retrato das janelas, monitores e espaçamentos |

No Alt+Tab as teclas são do Hyprland (submapa `neve-alternar`) e o plugin só mostra.
Assim o teclado volta ao normal ao soltar o `Alt`, mesmo que a tela falhe.
O atalho de soltar fica **fora** do submapa: o Hyprland o procura onde a tecla foi apertada.

## Testes
`testes/tudo.sh` roda tudo (precisa de `node`, `wtype`, `jq`, `grim`).
`testes/vistas.sh neve saida.png` gera uma imagem das telas num tema.
