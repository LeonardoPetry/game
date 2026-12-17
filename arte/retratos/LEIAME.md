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

# Terceiro lote: os visitantes da porta (card #80)

Os quatro visitantes de `docs/visitantes.md`: a mãe, o acendedor, a noiva e o menino da máscara. O Matheus os gerou em 17/12/2026 no Gemini, com as duas pranchas anexadas e as fichas do doc como estavam no commit `b2b65b3`. A mãe e o acendedor foram gerados de novo, com prompts novos, depois da prévia na fresta (ver "Na fresta do jogo"). A noiva e o menino precisaram de edição na mesma conversa, e o que cada erro ensinou virou "Antes de entregar um prompt" em `docs/guia-prompts-arte.md`. O Leonardo escolheu os quatro em 17/12, e eles entraram no jogo no card #79 (`assets/graphics/portraits/`: `mother`, `lamplighter`, `bride` e `masked_boy`). O prompt completo e as edições de cada imagem estão em `arte/registro.csv`.

- `originais/<visitante>.jpg` e `<visitante>_olhos_fechados.(jpg|png)`: o par que vale para o jogo, 864×1152, com o fundo verde.
- `originais/noiva_lote1*.jpg` e `menino_lote1*.jpg`: o 1º lote dos dois, guardado porque é a fonte das montagens.
- `previa_160px/`: mesmo nome em `.png`, só dos oito finais. `_folha_lote80.png` junta os oito, na ordem mãe, acendedor, noiva e menino, cada um aberto e fechado.

A prévia segue o método do primeiro lote, com o recorte do verde em resolução cheia do segundo lote (`chroma.key_green` do pipeline, antes de reduzir). A medição é a do segundo lote, feita com `python tools/art_pipeline report portrait`.

| Retrato | Distância média | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| mae / mae_olhos_fechados | 16,2 / 16,2 | 9,2 / 9,4% | 0,05 / 0,03% |
| acendedor / acendedor_olhos_fechados | 9,1 / 8,9 | 1,5 / 1,5% | 0,07% nos dois |
| noiva / noiva_olhos_fechados | 17,2 / 17,2 | 7,6 / 7,6% | 0,00% nos dois |
| menino / menino_olhos_fechados | 14,4 / 14,3 | 4,9 / 4,8% | 0,01% nos dois |
| *1º lote:* noiva_lote1 / menino_lote1 | 22,8 / 14,1 | 14,8 / 4,4% | 0,00 / 0,02% |

## O que o terceiro lote mostrou

- **As edições do Gemini mexem pouco.** O menino ganhou borda e cordão na máscara, mas pedir para escurecer a noiva duas vezes levou de 22,8 a 17,3 na primeira edição e só a 17,2 na segunda. Na 1ª versão da mãe, a edição da boneca (rachadura e um olho faltando) não mudou a imagem. Mudar a pose numa edição, ao contrário, funcionou: a boneca subiu do peito para o ombro.
- **O que fica longe da paleta na noiva são brilhos espalhados** (renda, luvas, rosto pálido), não uma área grande. O shader leva esses pixels ao tom pergaminho. Ela foi aceita assim.
- **O vermelho escuro some na medida e na prévia.** O sorriso da máscara é vermelho de sombra, que a medida não conta e a prévia, sem eles, leva para o marrom. No jogo, o shader tem os dois vermelhos de sombra (card #40). A chama do acendedor e a fita da boneca aparecem como vermelho aceso.
- **Duas variantes de olhos fechados são montagem, não geração.** Na noiva e no menino, a região dos olhos da variante do 1º lote foi colada sobre a imagem editada, que não mudou o rosto. Funciona porque o piscar só usa a caixa dos olhos (`game/door/portrait.gdshader`). O método está no `registro.csv`.
- **Olhos no pipeline:** `art_pipeline portrait` acha os olhos da mãe, da noiva e do menino (na mãe: `eye_rect = Rect2i(53, 40, 23, 4)`, `eye_points = PackedVector2Array(55.1, 40.8, 73.2, 41.1)`). No acendedor, a detecção falhava nas duas versões ("a caixa não tem dois lados"): o brilho da íris de um olho apagava o outro. Depois do card #81, ela acha os dois olhos: `eye_rect = Rect2i(57, 42, 17, 4)`, `eye_points = PackedVector2Array(58.3, 43.1, 71.7, 43.5)`.
- **O corte na cintura falhou de novo,** como nos dois lotes anteriores: os oito vão até a coxa, e o corte fica com o pipeline.

## Na fresta do jogo

A prévia de 160 px acima é uma aproximação: não tem o shader final, a lanterna nem a fresta. Para ver os quatro como o jogador os vê, eles entraram **temporariamente** no catálogo, com a arte passada pelo `art_pipeline portrait`, e foram capturados com `python tools/art_pipeline prancha`. Os arquivos temporários foram apagados depois; a integração de verdade fica com o card #79. Todas as capturas ficam em `previa_jogo/`, no ângulo do jogo (26°), em escala 1: `<visitante>_fresta26_base.png` (fresta aberta), `_brilho.png` (lanterna erguida) e `_relampago.png`.

Quantos pixels da tela de 480×270 cada sinal muda a 26°, pela prancha:

| Visitante | Figura | Respiração | Piscar | Brilho do olho | Sombra no relâmpago |
| --- | --- | --- | --- | --- | --- |
| mae (3ª versão) | 753 | 485 | 10 | 5 | 39 |
| acendedor (2ª versão) | 668 | 435 | 6 | 6 | 14 |
| noiva | 765 | 508 | 7 | 4 | **3** |
| menino | 715 | 524 | 10 | 5 | 20 |

- **A mãe foi gerada de novo, duas vezes.** A 1ª versão tinha o rosto deslocado para a direita (olhos de −2 a +18 px do centro, contra mais ou menos −12 a +12 px nos outros) e, como a fresta mostra só a metade esquerda do retrato, piscar e brilho davam 0 px de 10° a 50°. Espelhar resolveu os olhos, mas não a boneca: no colo, na altura do peito, ela fica abaixo do que a fresta mostra. A 2ª versão (prompt novo, rosto no centro, boneca sob o queixo) trouxe a boneca macabra que a 1ª não tinha, mas ela continuava no peito. Uma edição na mesma conversa a subiu para o ombro, do lado esquerdo da imagem, com a bochecha encostada na da mãe. A 26°, a fresta mostra agora o olho da mãe e metade do rosto da boneca; a 35°, o olho vazio e a rachadura. A manta clara deixa 9,2% da figura longe da paleta, uma área grande. Foi aceita assim, porque na fresta o shader a leva ao tom pergaminho e escurecê-la pode apagar a boneca.
- **O acendedor foi gerado de novo.** Na 1ª versão, o piscar mudava só 2 px: os olhos eram pequenos e ficavam escuros sob a aba do boné e a fuligem, e piscar demais é justamente a mania dele. O prompt novo tira o boné, limpa a área dos olhos, pede olhos foscos bem abertos e o rosto no centro. Com isso, o piscar foi a 6 px e o brilho a 6 px. A sombra no relâmpago caiu de 53 para 14 px, mas ele não depende desse sinal.
- **A sombra no relâmpago da noiva quase não aparece** (3 px). A figura clara se confunde com o clarão.
- O menino segue o padrão dos retratos de teste do card #77 (piscar de 6 a 9 px).
