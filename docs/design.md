# nestower — design do jogo

Tower defense simplificado para NES, em uma única tela.

## Fluxo de telas

Título "NESTOWER" → fase 1 → ... → fase 6.

- Ao concluir uma fase: "FASE CONCLUIDA"; Start começa a próxima.
- Ao concluir a fase 6: "VITORIA"; Start volta ao título.
- Ao perder: "DERROTA"; Start repete a mesma fase.

Os textos na tela não têm acentos. O título só aparece ao ligar o jogo e depois da vitória final; da tela de derrota não se volta a ele sem reiniciar o console.

## Fases

São 6 fases, cada uma com um mapa e 10 ondas.

- As vidas seguem de uma fase para a outra. Ao repetir uma fase, voltam ao valor que tinham na entrada.
- Dinheiro, torres e ondas reiniciam a cada fase.
- A vida dos inimigos cresce a cada fase; velocidade e recompensa não mudam.

| Fase | Mapa | Fraco | Resistente |
|---|---|---|---|
| 1 | caracol horário | 3 | 20 |
| 2 | zigue-zague horizontal | 4 | 24 |
| 3 | zigue-zague vertical | 4 | 28 |
| 4 | caracol anti-horário | 5 | 32 |
| 5 | U duplo | 5 | 36 |
| 6 | S curto | 6 | 40 |

Todos os mapas têm 10 espaços de torre. Quanto mais curto o caminho, menos tempo os inimigos ficam ao alcance.

| Fase | Comprimento do caminho |
|---|---|
| 1 | 1328 px |
| 2 | 880 px |
| 3 | 944 px |
| 4 | 1328 px |
| 5 | 704 px |
| 6 | 608 px |

## Mapas

Cada fase é um arquivo `assets/maps/levelN.txt`, com uma grade de 16×12 blocos de 16×16 px abaixo do HUD:

| Símbolo | Significado |
|---|---|
| `#` | caminho |
| `B` | base, no fim do caminho |
| `o` | espaço de torre |
| `.` | área livre |

- O caminho começa no único `#` da borda esquerda e termina em `B`.
- Ele não pode se ramificar, e dois trechos paralelos precisam de pelo menos um bloco entre si.
- São exatamente 10 espaços de torre e no máximo 32 trechos retos.
- O número de fases (6) está em `tools/gen_assets.py`; acrescentar uma fase também exige incluir o mapa e a tela em `src/game.s` e `src/ppu.s` e a vida dos inimigos em `include/balance.inc`.

## Regras

- O objetivo é sobreviver às 10 ondas de cada uma das 6 fases, começando com 5 vidas.
- Cada inimigo que chega à base tira 1 vida.
- Start chama a próxima onda, só quando a anterior terminou. O primeiro inimigo surge na hora.
- A fase termina quando a onda 10 acaba com pelo menos 1 vida. A derrota é imediata ao chegar a 0 vidas.
- O dinheiro inicial é 150; só se ganha dinheiro matando inimigos. Somando tudo, uma fase rende até 2380.
- É possível construir e evoluir a qualquer momento. Não há venda.

## Controles

| Situação | Botão | Ação |
|---|---|---|
| Telas de título e de fim | Start | avança |
| Partida | Direcional | move o seletor para o espaço de torre mais próximo naquela direção |
| Partida | A | em espaço vazio, abre o menu de construção; sobre uma torre, o de evolução |
| Partida | Start | chama a próxima onda |
| Menu de construção | Direcional | escolhe a torre rápida ou a forte |
| Menus | A | confirma e fecha |
| Menus | B | fecha sem comprar |

- O seletor são quatro cantos em volta do espaço.
- Os menus ocupam uma linha do HUD e o jogo não para.
- Opção sem dinheiro suficiente aparece apagada, e A não faz nada.

## Torres

Círculos de cores diferentes, desenhados no fundo (não são sprites).

| Torre | Custo | Dano | Intervalo | Alcance |
|---|---|---|---|---|
| Rápida | 50 | 1 | 0,25 s (15 quadros) | 40 px |
| Forte | 100 | 10 em área | 2,5 s (150 quadros) | 40 px |

- A torre mira o inimigo mais avançado no caminho que esteja dentro do alcance, medido entre os centros.
- Ela atira assim que há um alvo e o intervalo já passou.
- A torre rápida fere só o alvo. A forte causa o dano inteiro a todos os inimigos a até 24 px do alvo no momento do impacto, mesmo fora do alcance da torre.

## Evolução das torres

Cada torre tem 3 níveis. Só o dano muda; o número do nível aparece no centro do círculo.

| Torre | Nível 1 | Nível 2 | Nível 3 | Custo por evolução |
|---|---|---|---|---|
| Rápida | 1 | 2 | 3 | 50 |
| Forte | 10 | 16 | 24 | 100 |

- No nível 3, o menu mostra "NIVEL MAXIMO".
- O dano vale o nível da torre no momento do impacto.
- As torres e seus níveis são removidos a cada fase.

Dano por segundo:

| Torre | Nível 1 | Nível 2 | Nível 3 |
|---|---|---|---|
| Rápida | 4 | 8 | 12 |
| Forte (por inimigo atingido) | 4 | 6,4 | 9,6 |

## Projéteis

- Perseguem o alvo em linha direta, a 240 px/s (4 px por quadro), e sempre acertam.
- Se o alvo morrer antes, o projétil desaparece.
- Há no máximo um projétil por torre.

## Inimigos

Sprites quadrados de 8×8 em duas cores.

| Inimigo | Vida | Velocidade | Recompensa |
|---|---|---|---|
| Fraco | ver Fases | 40 px/s | 5 |
| Resistente | ver Fases | 20 px/s | 15 |

## Ondas

| Onda | Fracos | Resistentes |
|---|---|---|
| 1 | 8 | 0 |
| 2 | 12 | 0 |
| 3 | 8 | 3 |
| 4 | 10 | 6 |
| 5 | 15 | 10 |
| 6 | 15 | 12 |
| 7 | 20 | 12 |
| 8 | 20 | 15 |
| 9 | 25 | 18 |
| 10 | 25 | 20 |

- Surge um inimigo por segundo, com os tipos intercalados nas ondas mistas.
- Há no máximo 12 inimigos vivos; o surgimento espera quando o limite é atingido.
- Inimigo que chega à base não rende dinheiro.

## HUD

- Linha de status: `LIFE: ♥♥♥♥♥  $0150  LEVEL 1-3`, com um coração por vida, o dinheiro e `fase-onda`. Entre ondas, mostra a próxima.
- O coração é arte própria de 8×8, rosa com brilho e sombra.
- Linha de baixo: menu de construção ou de evolução, quando aberto.

## Requisitos técnicos

- Quando houver mais de 8 sprites em uma linha, alternar a prioridade na OAM a cada quadro.
- Manter os valores de balanceamento desta página em um único arquivo de código: `include/balance.inc`.
- Sprites em uso: no máximo 12 inimigos, 10 projéteis e 4 do seletor. Torres, caminho, base e HUD são fundo.
- Limites do código: até 127 inimigos por onda, até 19 ondas (HUD) e vida de inimigo até 255.

## Balanceamento a validar

Os valores são iniciais e ainda precisam ser confirmados jogando:

- Evoluir rende pouco: por 100, uma torre forte nova soma 10 de dano e a evolução soma 6 ou 8. Na rápida, as duas opções somam o mesmo.
- As ondas 6 a 10 rendem bastante dinheiro, o que pode deixar o fim das fases fácil.
- As fases 5 e 6 combinam caminho curto e inimigos resistentes.

## Fora do escopo

Pontuação, venda de torres, salvamento, som e pausa.
