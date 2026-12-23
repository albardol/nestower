# nestower

Tower defense para NES. Regras em [`docs/design.md`](docs/design.md).

## Compilar

Requer `cc65` e `python3` (Debian/Ubuntu: `sudo apt install cc65`).

```sh
make          # gera build/nestower.nes
make test     # testes estáticos da ROM e do mapa
make run      # abre no fceux; use EMULATOR=... para outro emulador
make TILES=assets/sprites/tiles-001.png   # troca a folha de cenário (fundo e caminho)
make TOWERS=minhas-torres.png             # troca o desenho das torres
```

## Como jogar

| Botão | Ação |
|---|---|
| Start | começa o jogo, avança ou repete a fase |
| Select | no título, abre a tela de senha |
| Direcional | escolhe o espaço de torre (ou a torre, no menu) |
| A | constrói ou evolui a torre (até o nível 3) |
| B | fecha o menu |
| Start | durante a partida, pausa e continua |

São 25 fases; as vidas seguem de uma para a outra e, ao perder, repete-se a fase. Para continuar depois, anote a senha da abertura da fase e digite-a a partir do título (Select).

As paletas ficam em `include/palettes.inc` e os mapas em `assets/maps/`.

`game.config` define o balanceamento (`start`, `score`, `enemies`, `towers`), as fases em `levels` (de 1 a 25, cada uma com `map`, `life_percent` e `waves`) e, em `sprites`, a folha de cenário (`tiles`) e a imagem das torres (`towers`), com caminhos relativos à raiz do projeto. Para usar outro arquivo: `make CONFIG=caminho/outro.config`.
