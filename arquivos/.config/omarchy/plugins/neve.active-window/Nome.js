.pragma library

// Nomes que o atalho do programa não resolve bem.
var FIXOS = { "foot": "Terminal", "org.omarchy.agent": "Agente", "org.omarchy.terminal": "Terminal" }

// appId: classe da janela; doAtalho: nome do .desktop, se houver.
function legivel(appId, doAtalho) {
  if (FIXOS.hasOwnProperty(appId)) return FIXOS[appId]
  var nome = doAtalho
  if (!nome) nome = String(appId || "").split(".").pop().replace(/[-_]+/g, " ")
  return nome.charAt(0).toUpperCase() + nome.slice(1)
}
