# nestower — design do jogo

Tower defense simplificado para NES, em uma única tela.

## Fluxo de telas

Título "NESTOWER" → partida → "VITORIA" ou "DERROTA" → Start volta ao título.

Os textos na tela não têm acentos.

## Mapa

Caminho em caracol no sentido horário, do canto superior esquerdo até a base no centro, com 10 espaços de torre nas faixas livres. O esboço abaixo mostra o formato, não a grade final.

```
E > > > > > > > > > > >
. . . . . . . . . . . v
. . > > > > > > > . . v
. . ^ . . . . . v . . v
. . ^ . . B < < < . . v
. . ^ . . . . . . . . v
. . ^ < < < < < < < < <

E = entrada   B = base   . = área livre
```

## Regras

- O objetivo é sobreviver a 5 ondas com 5 vidas.
- Cada inimigo que chega à base tira 1 vida.
- Start chama a próxima onda.
- O dinheiro inicial é 150; só se ganha dinheiro matando inimigos.
- É possível construir a qualquer momento. Não há venda nem melhoria.

## Controles

- Direcional: escolhe o espaço de torre.
- A: abre o menu de construção no HUD. Em espaço ocupado, não faz nada.
- Com o menu aberto: direcional escolhe a torre, A confirma e B fecha. O jogo não para.
- Torre sem dinheiro suficiente aparece apagada.

## Torres

Círculos de cores diferentes, desenhados no fundo (não são sprites).

| Torre | Custo | Dano | Intervalo | Alcance |
|---|---|---|---|---|
| Rápida | 50 | 1 | 0,25 s (15 quadros) | 40 px |
| Forte | 100 | 10 | 1,5 s (90 quadros) | 40 px |

A torre mira o inimigo mais avançado no caminho que esteja dentro do alcance.

## Projéteis

- Perseguem o alvo em linha direta, a 240 px/s (4 px por quadro), e sempre acertam.
- Se o alvo morrer antes, o projétil desaparece.
- Há no máximo um projétil por torre.

## Inimigos

Sprites quadrados de 8×8 em duas cores.

| Inimigo | Vida | Velocidade | Recompensa |
|---|---|---|---|
| Fraco | 3 | 40 px/s | 5 |
| Resistente | 20 | 20 px/s | 15 |

## Ondas

| Onda | Fracos | Resistentes |
|---|---|---|
| 1 | 8 | 0 |
| 2 | 12 | 0 |
| 3 | 8 | 3 |
| 4 | 10 | 6 |
| 5 | 15 | 10 |

- Surge um inimigo por segundo, com os tipos intercalados nas ondas mistas.
- Há no máximo 12 inimigos vivos; o surgimento espera quando o limite é atingido.

## HUD

No topo: vidas, dinheiro e onda (`VIDA 5  $150  ONDA 1/5`).

## Requisitos técnicos

- Quando houver mais de 8 sprites em uma linha, alternar a prioridade na OAM a cada quadro.
- Manter os valores de balanceamento desta página em um único arquivo de código.

## Fora do escopo

Pontuação, progressão, som e pausa.
