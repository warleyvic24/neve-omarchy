-- Botões de janela no estilo do macOS: plugin próprio, fonte em ~/.local/share/nevebotoes.
-- Para desligar: apague a linha require("hypr.neve-botoes") em neve.lua e reinicie a sessão.
local home = os.getenv("HOME")
local file = io.open(home .. "/.local/state/omarchy/current/theme.name", "r")
local theme = file and file:read("*l") or ""
if file then file:close() end

-- Super+Alt+M mostra ou esconde as janelas minimizadas.
hl.bind("SUPER + ALT + M", hl.dsp.workspace.toggle_special("minimizadas"))

-- Antes de o plugin carregar, estas opções não existem.
if not (hl.plugin and hl.plugin.nevebotoes) then return end

local claro = theme == "neve"
hl.config({ plugin = { nevebotoes = {
  enabled = claro or theme == "neve-noite",
  height = 34,
  text_size = 15,
  font = "JetBrainsMono Nerd Font",
  -- mesma cor e transparência do fundo do foot, para a emenda não aparecer
  bar_color = claro and "rgba(f5f5f7e0)" or "rgba(121b2cc7)",
  text_color = claro and "rgb(1d1d1f)" or "rgb(f2f2f7)",
  inactive_color = claro and "rgb(d1d1d6)" or "rgb(4a5266)",
  -- Tons do azul do terminal: o do meio é o próprio destaque de cada tema.
  close_color = claro and "rgb(004a99)" or "rgb(2f6fd0)",
  minimize_color = claro and "rgb(0066cc)" or "rgb(4da3ff)",
  maximize_color = claro and "rgb(6aaeee)" or "rgb(a8d4ff)",
  -- sem uso desde que os símbolos viraram cristais; mantido para a versão anterior do plugin
  symbol_color = claro and "rgba(ffffffee)" or "rgba(121b2cdd)",
} } })

-- Segurar ou clicar com o direito no verde abre o menu de encaixe.
-- Para desligar o gesto: apague este bloco. A versão antiga do plugin não o conhece.
if hl.plugin.nevebotoes.menu then
  hl.config({ plugin = { nevebotoes = {
    menu_command = [==[omarchy-shell shell summon neve.flocos "{\"tela\":\"encaixe\",\"janela\":\"$1\"}"]==],
  } } })
end
