-- neve-noite: cantos suaves, sombra ampla e transições curtas.
hl.config({
  general = {
    gaps_in = 6,
    gaps_out = 14,
    border_size = 1,
    col = { active_border = "rgba(ffffff26)", inactive_border = "rgba(ffffff26)" },
  },
  decoration = {
    rounding = 20,
    rounding_power = 3,
    shadow = { enabled = true, range = 32, render_power = 3, color = "rgba(00000099)", color_inactive = "rgba(00000033)" },
  },
  group = { col = { border_active = "rgba(4da3ff88)", border_inactive = "rgba(ffffff26)" } },
})
hl.env("XCURSOR_THEME", "macOS-White")
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4, bezier = "linear", style = "popin 96%" })
