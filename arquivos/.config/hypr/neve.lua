-- Ajustes do desktop Neve. Carregado depois dos toggles do Omarchy.

-- Ajuste que depende da tela, escrito pelo instalar.sh em hypr/neve-tela.lua.
pcall(require, "hypr.neve-tela")

local state = os.getenv("HOME") .. "/.local/state/omarchy/current/theme.name"
local file = io.open(state, "r")
local theme = file and file:read("*l") or ""
if file then file:close() end

if theme == "neve" or theme == "neve-noite" then
  -- Mais respiro para o papel de parede aparecer na tela larga.
  hl.config({ general = { gaps_in = 8, gaps_out = 22 } })

  -- Vidro fosco: o claro não pode escurecer o que está atrás.
  hl.config({ decoration = { blur = {
    enabled = true, size = 12, passes = 3, vibrancy = 0.5,
    brightness = theme == "neve" and 1.0 or 0.9,
  } } })
end

o.launch_on_start(os.getenv("HOME") .. "/.config/omarchy/hooks/theme-set.d/20-neve-look")

-- Super+Alt+C: uma janela no centro e as outras nas laterais.
hl.config({ master = { orientation = "center", mfact = 0.5 } })

-- Vidro: desfoca o que está atrás dos painéis, menus e avisos do shell.
if theme == "neve" or theme == "neve-noite" then
  hl.config({ decoration = { blur = { popups = true, noise = 0.012, contrast = 1.0 } } })
  hl.layer_rule({
    match = { namespace = "^(omarchy-menu|omarchy-notifications|omarchy-osd|omarchy-keyboard-panel|omarchy-emojis|omarchy-clipboard|omarchy-image-selector|omarchy-reminders|neve-flocos|omarchy-dock|omarchy-dock-apps|omarchy-dock-preview|omarchy-polkit)$" },
    blur = true,
    -- abaixo do alpha dos menus (0.46): senão o Hyprland não desfoca o cartão
    ignore_alpha = 0.4,
  })
  -- Os painéis da barra são popups dela: a regra precisa ser pedida na barra.
  hl.layer_rule({ match = { namespace = "^omarchy-bar$" }, blur = true, blur_popups = true, ignore_alpha = 0.3 })
end

-- Movimento: curva curta e suave, no espírito das molas do macOS.
if theme == "neve" or theme == "neve-noite" then
  hl.curve("neveMola", { type = "bezier", points = { { 0.32, 0.72 }, { 0, 1 } } })
  hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "neveMola" })
  hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "neveMola", style = "popin 94%" })
  hl.animation({ leaf = "workspaces", enabled = true, speed = 2.8, bezier = "neveMola", style = "slide" })
end

-- Botões fechar, minimizar e maximizar nas janelas.
require("hypr.neve-botoes")
o.launch_on_start(os.getenv("HOME") .. "/.local/bin/neve-botoes")

-- Redimensionar a janela puxando pela borda.
hl.config({ general = { resize_on_border = true } })

-- Atalhos do Neve (o rebind substitui o que já houver na mesma tecla).
local bin = os.getenv("HOME") .. "/.local/bin/"
o.rebind("SUPER + ALT + T", "Alternar tema claro/escuro", bin .. "neve-alternar")
o.rebind("SUPER + ALT + C", "Alternar três colunas", bin .. "neve-colunas")
o.rebind("SUPER + M", "Minimizar janela", bin .. "neve-minimizar")
o.rebind("SUPER + SPACE", "Aplicativos", "omarchy-shell omarchy.dock apps")
o.rebind("SUPER + ALT + SPACE", "Menu do Omarchy", "omarchy-menu toggle root")

-- Alt+Tab, encaixe e forçar encerrar, com flocos.
require("hypr.neve-flocos")
