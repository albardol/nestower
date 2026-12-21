# nestower

Tower defense para NES. Regras em [`docs/design.md`](docs/design.md).

## Compilar

Requer `cc65` e `python3` (Debian/Ubuntu: `sudo apt install cc65`).

```sh
make          # gera build/nestower.nes
make test     # testes estáticos da ROM e do mapa
make run      # abre no fceux; use EMULATOR=... para outro emulador
```

## Como jogar

| Botão | Ação |
|---|---|
| Start | começa o jogo, chama a próxima onda, avança ou repete a fase |
| Direcional | escolhe o espaço de torre (ou a torre, no menu) |
| A | abre o menu de construção; confirma a torre |
| B | fecha o menu |

São 6 fases; as vidas seguem de uma para a outra e, ao perder, repete-se a fase.

O balanceamento fica em `include/balance.inc` e os mapas em `assets/maps/`.
