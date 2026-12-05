# Neve para Omarchy

Um visual claro e escuro no estilo do macOS para o [Omarchy](https://omarchy.org/).

**Não é um sistema operacional.** É uma personalização: você precisa ter o Omarchy já instalado.

## Instalar

Abra um terminal dentro da sua sessão e rode:

```bash
git clone https://github.com/warleyvic24/neve-omarchy.git
cd neve-omarchy
./instalar.sh
```

O instalador pede confirmação, pode pedir sua senha para instalar pacotes e guarda uma cópia de tudo que substituir em `~/.local/state/neve-instalacao/`. Depois, saia da sessão e entre de novo.

Opções:

- `--sem-terminal`: não mexe no `foot.ini` nem no `starship.toml`
- `--sim`: não pede confirmação

**Papéis de parede:** coloque suas imagens (`.jpg` ou `.png`) em `papeis/claro/` e `papeis/escuro/` antes de instalar. Sem imagens, é usado um degradê simples.

## O que vem junto

- Temas `neve` (claro) e `neve-noite` (escuro), com troca automática às 07:00 e às 18:00
- Barra de cima com menu, relógio, Central de Controle, bandeja e indicador de minimizadas
- Botões fechar, minimizar e maximizar nas janelas (plugin próprio para o Hyprland)
- Vidro fosco, cantos arredondados, ícones WhiteSur, cursor estilo macOS
- JetBrains Mono como fonte padrão e luz noturna das 20:00 às 07:00

## Atalhos

| Atalho | O que faz |
|---|---|
| `Super + Espaço` | Grade de aplicativos |
| `Super + Alt + Espaço` | Menu do Omarchy |
| `Super + Alt + T` | Alterna claro e escuro |
| `Super + Alt + C` | Três colunas / mosaico normal |
| `Super + Alt + M` | Mostra as janelas minimizadas |

Esses atalhos substituem o que já estiver nas mesmas teclas.

## Desfazer

```bash
./desinstalar.sh
```

Ele devolve os arquivos de antes da primeira instalação (inclusive a barra, então mudanças feitas na barra depois se perdem). Os pacotes instalados continuam.

## Limites

- Testado no Omarchy 4.6 com Hyprland 0.57.2. Em outras versões, partes podem não funcionar.
- O instalador ainda não foi testado em um computador limpo.
- Os botões de janela são um plugin em C++, compilado na sua máquina. Ele roda dentro do Hyprland: um erro nele pode derrubar a sessão. Se a carga falhar, ele não tenta de novo sozinho.
  - Desligar: `~/.local/bin/neve-botoes desligar`
  - Tentar de novo: `~/.local/bin/neve-botoes carregar`
- Depois de atualizar o Hyprland, o plugin é recompilado no próximo login e pode precisar de correção.
- Os componentes da barra derivados do Omarchy são cópias: não recebem as atualizações do Omarchy.

## Créditos e licenças

- A base de desenho dos botões de janela vem do [hyprbars](https://github.com/hyprwm/hyprland-plugins) (BSD-3): `licencas/LICENSE-hyprbars`
- Vários componentes da barra e das notificações são derivados do [Omarchy](https://github.com/omacom/omarchy) (MIT): `licencas/LICENSE-omarchy`
