# AGENTS.md — nestower

Diretivas para agentes de código (e pessoas) que trabalham neste jogo para NES.

## Projeto

| Item | Decisão |
|---|---|
| Plataforma | NES, NTSC |
| CPU | Ricoh 2A03 (6502 sem modo decimal) |
| Linguagem | Assembly 6502 |
| Toolchain | `ca65` + `ld65` (suíte cc65) |
| Mapper | NROM (0): 32 KB de PRG-ROM, 8 KB de CHR-ROM |
| Formato | iNES (`build/nestower.nes`) |
| Emulador de referência | Mesen |

Não troque mapper, linguagem, região ou toolchain sem aprovação.

**Design do jogo:** tower defense em uma única tela, definido em [`docs/design.md`](docs/design.md). Não invente mecânicas, personagens ou fases além dele; pergunte.

Todo código, arte e música deve ser original ou ter licença compatível registrada em `CREDITS.md`. Não copie assets de jogos comerciais.

## Estrutura

```
src/            código (.s)
  main.s        reset, loop principal, NMI
  ppu.s         acesso à PPU e buffer de VRAM
  input.s       leitura dos controles
  audio.s       motor de som
include/        constantes e macros (.inc)
assets/
  chr/          tiles e sprites (.chr)
  maps/         nametables e dados de fases
  audio/        música e efeitos
tools/          scripts de conversão
tests/          testes (scripts Lua do Mesen)
nrom.cfg        configuração do linker
Makefile
```

Crie arquivos e pastas só quando houver conteúdo para eles.

## Comandos

O `Makefile` deve oferecer:

```sh
make          # gera build/nestower.nes
make run      # abre a ROM no emulador
make test     # roda os testes
make clean    # apaga build/
```

A toolchain precisa estar instalada (no Debian/Ubuntu: `sudo apt install cc65`). Se uma ferramenta faltar, avise em vez de substituí-la.

## Restrições do hardware

### Memória

| Faixa | Uso |
|---|---|
| `$0000-$00FF` | Zero page: ponteiros e variáveis muito usadas |
| `$0100-$01FF` | Pilha |
| `$0200-$02FF` | Cópia da OAM (sprites) |
| `$0300-$07FF` | RAM geral e buffer de VRAM |
| `$8000-$FFFF` | PRG-ROM |

São só 2 KB de RAM. Reserve memória com `.res` nos segmentos, sem endereços soltos no código.

### PPU

- Escreva em VRAM e paletas **somente no vblank** ou com a renderização desligada.
- O vblank NTSC tem cerca de 2270 ciclos de CPU. O OAM DMA consome 513 ou 514 deles.
- A lógica do jogo não escreve na PPU: ela preenche um buffer que o NMI descarrega.
- Leia `$2002` antes de escrever em `$2005`/`$2006`.
- Restaure o scroll depois de qualquer acesso a `$2006`.
- No reset, espere dois vblanks antes de usar a PPU.

### Gráficos

- Tela de 256×240; mantenha texto e HUD longe das bordas (overscan).
- Máximo de 64 sprites na tela e **8 por scanline**.
- 4 paletas de fundo e 4 de sprite, com 3 cores cada, além da cor de fundo comum.
- Cada paleta de fundo vale para uma área de 16×16 pixels.
- Não use a cor `$0D`.

### CPU e áudio

- Um quadro NTSC tem cerca de 29780 ciclos de CPU.
- Não há multiplicação nem divisão em hardware: use shifts e tabelas.
- Não há ponto flutuante: use ponto fixo 8.8 para posição e velocidade.
- Se usar samples DMC, a leitura do controle precisa ser protegida contra o conflito de DMA.

## Arquitetura

- **Loop principal:** espera o NMI → lê o controle → atualiza a lógica → monta sprites e buffer de VRAM.
- **NMI:** salva A, X e Y; faz OAM DMA; descarrega o buffer; restaura o scroll; atualiza o áudio; restaura os registradores.
- O NMI deve terminar o trabalho de PPU dentro do vblank. Se o quadro atrasar, ele não pode enviar um buffer incompleto.
- O estado do jogo (título, partida, pausa, fim) é controlado por uma máquina de estados com tabela de saltos.
- Entidades usam *struct of arrays* (`enemy_x`, `enemy_y`, ...), indexadas por X ou Y.

## Convenções de código

- Rótulos e variáveis em `snake_case`; constantes em `UPPER_SNAKE_CASE`.
- Identificadores em inglês; comentários em português.
- Rótulos locais com `@`.
- Indentação de 4 espaços; instruções em minúsculas.
- Registradores e valores fixos recebem nome (`PPUCTRL`, não `$2000`).
- Toda sub-rotina documenta entradas, saídas e registradores alterados:

```asm
; Lê o controle 1.
; Saída:  pad1 = botões (A,B,Sel,Start,Cima,Baixo,Esq,Dir)
; Altera: A, X
read_pad1:
```

- Comente o motivo, não a instrução.
- Em trechos críticos, anote o custo em ciclos.

## Verificação

Antes de dar uma tarefa por concluída:

1. `make clean && make` sem erros nem avisos.
2. `make test` passando, quando houver testes.
3. Rodar a ROM no emulador e conferir o comportamento alterado.
4. Se mexeu no NMI ou na PPU, conferir no Mesen que não há escrita fora do vblank nem glitches.

Se não for possível executar alguma etapa, diga qual e por quê. Compilar não prova que o jogo funciona.

## Git

- Não gere commit e não crie branch a menos que seja explicamente requisitado
- Não versione `build/`, arquivos `.o` nem ROMs de terceiros.
