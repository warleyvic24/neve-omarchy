// node --test testes/logica.test.js
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")

// Os arquivos são bibliotecas QML: sem a linha .pragma, rodam como JavaScript comum.
function carrega(nome) {
  const fonte = fs.readFileSync(path.join(__dirname, "..", nome), "utf8").replace(/^\.pragma.*$/m, "")
  const caixa = {}
  vm.runInNewContext(fonte, caixa)
  return caixa
}
const plano = (v) => JSON.parse(JSON.stringify(v))

const G = carrega("Geometria.js")
const area = { x: 0, y: 44, w: 1920, h: 1036 }
const opcoes = { fora: 22, entre: 16, barra: 34, borda: 2 }
const caixa = (nome, a = area) => plano(G.encaixe(a, nome, opcoes))

test("tela toda respeita a borda externa, a barra do título e a borda", () => {
  assert.deepEqual(caixa("tela"), { x: 24, y: 102, w: 1872, h: 954 })
})
test("metades não se sobrepõem e deixam 16 px", () => {
  const e = caixa("metade-esq"), d = caixa("metade-dir")
  assert.equal(e.w, d.w)
  assert.equal(d.x - 2 - (e.x + e.w + 2), 16)
  assert.equal(d.x + d.w + 2, 1920 - 22)
})
test("terços cobrem a área e dois terços ocupam dois deles", () => {
  const a = caixa("terco-esq"), b = caixa("terco-centro"), c = caixa("terco-dir")
  assert.ok(a.x < b.x && b.x < c.x)
  assert.ok(Math.abs(c.x + c.w + 2 - 1898) <= 1)
  assert.ok(Math.abs(caixa("dois-tercos-esq").w - (b.x + b.w - a.x)) <= 1)
  assert.ok(Math.abs(caixa("dois-tercos-dir").x - b.x) <= 1)
})
test("centro é 3:2 e fica no meio da tela larga", () => {
  const larga = { x: 0, y: 44, w: 5120, h: 1396 }
  const c = caixa("centro", larga)
  const alturaTotal = 1396 - 44
  assert.equal(c.w + 4, Math.round(alturaTotal * 1.5))
  assert.ok(Math.abs((c.x - 2) - (5120 - (c.x + c.w + 2))) <= 1)
})
test("monitor à direita soma a origem dele", () => {
  assert.equal(caixa("metade-esq", { ...area, x: 1920 }).x, 1920 + 24)
})
test("nome desconhecido não devolve geometria", () => {
  assert.equal(G.encaixe(area, "qualquer", opcoes), null)
})

const L = carrega("Lista.js")
const janelas = [
  { address: "0xa", title: "Antiga", class: "foot", pid: 10, focusHistoryID: 2, mapped: true, workspace: { name: "1" } },
  { address: "0xb", title: "Atual", class: "chrome", pid: 20, focusHistoryID: 0, mapped: true, workspace: { name: "1" } },
  { address: "0xc", title: "Guardada", class: "chrome", pid: 20, focusHistoryID: 1, mapped: true, workspace: { name: "special:minimizadas" } },
  { address: "0xd", title: "Fantasma", class: "x", pid: -1, focusHistoryID: 3, mapped: false, workspace: { name: "1" } },
]

test("Alt+Tab vai da mais recente à mais antiga e marca minimizadas", () => {
  const l = plano(L.paraTrocar(janelas))
  assert.deepEqual(l.map((j) => j.address), ["0xb", "0xc", "0xa"])
  assert.deepEqual(l.map((j) => j.minimizada), [false, true, false])
})
test("andar dá a volta nas duas direções e aguenta lista vazia", () => {
  assert.equal(L.andar(2, 1, 3), 0)
  assert.equal(L.andar(0, -1, 3), 2)
  assert.equal(L.andar(0, 1, 0), 0)
})
test("forçar encerrar agrupa por processo e diz quantas janelas fecha", () => {
  const apps = plano(L.paraEncerrar(janelas))
  assert.deepEqual(apps.map((a) => [a.pid, a.janelas]), [[20, 2], [10, 1]])
  assert.equal(apps[0].titulo, "Atual")
})

test("área livre desconta a barra, a escala e a rotação", () => {
  const m = { x: 1920, y: 0, width: 3840, height: 2160, scale: 2, transform: 0, reserved: [0, 44, 0, 0] }
  assert.deepEqual(plano(G.area(m)), { x: 1920, y: 44, w: 1920, h: 1036 })
  assert.deepEqual(plano(G.area({ ...m, scale: 1, transform: 1 })), { x: 1920, y: 44, w: 2160, h: 3796 })
})
test("encaixar tira a tela cheia, solta a janela, redimensiona e move", () => {
  const c = plano(G.comandos("0xab12", { x: 24, y: 102, w: 900, h: 800 }))
  assert.equal(c.length, 4)
  assert.match(c[0], /fullscreen_state\(\{ internal = 0, client = 0, window = "address:0xab12" \}\)/)
  assert.match(c[1], /float\(\{ action = "on", window = "address:0xab12" \}\)/)
  assert.match(c[2], /resize\(\{ x = 900, y = 800, window/)
  assert.match(c[3], /move\(\{ x = 24, y = 102, window/)
})
test("endereço estranho não vira comando", () => {
  assert.deepEqual(plano(G.comandos('0x1" })os.exit()', { x: 0, y: 0, w: 1, h: 1 })), [])
  assert.deepEqual(plano(G.mosaico("qualquer")), [])
})
test("encerrar pede dois Enter no mesmo item", () => {
  let e = L.confirmar(-1, 2)
  assert.deepEqual(plano(e), { armado: 2, encerrar: false })
  assert.deepEqual(plano(L.confirmar(e.armado, 2)), { armado: -1, encerrar: true })
  assert.deepEqual(plano(L.confirmar(e.armado, 1)), { armado: 1, encerrar: false })
})

test("escolher foca a janela e a traz para cima", () => {
  const c = plano(L.escolher({ address: "0xa1", minimizada: false }, 3))
  assert.deepEqual(c, [
    'hl.dsp.focus({ window = "address:0xa1" })',
    'hl.dsp.window.alter_zorder({ mode = "top", window = "address:0xa1" })',
  ])
})
test("escolher uma minimizada a devolve à área atual antes de focar", () => {
  const c = plano(L.escolher({ address: "0xa1", minimizada: true }, 3))
  assert.equal(c.length, 3)
  assert.equal(c[0], 'hl.dsp.window.move({ workspace = "3", follow = false, window = "address:0xa1" })')
})
test("escolher nada, ou endereço estranho, não faz nada", () => {
  assert.deepEqual(plano(L.escolher(undefined, 1)), [])
  assert.deepEqual(plano(L.escolher({ address: 'x" })', minimizada: false }, 1)), [])
})
