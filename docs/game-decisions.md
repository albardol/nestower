# nestower — decisões de balanceamento

Registro de 23/12/2026: o que foi decidido sobre preço, ondas e evolução, e o motivo. As regras do jogo estão em [`design.md`](design.md) e os valores em vigor, em [`../game.config`](../game.config).

## Problema

Só com metralhadora dava para vencer sem perder vida, e evoluí-la ao nível 3 logo no começo dava vantagem. Só canhão ou só atiradora perdia nas ondas 1 e 2.

## Preço e dinheiro

| Item | Antes | Agora |
|---|---|---|
| Dinheiro inicial | 150 | 225 |
| Preço do canhão | 100 | 75 |
| Preço da atiradora | 125 | 100 |
| Preço da metralhadora e da congeladora | 50 e 75 | sem mudança |
| Recompensas: soldado, drone, enxame, blindado, chefe | 10, 8, 2, 25, 200 | 6, 5, 1, 16, 130 |
| Venda | não existia | 50% do total pago (`start.sell_percent`) |

## Evolução

- **Cada evolução custa 100% do preço da torre.** Mantido depois de comparar 50%, 75%, 100% e 150%: mais barato só facilita o jogo, e a 150% evoluir cedo quase deixa de funcionar.
- A vantagem de evoluir cedo foi corrigida pelo dano, não pelo preço: cada evolução da metralhadora agora soma metade do que soma construir outra.
- A evolução continua necessária no fim, porque há só 10 espaços.

| Torre | Dano antes | Dano agora | Intervalo antes → agora |
|---|---|---|---|
| Metralhadora | 10 / 20 / 30 | 8 / 12 / 16 | 0,15 s |
| Canhão | 100 / 160 / 240 | 180 / 300 / 450 | 2,5 s → 2 s |
| Atiradora | 300 / 450 / 600 | 400 / 700 / 1000 | 3 s → 2 s |
| Congeladora (duração da lentidão) | 2 / 3 / 4 s | sem mudança | 1 s |

- **Alcance da atiradora:** 40 → 50 px (+25%). As demais continuam em 40 px. A dificuldade das fases não foi recalibrada depois disso.
- **Alcance cresce 4 px por evolução.** 1 px quase não muda o resultado (+3% de caminho coberto). Com 4 px, a simulação ficou de 5% a 7% mais fácil, construir continua rendendo mais que evoluir cedo e a metralhadora sozinha continua sem vencer. As fases não foram recalibradas.

## Ondas e fases

- As quantidades de inimigos crescem a partir da onda 4, até +30% da onda 7 em diante. O chefe passou de 3000 para 5000 de vida.
- A fase 1 mantém a própria ordem de ondas. As fases 2 a 25 usam a mesma lista.
- **São 25 fases**, e a 25ª é a última. Os 19 mapas novos são `long-climb` a `goblet`.
- **A dificuldade cresce aos poucos.** A vida de cada fase foi calibrada como uma fração do máximo que a simulação vence naquele mapa: de 51% na fase 1 a 82% na 25. Em todas, ao menos uma ordem de compras vence sem perder vida. A tabela de fases está em [`design.md`](design.md).
- **As 10 ondas foram mantidas**, apesar da duração total.
- **As vidas continuam passando de uma fase para a outra.**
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

Encurta as 25 fases. Dois passos da mesma simulação por quadro mantêm as regras e o balanceamento; dobrar as velocidades mudaria o resultado dos combates. A escolha é mantida entre fases para não ter de religar a cada uma.

## Música

Tocador próprio, convertido do texto do FamiStudio na compilação: dispensa o FamiStudio para compilar e basta para envelopes de volume e timbre fixo. Recurso fora disso faz o `make` falhar.

## Cheats

Vida infinita ficou de fora: tira o risco e o jogo perde a graça. MASTER BUILDERS vende como nível 1 porque, pelo nível 3, construir e vender dava lucro.

O NIGHTMARE MODE foi conferido rodando a ROM em um simulador, com um jogador automático que procura a ordem de compras por tentativa e mutação. Venceu as 25 fases; as mais apertadas foram a 16, a 23 e a 24, que pediram centenas de tentativas. O jogador automático repete a fase conhecendo os resultados anteriores, então prova que dá para vencer, não que é fácil.

## Alcance visível

Anel fixo de 12 pontos, só com um menu aberto, para não poluir a tela durante a partida.

## Como os números foram obtidos

Por uma simulação em Python das regras do jogo, com compras automáticas. Ela **não foi comparada com o jogo no emulador** e não está no repositório; os números indicam tendência.

Na simulação com as 6 primeiras fases, só metralhadora perdia na onda 10, e uma boa mistura de torres ainda vencia.

Maior multiplicador de vida ainda vencido, por preço de evolução (1,0 = valores atuais; média das 6 primeiras fases, sem vendas):

| Preço da evolução | Evoluir cedo | Intercalar | Construir antes |
|---|---|---|---|
| 50% | 2,24 | 2,03 | 2,53 |
| 75% | 1,89 | 1,98 | 2,31 |
| 100% | 1,72 | 1,82 | 1,98 |
| 150% | 1,09 | 1,54 | 1,66 |

## Em aberto

- Confirmar tudo jogando, em especial os mapas novos, que foram gerados por programa.
- **Defesa:** por ser percentual, funciona só como vida extra e não favorece a atiradora contra o blindado. Defesa em valor fixo foi sugerida, mas não simulada nem decidida.
- **Dificuldade:** nas primeiras fases, a melhor estratégia simulada vence com quase o dobro de vida; na 25, a folga é de cerca de 20%. Se estiver fácil, subir o `life_percent` e testar.
- **Evolução da congeladora:** é a que menos pesa no resultado.
