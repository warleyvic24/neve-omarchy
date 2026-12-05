const test = require("node:test"), assert = require("node:assert/strict"), fs = require("node:fs"), vm = require("node:vm")
const ctx = {}; vm.runInNewContext(fs.readFileSync(__dirname + "/../Nome.js", "utf8").replace(".pragma library", ""), ctx)
const nome = ctx.legivel
test("nome interno vira nome legível", () => {
  assert.equal(nome("org.omarchy.agent", ""), "Agente")
  assert.equal(nome("foot", "Foot"), "Terminal")
  assert.equal(nome("org.omarchy.btop", ""), "Btop")
  assert.equal(nome("com.exemplo.meu-app_novo", ""), "Meu app novo")
})
test("nome do atalho do programa tem preferência", () => {
  assert.equal(nome("google-chrome", "Google Chrome"), "Google Chrome")
  assert.equal(nome("com.anthropic.Claude", "Claude"), "Claude")
})
test("sem janela, sem texto", () => assert.equal(nome("", ""), ""))
