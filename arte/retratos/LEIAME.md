# Retratos: primeiro lote de referência

Seis retratos gerados pelo Matheus em 14/12/2026 com os prompts de `docs/guia-prompts-arte.md`. **Nenhum está aprovado.** Eles ficam aqui para comparar estilo, paleta e enquadramento enquanto o guia é ajustado. O registro de cada um está em `arte/registro.csv`.

- `originais/`: a imagem como o gerador entregou, em resolução cheia (864×1152), com o fundo verde. É dela que o jogo parte; nunca editar por cima.
- `previa_160px/`: simulação de como o retrato fica no jogo, ampliada 4× sem suavizar só para ver na tela. `_folha.png` junta as seis.

## Como a prévia foi feita

Não é o pipeline do jogo: é uma aproximação para ver o efeito antes de o shader existir. O fundo verde vira o escuro da fresta (#0D0705), a imagem é reduzida para 160 px de altura e cada pixel vai para o tom mais próximo dos 15 da paleta do guia, com dithering ordenado (Bayer 4×4). No jogo, a redução é do pipeline e a paleta com dithering é do shader (`docs/stack-tecnica.md`), com um canal reservado para o vermelho que esta simulação não tem.

## Medição contra a paleta do guia

Distância média de cada pixel da figura até o tom mais próximo da paleta (quanto menor, mais fiel) e a fração de vermelho de destaque (o guia pede menos de 1%).

| Retrato | Distância média | Pixels longe da paleta | Vermelho | Observação |
| --- | --- | --- | --- | --- |
| homem_chapeu | 8,3 | 0,8% | 0,08% | Ficha antiga, com cara de faroeste. Regerar com a ficha vitoriana. |
| moca_capuz_vermelho | 9,1 | 1,2% | 1,75% | Passa de 1% porque o capuz é o item vermelho dela; esperado. É o único vermelho que sobrevive na prévia. |
| velho_terno | 10,0 | 2,2% | 0,00% | |
| encapuzado | 8,9 | 1,4% | 0,02% | Saiu com os olhos brilhando, que pelo guia é variante de sinal, não o retrato-base. |
| coveira | 11,3 | 2,1% | 0,15% | A mais distante da paleta, ainda assim perto. |
| medico_peste | 9,0 | 0,9% | 0,00% | |

## O que o lote mostrou

- **A paleta está certa em todos:** a distância média fica entre 8 e 11, e a prévia sai com cara de prancha.
- **Nenhum corta na cintura:** todos vão até a borda de baixo, entre a coxa e o joelho, mesmo os gerados com o `the frame cuts at the waist` do guia. Ou o corte fica com o pipeline (todos têm 864×1152 e começam no mesmo ponto, entre y=52 e y=88), ou o prompt precisa de outra formulação.
- **O gerador põe um lenço vermelho em quase todos,** mesmo sem a ficha pedir (velho, encapuzado, coveira, médico). Na prévia ele some no marrom; com o canal reservado de vermelho do shader, ele vai aparecer. Se não for desejado, vale `no red clothing` nas fichas sem item vermelho.

# Segundo lote (card #36)

Oito retratos gerados pelo Leonardo em 14/12/2026 no Gemini, com os prompts do guia, **sem as pranchas anexadas** (elas não estão no repo, card #35). Os dois personagens são o homem de chapéu, já com a ficha vitoriana, e a moça de capuz vermelho. Cada um tem duas versões de estilo, a pintada e a pixel art (a troca descrita em "Como validar um lote"), e cada versão tem uma variante de olhos fechados, feita por edição na mesma conversa. **Nenhum está aprovado.** O prompt completo de cada imagem está em `arte/registro.csv`.

- `originais/<personagem>_<pintado|pixel>[_olhos_fechados].jpg`: como o Gemini entregou, 1728×2304, com o fundo verde.
- `previa_160px/`: mesmo nome em `.png`. `_folha_lote36.png` junta os oito, na ordem homem (pintado, pintado de olhos fechados, pixel, pixel de olhos fechados) e depois a moça na mesma ordem.

## Medição

O método é o da prévia acima, com três diferenças:
- o verde é recortado na resolução cheia, antes de reduzir. Recortar depois deixava borda verde misturada à figura;
- conta como vermelho o pixel cujo tom mais próximo é um dos dois vermelhos acesos da paleta (os de sombra, do card #40, não contam);
- conta como "longe" o pixel a mais de 32 de distância do tom mais próximo.

Por isso o primeiro lote foi medido de novo do mesmo jeito: compare os lotes por esta tabela, não pela de cima.

| Retrato | Distância média | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| homem_chapeu_pintado | 9,7 | 0,1% | 0,00% |
| homem_chapeu_pintado_olhos_fechados | 9,3 | 0,2% | 0,00% |
| homem_chapeu_pixel | 10,0 | 0,1% | 0,03% |
| homem_chapeu_pixel_olhos_fechados | 9,6 | 0,1% | 0,04% |
| moca_capuz_vermelho_pintado | 9,5 | 1,1% | 0,38% |
| moca_capuz_vermelho_pintado_olhos_fechados | 9,3 | 1,2% | 0,36% |
| moca_capuz_vermelho_pixel | 10,6 | 1,3% | 3,53% |
| moca_capuz_vermelho_pixel_olhos_fechados | 10,6 | 1,4% | 3,37% |
| *1º lote, remedido:* homem_chapeu / moca_capuz_vermelho / velho_terno | 7,3 / 8,2 / 8,8 | 0,0 / 0,7 / 1,3% | 0,01 / 0,51 / 0,00% |
| *1º lote, remedido:* encapuzado / coveira / medico_peste | 7,4 / 9,9 / 8,1 | 0,2 / 0,9 / 0,0% | 0,00% nos três |

## O que o segundo lote mostrou

- **A paleta continua certa**, entre 9,3 e 10,6. Fica um pouco acima do primeiro lote (7,3 a 9,9). Pode ser a falta das pranchas; dá para conferir quando elas entrarem no repo.
- **Pintado × pixel art:** a versão pintada fica mais perto da paleta nos dois personagens e segura o vermelho. No pixel art, o capuz da moça vai a 3,5% de vermelho, contra 0,4% no pintado. Na folha de 160 px as duas versões ficam quase iguais, e o pixel art não ganha nitidez visível. O guia já propõe a pintada; este lote não dá motivo para trocar. A decisão é dos dois.
- **O corte na cintura falhou de novo:** os oito vão até o alto da coxa, com o cinto entre 60% e 80% da altura (medido a olho). Os oito começam no mesmo ponto, com o topo da cabeça perto de 6% da altura (também a olho). Junto com o primeiro lote, são dois lotes sem obedecer ao corte, então o corte deve ficar com o pipeline (card #41), não com o prompt.
- **Olhos fechados:** a edição manteve pose, roupa e enquadramento, mas mexeu um pouco na imagem toda: o PSNR entre o retrato aberto e o fechado fica entre 35 e 38 dB. Para o piscar (card #44), use da variante só a região dos olhos, por cima do retrato-base. Trocar a imagem inteira faria o resto do retrato tremer a cada piscada.
- **O homem de chapéu seguiu a ficha nova:** cartola, sem cara de faroeste. O rosto e a pose lembram os do primeiro lote, porque uma ficha quase igual faz o gerador desenhar a mesma pessoa.
