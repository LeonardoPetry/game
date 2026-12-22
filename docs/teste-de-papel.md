# A Carruagem — o teste de papel dos três mapas

22 de dez. de 2026 · Leonardo, com o Claude

## Status deste documento

Material do [card #166](https://trello.com/c/0To2DvZL): testar na mesa, antes de qualquer código, os três mapas de `docs/run.md` (seção 3).

**Tudo aqui é Proposta.** O `docs/run.md` só muda depois que o teste for jogado, com o que os dois decidirem. Os números das folhas só valem na mesa: não são os do jogo.

## 1. O que fazer

1. Imprimir `docs/teste-de-papel-folhas.html`: abrir no navegador e mandar imprimir em A4 deitado. São 8 páginas. A última, a anotação, precisa de 4 cópias.
2. Ler juntos a primeira página, que tem as regras.
3. Jogar quatro runs, trocando quem joga e quem narra. Nas duas últimas, quem joga não vê os mapas.
4. Escrever o resultado no card, com os mapas finais e o que mudou.

## 2. Os furos dos mapas, antes de jogar

Montar as folhas mostrou quatro problemas nos mapas como estão em `docs/run.md`. As folhas já usam a correção proposta.

| # | O furo | A correção que se testa |
| --- | --- | --- |
| 1 | **Três opções não cabem em duas janelas.** O segundo passo do mapa 2 oferece volta cedo, estrada calma ou cerco, e a bifurcação tem dois lados. A volta cedo também aparece antes de haver motivo para voltar: só se passou por uma parada | Duas bifurcações seguidas: primeiro **calma ou cerco**, depois **roda-gigante ou volta cedo**. A pergunta "volto ou arrisco mais um ponto?" vem quando a luz e a distância já caíram |
| 2 | **O cerco traz de volta uma peça que ninguém perdeu.** Na expedição 2, a única peça que existe é a última página, e ela nunca se perde. O ramo perigoso não teria prêmio | O prêmio do cerco é **gente**: duas pessoas batem e só uma entra, com pouco tempo para perguntar |
| 3 | **A run pode ficar sem saída.** Quem volta sem a corda e escolhe a estrada calma na expedição 3 chega ao teatro sem as três peças, e o teatro não abre | Sem a corda, a expedição 3 **não tem bifurcação**: a carruagem vai direto pela estrada escura, onde a corda está. O preço de voltar cedo é perder essa escolha |
| 4 | **Na expedição 3 não há o que escolher.** Quem tem a corda não ganha nada na escura. Quem não tem é obrigado a ir por ela | Na escura há sempre **alguém para levar**. Mais gente dentro é mais uma chance contra o Apresentador, e o preço é chegar com ele mais perto |

## 3. A conta de mesa

**A pergunta:** com as regras das folhas, algum lado ganha sempre?

**Como:** um programa jogou 6.000 runs em cada combinação de caminhos, três vezes, e a tabela compara os dois lados com o resto das escolhas igual. A diferença é em pontos na chance de ganhar a run; até 3 pontos é ruído. O programa não ficou no repo. Quem "jogou" foi uma estratégia fixa, que faz duas perguntas por pessoa, recusa quem mostra algo estranho e olha pela fresta sempre que pode. Uma pessoa joga diferente.

| Bifurcação | Quanto o primeiro lado ganha ou perde do segundo |
| --- | --- |
| 1: Achados ou Gente | de −16 a +25 |
| 2, primeira: Achados ou Gente | de −25 a +16 |
| 2, segunda: Calma ou Cerco | de −15 a +11 |
| 2, terceira: Roda-gigante ou Volta cedo | de −10 a +12 |
| 3: Calma ou Escura | de 0 a +3 |

**Resposta:** nas quatro primeiras, nenhum lado ganha sempre. O melhor depende do que veio antes:

- Variar vale mais que repetir: quem pega achados numa expedição ganha mais com gente na outra.
- A volta cedo compensa quando o Apresentador está perto (distância de 4 ou menos, de 5 a 10 pontos). Longe, compensa ir à roda-gigante.
- Na última, os dois lados quase empatam. A conta não diz se a escolha tem graça: é para olhar no teste.

**O que a conta ensinou sobre o jogo**, e vale levar aos cards:

- **O dobro da distância na expedição 2 pode ser folga demais** (#157). Com as mesmas regras e começando em 18, o dobro da 3, a volta cedo perde em todos os caminhos, e o cerco ganha em todos. As folhas começam em 12.
- **O cerco como puro ganho de gente é forte demais** (#176). Na primeira versão das folhas, ele ganhava sempre, por mais de 10 pontos. Precisa cobrar algo na saída.
- **O impostor dentro precisa custar algo contra o Apresentador** (#157). Se ele também pode ser levado no lugar do jogador, pôr qualquer um para dentro vira a melhor jogada. Nas folhas, ele apaga a lanterna na estrada, como já faz no jogo, e o escuro aproxima o Apresentador.

## 4. Quando passa

O card pede que a pessoa escolha por algo que viu ou ouviu, e não no chute, e que nenhum lado ganhe sempre. Nas quatro runs, isso vira:

| Critério | Passa se |
| --- | --- |
| Não é chute | No máximo 2 escolhas marcadas **C** nas quatro runs, que somam até 20 |
| As janelas bastam | Nas duas runs sem mapa, mais da metade das escolhas é **J** |
| Nenhum lado ganha sempre | Em cada bifurcação, os dois lados foram escolhidos pelo menos uma vez, ou quem jogou sabe dizer quando escolheria o outro |

**O limite do teste:** os dois já conhecem os mapas. Ele mostra se a escolha existe, não se um jogador novo a entende. Quem responde isso é o playtest da run inteira (#183).

**Se um critério falhar,** muda-se só aquela bifurcação e se joga de novo só aquela expedição.

## 5. O que decidir depois de jogar

- As quatro correções da seção 2 ficam?
- O ícone que mente ajudou a olhar pela janela ou só irritou?
- Quais pistas foram lidas sem dúvida? Elas viram a lista de imagens do #169 e de sons do #182.
