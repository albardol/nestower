# nestower — decisões de balanceamento

Registro de 23/12/2026: o que foi decidido sobre preço, ondas e evolução, e o motivo. As regras do jogo estão em [`design.md`](design.md) e os valores em vigor, em [`../game.config`](../game.config).

## Problema

Só com o arqueiro dava para vencer sem perder vida, e evoluí-la ao nível 3 logo no começo dava vantagem. Só bombarda ou só balista perdia nas ondas 1 e 2.

## Preço e dinheiro

| Item | Antes | Agora |
|---|---|---|
| Dinheiro inicial | 150 | 225 |
| Preço da bombarda | 100 | 75 |
| Preço da balista | 125 | 100 |
| Preço do arqueiro e do orbe de gelo | 50 e 75 | sem mudança |
| Recompensas: esqueleto, morcego, slime, cavaleiro, dragão | 10, 8, 2, 25, 200 | 6, 5, 1, 16, 130 |
| Venda | não existia | 50% do total pago (`start.sell_percent`) |

## Evolução

- **Cada evolução custa 100% do preço da torre.** Mantido depois de comparar 50%, 75%, 100% e 150%: mais barato só facilita o jogo, e a 150% evoluir cedo quase deixa de funcionar.
- A vantagem de evoluir cedo foi corrigida pelo dano, não pelo preço: cada evolução do arqueiro agora soma metade do que soma construir outra.
- A evolução continua necessária no fim, porque há só 10 espaços.

| Torre | Dano antes | Dano agora | Intervalo antes → agora |
|---|---|---|---|
| Arqueiro | 10 / 20 / 30 | 8 / 12 / 16 | 0,15 s |
| Bombarda | 100 / 160 / 240 | 180 / 300 / 450 | 2,5 s → 2 s |
| Balista | 300 / 450 / 600 | 400 / 700 / 1000 | 3 s → 2 s |
| Orbe de gelo (duração da lentidão) | 2 / 3 / 4 s | sem mudança | 1 s |

- **Alcance da balista:** 40 → 50 px (+25%). As demais continuam em 40 px. A dificuldade das fases não foi recalibrada depois disso.
- **Alcance cresce 4 px por evolução.** 1 px quase não muda o resultado (+3% de caminho coberto). Com 4 px, a simulação ficou de 5% a 7% mais fácil, construir continua rendendo mais que evoluir cedo e o arqueiro sozinho continua sem vencer. As fases não foram recalibradas.

## Ondas e fases

- **Cada fase tem um roteiro de ondas próprio** (26/12/2026). Antes, as fases 2 a 24 usavam a mesma lista. A preocupação era a variedade entre as ondas, não só a dificuldade. A campanha passou a ter 236 ondas, de 7 a 12 por fase, e 8.069 inimigos.
- **O dragão aparece só nas fases 6, 12, 18 e 24**, na última onda.
- O dragão passou de 3000 para 5000 de vida.
- **São 24 fases**, e a 24ª é a última. Eram 25: em 26/12/2026 a `spiral` saiu, e as demais mantiveram a ordem e a vida. Os mapas novos vão de `long-climb` a `goblet`.
- **A dificuldade cresce aos poucos.** A vida de cada fase foi recalibrada como uma fração do máximo que a simulação vence sem perder vida naquele mapa e roteiro: de 25% na fase 1 a 55% na última. O simulador é outro, reescrito a partir do código, e por isso os números não se comparam com os anteriores (51% a 82%). Ele não foi conferido no emulador e varia cerca de 10% entre execuções.
- **Vida dos inimigos 10% menor em todas as fases** (26/12/2026), arredondada para múltiplos de 5, porque o jogo estava difícil. Falta confirmar jogando, no modo normal e no NIGHTMARE MODE. Os percentuais de folga acima são anteriores a essa redução.
- **As vidas continuam passando de uma fase para a outra.**
- **Derrotar o dragão devolve 1 vida perdida** (26/12/2026). Na simulação, um jogador pouco cuidadoso caiu de 7,1 para 5,8 derrotas na campanha e terminou com 3,1 vidas em vez de 1,8. Para quem joga bem e no NIGHTMARE MODE, quase não muda.
- **Senha em vez de salvamento**, guardando fase e vidas. Aparece só na abertura de cada fase.
- **Cada mapa tem um nome em inglês**, inspirado no formato do caminho, mostrado numa tela própria antes da fase. O nome vem do arquivo do mapa.

## Pontuação

- Inimigos mortos (10, 15, 5, 30 e 500) e 200 por vida ao fim de cada fase.
- Linha de status sem os textos "LIFE:" e "LEVEL", para caber.
- Repetir a fase devolve a pontuação da entrada, para não acumular perdendo de propósito.
- A senha continua com 4 letras e não guarda a pontuação.
- Recorde sem salvamento: sobrevive ao Reset e se perde ao desligar.

## Pausa

Start congela tudo, sem permitir construir: planejar sem pressa deixaria o jogo mais fácil.

## Velocidade 2x

Encurta a campanha. Dois passos da mesma simulação por quadro mantêm as regras e o balanceamento; dobrar as velocidades mudaria o resultado dos combates. A escolha é mantida entre fases para não ter de religar a cada uma.

## Música

Tocador próprio, convertido do texto do FamiStudio na compilação: dispensa o FamiStudio para compilar e basta para envelopes de volume e timbre fixo. Recurso fora disso faz o `make` falhar.

## Cheats

Vida infinita ficou de fora: tira o risco e o jogo perde a graça. MASTER BUILDERS vende como nível 1 porque, pelo nível 3, construir e vender dava lucro.

Com as ondas anteriores, o NIGHTMARE MODE foi conferido rodando a ROM em um simulador, com um jogador automático que procura a ordem de compras por tentativa e mutação. Venceu as fases de então; as mais apertadas foram a 16, a 22 e a 23, que pediram centenas de tentativas. O jogador automático repete a fase conhecendo os resultados anteriores, então prova que dá para vencer, não que é fácil. Em 26/12/2026 foi refeito com as ondas atuais, no simulador de regras (não na ROM): a fase 23 não era vencida com 210% de vida e passou para 200%; as fases 21, 22 e 24 custaram 1 vida cada.

## Alcance visível

Anel fixo de 12 pontos, só com um menu aberto, para não poluir a tela durante a partida.

## Como os números foram obtidos

Por uma simulação em Python das regras do jogo, com compras automáticas. Ela **não foi comparada com o jogo no emulador** e não está no repositório; os números indicam tendência.

Na simulação com as 6 primeiras fases, só o arqueiro perdia na onda 10, e uma boa mistura de torres ainda vencia.

Maior multiplicador de vida ainda vencido, por preço de evolução (1,0 = valores atuais; média das 6 primeiras fases, sem vendas):

| Preço da evolução | Evoluir cedo | Intercalar | Construir antes |
|---|---|---|---|
| 50% | 2,24 | 2,03 | 2,53 |
| 75% | 1,89 | 1,98 | 2,31 |
| 100% | 1,72 | 1,82 | 1,98 |
| 150% | 1,09 | 1,54 | 1,66 |

## Em aberto

- Confirmar tudo jogando, em especial os mapas novos, que foram gerados por programa.
- **Defesa:** por ser percentual, funciona só como vida extra e não favorece a balista contra o cavaleiro. Defesa em valor fixo foi sugerida, mas não simulada nem decidida.
- **Dificuldade:** pela simulação atual, a folga de vida é grande, sobretudo no começo. Se estiver fácil, subir o `life_percent` e testar.
- **Evolução do orbe de gelo:** é a que menos pesa no resultado.
