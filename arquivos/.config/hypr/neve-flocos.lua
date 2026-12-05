-- Neve flocos: Alt+Tab, encaixe e forçar encerrar (plugin neve.flocos).
-- Para desligar: apague require("hypr.neve-flocos") em neve.lua e rode
-- `omarchy plugin disable neve.flocos`. O Alt+Tab do Omarchy volta.
local chama = os.getenv("NEVE_FLOCOS_CHAMA") or "omarchy-shell shell summon neve.flocos"
local function flocos(campos)
  return chama .. " '{" .. campos .. "}'"
end

o.bind("SUPER + ALT + E", "Encaixar janela", flocos('"tela":"encaixe"'))
o.bind("SUPER + ALT + ESCAPE", "Forçar encerrar", flocos('"tela":"encerrar"'))

-- Alt+Tab. As teclas são tratadas aqui, num submapa; o plugin só mostra.
local TROCA = "neve-alternar"
local function pede(campos)
  hl.dispatch(hl.dsp.exec_cmd(flocos('"tela":"alternar",' .. campos)))
end
local function termina(acao)
  hl.dispatch(hl.dsp.submap("reset"))
  pede('"acao":"' .. acao .. '"')
end
local function comeca(passo)
  return function()
    hl.dispatch(hl.dsp.submap(TROCA))
    pede('"passo":' .. passo)
  end
end

hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")
o.bind("ALT + TAB", "Trocar de janela", comeca(1))
o.bind("ALT + SHIFT + TAB", "Trocar de janela (voltando)", comeca(-1))

hl.define_submap(TROCA, function()
  hl.bind("ALT + TAB", function() pede('"passo":1') end)
  hl.bind("ALT + SHIFT + TAB", function() pede('"passo":-1') end)
  hl.bind("ALT + ESCAPE", function() termina("cancelar") end)
  hl.bind("ESCAPE", function() termina("cancelar") end)
end)

-- Soltar o Alt escolhe. Fica fora do submapa porque o Hyprland procura o atalho
-- de soltar onde a tecla foi apertada.
for _, tecla in ipairs({ "ALT + Alt_L", "ALT + SHIFT + Alt_L", "ALT + Alt_R", "ALT + SHIFT + Alt_R" }) do
  hl.bind(tecla, function()
    if hl.get_current_submap() == TROCA then termina("confirmar") end
  end, { release = true, transparent = true })
end
