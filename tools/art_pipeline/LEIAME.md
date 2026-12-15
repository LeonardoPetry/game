# Pipeline de arte (card #41)

Leva uma imagem gerada por IA (em `arte/`) até o tamanho que o jogo usa. Faz três coisas: recorta o fundo verde #00FF00, encaixa a imagem no molde do tipo de asset e reduz para a resolução do jogo. Também mede cada imagem contra a paleta do guia, no mesmo formato das tabelas dos `arte/*/LEIAME.md`.

Não aplica paleta nem pontilhado. Isso é feito uma vez só, pelo shader do jogo (`docs/stack-tecnica.md`, decidido no card #31).

## Instalar

Python 3.12 ou mais novo (testado no 3.13), com os pacotes fixados. No 3.11, o `unittest` sai com 0 quando não acha nenhum teste, e o gate deixaria passar um arquivo de teste sumido.

```
python -m pip install -r tools/requirements.txt
```

## Usar

Da raiz do repo:

```
python tools/art_pipeline process <tipo> <original> <saida.png>
python tools/art_pipeline report  <tipo> <original> [<original> ...]
```

- `process` grava o PNG pronto para o jogo. O caminho de saída é sempre quem roda que escolhe: virar asset do jogo (`assets/graphics/`) é uma decisão dos dois, registrada na coluna `situacao` do `arte/registro.csv`.
- `report` faz o mesmo processamento em memória e imprime uma linha por imagem: distância média até o tom mais próximo da paleta, fração de pixels longe dela (a mais de 32), fração de vermelho e fração da imagem ocupada pela figura.

Exemplo, com as camadas do lote #36:

```
python tools/art_pipeline report scenery arte/cenarios/feira/originais/perto_*.jpg
```

## Tipos e moldes

Os tamanhos ficam em `moldes.toml` e são **Proposta**: nenhum documento os fixava. Trocar um número ali não mexe no código.

| Tipo | Recorta o verde | Molde |
| --- | --- | --- |
| `scenery` | sim | altura do mundo (270 px) |
| `sky` | não | altura do mundo (270 px) |
| `portrait` | sim | tira a margem vazia, corta na cintura e reduz para 160 px de altura |
| `item` | sim | corta a borda vazia e centraliza em 96×96 |
| `icon` | sim | corta a borda vazia e centraliza em 32×32 |
| `map` | não | cabe em 480×270, centralizado |

Ficam de fora, de propósito, os outros tipos do guia: criatura, mão do jogador, carta de enxerto e textura do interior 3D. Nenhum deles tem tamanho decidido, e as cartas de enxerto estão fora do protótipo (`docs/prototipo.md`). Quando um deles for usado, ele ganha um molde aqui; até lá, o pipeline recusa o tipo com uma mensagem.

**Corte na cintura:** o prompt não conseguiu o corte em dois lotes (#65, pergunta 2), então o pipeline corta. Antes, a margem vazia em volta da figura sai, para que o verde a mais que o gerador deixou não mude o tamanho da figura. O padrão é uma fração da altura da figura, contada a partir do topo da cabeça (`waist = 0.70`). Quando o cinto de uma imagem cair longe do padrão, ela ganha um valor próprio em `[waist_overrides]`, pelo nome do arquivo sem extensão.

## Escolhas que parecem erro

- **Um original com fundo transparente mantém a transparência.** Um PNG exportado sem fundo não tem verde para recortar, e sem isso o fundo viraria um quadro preto opaco.

- **O recorte é por proporção de verde, não por distância até #00FF00.** O gerador suaviza a borda, e o contorno entre a figura e o fundo vira um verde escuro e sujo. Nenhum tom da paleta tem mais verde que vermelho e azul, então tudo o que for claramente mais verde é fundo, e todo pixel que sobra com mais verde que vermelho e azul perde esse excesso (despill: o verde desce até o maior dos outros dois).
- **A borda da figura perde 1 pixel na resolução original** (`erode_px`). Sem isso, sobra um contorno verde nas partes finas, como os raios da roda-gigante.
- **A transparência é só 0 ou 255.** O jogo amplia com `Nearest`, e uma borda meio transparente apareceria como um halo claro em volta de cada figura.
- **A redução é por média de área (BOX), não Lanczos.** O Lanczos cria um halo de cor na borda recortada, com tons que não estão nem na figura nem na paleta.

## Conferência

Rodado nas 12 imagens do lote #36, o `report` fica a no máximo 0,4 dos números publicados em `arte/cenarios/feira/LEIAME.md` e `arte/itens/LEIAME.md`.

Os testes ficam ao lado do código (`test_*.py`) e rodam no `tools/test.sh`.
