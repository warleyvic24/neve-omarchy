# ❄️ Neve para Omarchy

Deixa o seu [Omarchy](https://omarchy.org/) com um visual no estilo do macOS: tema claro e escuro, barra nova, botões nas janelas e vidro fosco.

**[Como fica](#-como-fica)** · **[Instalar](#-instalar-em-4-passos)** · [Primeiros passos](#-depois-de-instalar) · [Deu problema?](#-deu-problema) · [Remover](#-remover)

---

## 📸 Como fica

**Escuro** (`neve-noite`)

![Tema escuro: barra no topo e duas janelas com os botões azuis](fotos/escuro.png)

**Claro** (`neve`)

![Tema claro: a mesma tela em tons claros](fotos/claro.png)

<sub>Fotos em uma tela 1920×1080, com o degradê que vem quando você não escolhe um papel de parede.</sub>

---

## ✅ Antes de começar

| Você precisa de | Observação |
|---|---|
| Um computador com **Omarchy** já instalado | O Neve **não é um sistema operacional**. Não funciona no Windows, no macOS nem em outras distribuições Linux. |
| Internet | Para baixar os arquivos, os ícones e o cursor. |
| A sua senha | O computador pode pedir para instalar pacotes. |
| Alguns minutos | |

---

## 🚀 Instalar em 4 passos

### 1. Abra o terminal

Aperte `Super + Enter`. A tecla **Super** é a que tem o logotipo do Windows.

### 2. Copie, cole e aperte Enter

Use o botão de copiar no canto do quadro abaixo. No terminal, cole com `Ctrl + Shift + V`.

```bash
git clone https://github.com/warleyvic24/neve-omarchy.git && cd neve-omarchy && ./instalar.sh
```

### 3. Responda o que o instalador perguntar

- Quando aparecer `Continuar? [s/N]`, digite **s** e aperte Enter.
- Se pedir a senha, digite e aperte Enter. **Nada aparece na tela enquanto você digita**, e isso é normal.
- Se perguntar se pode instalar um pacote, confirme.

Espere aparecer **`==> Pronto`**. Se houver uma lista de avisos, veja [Deu problema?](#-deu-problema).

### 4. Saia e entre de novo

Aperte `Super + Esc`, escolha sair da sessão (ou reiniciar) e entre outra vez. Pronto.

> **Não rode com `sudo`.** O instalador pede a senha sozinho quando precisa.

---

## 👋 Depois de instalar

| Aperte | Para |
|---|---|
| `Super + Espaço` | Abrir a grade de aplicativos |
| `Super + Alt + Espaço` | Abrir o menu do Omarchy |
| `Super + Alt + T` | Trocar entre claro e escuro |
| `Super + Alt + C` | Organizar em três colunas (de novo para voltar) |
| `Super + Alt + M` | Ver as janelas minimizadas |
| `Super + M` | Minimizar a janela |
| `Alt + Tab` | Trocar de janela, vendo todas |
| `Super + Alt + E` | Encaixar a janela |
| `Super + Alt + Esc` | Forçar um programa a encerrar |

Esses atalhos substituem o que já estiver nas mesmas teclas.

Cada janela ganha três botões no canto de cima: **fechar**, **minimizar** e **maximizar**. Segurar o verde, ou clicar nele com o botão direito, abre o menu de encaixe.

O tema muda sozinho: claro às 07:00 e escuro às 18:00. A tela fica mais quente das 20:00 às 07:00.

---

## 🎁 O que vem junto

- Temas `neve` (claro) e `neve-noite` (escuro)
- Barra de cima com menu, relógio, Central de Controle, bandeja e minimizadas
- Botões de janela, feitos por um plugin próprio para o Hyprland
- Encaixe, Alt+Tab visual e forçar encerrar, com flocos de neve
- Vidro fosco, cantos arredondados, ícones WhiteSur e cursor estilo macOS
- Fonte JetBrains Mono em todo o sistema

---

## ⚙️ Opções

**Usar o seu papel de parede:** antes de instalar, coloque imagens `.jpg` ou `.png` nas pastas `neve-omarchy/papeis/claro/` e `neve-omarchy/papeis/escuro/`. Sem imagens, entra um degradê simples. Para fazer isso, rode os comandos em partes:

```bash
git clone https://github.com/warleyvic24/neve-omarchy.git
cd neve-omarchy
# agora copie suas imagens para papeis/claro e papeis/escuro
./instalar.sh
```

**Manter o seu terminal como está** (não mexe no `foot.ini` nem no `starship.toml`):

```bash
./instalar.sh --sem-terminal
```

**Incluir a busca no estilo Spotlight** (desligada por padrão):

```bash
./instalar.sh --com-spotlight
```

Baixa o [omarchy-spotlight](https://github.com/maajix/omarchy-spotlight), de Max Randhahn (MIT), numa versão fixa, e traduz parte dos textos. É **código de terceiro**, que roda dentro da barra: leia antes se quiser. `Super + Espaço` e `Alt + Espaço` passam a abrir a busca, e a grade de aplicativos fica no botão direito do menu do canto. A área de transferência só aparece quando você digita `cb`. Depois de instalado, ele continua ligado nas reinstalações; o `desinstalar.sh` o remove. Esta opção foi testada em pasta falsa, não em um computador limpo.

**Pular a pergunta de confirmação:** `./instalar.sh --sim`

---

## 🆘 Deu problema?

| O que apareceu | O que fazer |
|---|---|
| `'omarchy' não encontrado` | Este computador não tem o Omarchy. O Neve não funciona sem ele. |
| `abra um terminal dentro da sessão do Hyprland` | Rode no terminal do próprio desktop, não por SSH nem na tela preta de texto. |
| `destination path 'neve-omarchy' already exists` | Você já baixou antes. Rode: `cd neve-omarchy && git pull && ./instalar.sh` |
| Aviso sobre **ícones** ou **cursor** | Rode: `omarchy pkg aur add whitesur-icon-theme apple_cursor` e depois `./instalar.sh` de novo. |
| **Botões de janela** não apareceram | Rode: `~/.local/bin/neve-botoes carregar`. Se falhar, veja `~/.local/share/nevebotoes/compilacao.log`. |
| Os botões causam travamento | Rode: `~/.local/bin/neve-botoes desligar` |
| A barra não mudou | Rode: `omarchy restart shell` |
| Aviso de erro de configuração | Rode: `hyprctl configerrors` e copie o texto ao pedir ajuda. |

Não resolveu? [Abra um chamado](https://github.com/warleyvic24/neve-omarchy/issues) e cole a mensagem que apareceu. Confira antes se não há nada pessoal no texto.

---

## 🧹 Remover

```bash
cd neve-omarchy && ./desinstalar.sh
```

Devolve os arquivos de antes da primeira instalação (inclusive a barra, então mudanças feitas nela depois se perdem). Os pacotes instalados continuam.

Uma cópia do que foi substituído fica em `~/.local/state/neve-instalacao/`.

---

## ⚠️ Leia antes: limites

- Testado no Omarchy 4.6 com Hyprland 0.57.2. Em outras versões, partes podem não funcionar.
- **O instalador ainda não foi testado em um computador limpo.** Se for o primeiro a testar, conte o resultado.
- Os botões de janela são um plugin em C++, compilado na sua máquina. Ele roda dentro do Hyprland: um erro nele pode derrubar a sessão. Se a carga falhar, ele não tenta de novo sozinho.
- Depois de atualizar o Hyprland, o plugin é recompilado no próximo login e pode precisar de correção.
- Os componentes da barra derivados do Omarchy são cópias: não recebem as atualizações do Omarchy.
- Como em qualquer script da internet, você pode ler o [`instalar.sh`](instalar.sh) antes de rodar.

---

## 📄 Créditos e licenças

O Neve é distribuído sob a licença [MIT](LICENSE). Partes derivadas mantêm as licenças originais:

- A base de desenho dos botões de janela vem do [hyprbars](https://github.com/hyprwm/hyprland-plugins) (BSD-3): [`licencas/LICENSE-hyprbars`](licencas/LICENSE-hyprbars)
- Vários componentes da barra e das notificações são derivados do [Omarchy](https://github.com/omacom/omarchy) (MIT): [`licencas/LICENSE-omarchy`](licencas/LICENSE-omarchy)
