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
