-- neve: cantos suaves, sombra ampla e transições curtas.
hl.config({
  general = {
    gaps_in = 6,
    gaps_out = 14,
    border_size = 1,
    col = { active_border = "rgba(0066cc88)", inactive_border = "rgba(0000001f)" },
  },
  decoration = {
    rounding = 20,
    rounding_power = 3,
    shadow = { enabled = true, range = 24, render_power = 3, color = "rgba(0000002e)" },
  },
  group = { col = { border_active = "rgba(0066cc88)", border_inactive = "rgba(0000001f)" } },
})
hl.env("XCURSOR_THEME", "macOS")
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4, bezier = "linear", style = "popin 96%" })
