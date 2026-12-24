# Pipeline de arte (card #41)

Leva uma imagem gerada por IA (em `arte/`) até o tamanho que o jogo usa. Faz três coisas: recorta o fundo verde #00FF00, encaixa a imagem no molde do tipo de asset e reduz para a resolução do jogo. Também mede cada imagem contra a paleta do guia, no mesmo formato das tabelas dos `arte/*/LEIAME.md`. E gera as texturas da paleta (LUT) que o shader do jogo lê (card #39).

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

## LUT da paleta (card #39)

```
python tools/art_pipeline lut
```

Lê a tabela "Paleta medida nas pranchas" de `docs/guia-prompts-arte.md` e grava as duas texturas que o shader final (#40) usa, em `assets/graphics/palette/`:

| Arquivo | Tamanho | O que tem |
| --- | --- | --- |
| `palette.png` | 13×1 | Os tons de base, do mais escuro ao mais claro |
| `palette_accent.png` | 4×1 | Os quatro vermelhos de destaque (dois de sombra, dois acesos), do mais escuro ao mais claro |

Trocar um tom é mudar o guia e rodar o comando de novo. O shader não muda. Se o guia mudar e os PNGs não forem gerados de novo, o `test_lut.py` falha e diz o comando.

- **O vermelho fica numa textura à parte.** Ele só pode aparecer na camada marcada como destaque (`docs/arquitetura.md`, seção 9). Numa tira única, um pixel qualquer viraria vermelho só porque o vermelho era o tom mais próximo dele.
- **A ordem é do escuro ao claro** (pela luminância), para o pontilhado poder misturar dois tons vizinhos.
- **O import do Godot fica sem perdas, sem mipmaps e com `detect_3d/compress_to=0`.** Sem esta última opção, o Godot passa a textura para a compressão VRAM sozinho quando ela aparece num material 3D, e a compressão muda os tons. O `tests/game/test_palette_lut.gd` confere que a textura importada tem os mesmos tons do PNG.

## Superfície dos modelos da cabine (card #123)

```
python tools/art_pipeline surface <original> <saida.png> [--contraste 0.35]
```

Transforma a imagem de um material (madeira, ferro, couro, latão, sem tábua nem prego pintado) na textura que os modelos do Blender usam por cima do tom da paleta. Os quatro do jogo, da raiz do repo:

```
python tools/art_pipeline surface arte/cabine/originais/cabine_madeira_lisa.jpg assets/graphics/cabin/surface_wood.png
python tools/art_pipeline surface arte/cabine/originais/cabine_ferro.jpg assets/graphics/cabin/surface_iron.png
python tools/art_pipeline surface arte/cabine/originais/cabine_couro_liso.jpg assets/graphics/cabin/surface_leather.png --contraste 0.1
python tools/art_pipeline surface arte/cabine/originais/cabine_latao.jpg assets/graphics/cabin/surface_brass.png
```

- **Sai sem cor.** A cor é do modelo; uma textura colorida tiraria cada tom da paleta. O laranja da ferrugem se perde.
- **A média é sempre a mesma** (`MEAN`, em luz linear), e o modelo divide o tom por ela: em média, a peça fica tão clara quanto era chapada. Mudar `MEAN` pede gerar as texturas e os modelos de novo; o `tests/game/test_cabin_models.gd` falha se os dois não baterem.
- **As bordas se encontram e a luz é nivelada:** o ferro veio com emenda e um clarão num canto, que apareceriam repetidos.
- **O couro usa contraste menor:** acima disso, com a lanterna apagada, o relevo do capitonê some e as manchas do couro leem como sujeira (Leonardo, 21/12).

## Retrato da porta (card #44)

```
python tools/art_pipeline portrait <original> <olhos_fechados> <saida>
```

Exemplo: `python tools/art_pipeline portrait arte/retratos/originais/mae.jpg arte/retratos/originais/mae_olhos_fechados.jpg assets/graphics/portraits/mother`.

O comando grava três imagens com o mesmo tamanho, e imprime as duas linhas que vão no `PortraitDef` do retrato (os dos visitantes do jogo ficam em `content/regions/feira/portrait_*.tres`; os dos visitantes de teste, em `tests/fixtures/`):

| Arquivo | O que tem |
| --- | --- |
| `<saida>.png` | O retrato-base, no molde `portrait` |
| `<saida>_eyes_closed.png` | A variante de olhos fechados, cortada com o mesmo quadro do retrato-base |
| `<saida>_normal.png` | O relevo para a luz da lanterna (normal map, verde para cima, como o Godot lê) |
| `eye_rect = Rect2i(...)` | A caixa onde os olhos fecham, em pixels do retrato |
| `eye_points = PackedVector2Array(...)` | O meio de cada olho, onde o brilho aparece quando o olho reflete a lanterna |

- **A variante é cortada com o quadro do retrato-base.** A edição que fecha os olhos mexe um pouco na figura toda (PSNR de 35 a 38 dB no lote #36). Com quadro próprio, uma figura um pixel mais baixa sairia em outra escala, e os olhos cairiam em outro lugar. O jogo põe só a caixa dos olhos da variante por cima do retrato-base, então as duas imagens precisam coincidir. Onde só a base tem figura, a variante fica com o pixel da base.
- **O relevo sai do brilho da imagem** (decidido pelo Matheus em 16/12, no lugar do Laigter à mão). É o que o Laigter faz por padrão, roda com o resto do pipeline e tem teste, e retrato novo não pede nenhum passo manual. O que é claro conta como alto, e o contorno fica de frente: medido contra o fundo vazio, ele brilharia como um chanfro em volta da figura toda.
- **Os olhos são o que muda muito numa mancha, no alto da figura.** A edição deixa pixels soltos que mudam muito (um fio de cabelo, um ponto no chapéu), então só conta pixel com pelo menos dois vizinhos que também mudaram, e só nos 40% de cima. Depois, só fica o miolo, o que muda pelo menos metade do maior pico, de novo limpo dos pixels soltos. Essa segunda limpeza apara o olho, mas não apaga um olho inteiro: um olho pequeno ao lado de outro com brilho forte na íris fica com dois ou três pixels de miolo em linha, e volta o trecho inteiro dele (card #81, o acendedor). Só volta um trecho de pelo menos 3 pixels e nas linhas dos olhos que a limpeza manteve: um fio de cabelo acima deles perde o miolo do mesmo jeito. A caixa impressa é um ponto de partida: o `PortraitDef` guarda a que vale, que pode ser ajustada à mão.
- **Os dois olhos se separam pela maior faixa de colunas vazias entre eles**, de pelo menos 3 px (os retratos de teste têm 11 e 12), e não pelo meio da caixa: com um olho meio coberto, o meio cai dentro do outro. Sem essa faixa, o comando não imprime `eye_points` e pede para marcar à mão.

## Chão do palco (card #119)

```
python tools/art_pipeline ground     <original> <saida.png>
python tools/art_pipeline ground-end <pintura.png> [--altura 7]
```

- `ground` transforma uma imagem quadrada de terra vista de cima no ladrilho de 256×256 que o palco repete. Ele sai em cinza, com média fixa (`EARTH_MEAN` em `game/stage/stage.gd`) e contraste reforçado, porque a cor é do shader. Avisa e sai com 1 quando a emenda passa de 3.
- `ground-end` mede a terra na ponta direita da pintura de uma parada e imprime `ground_color` e `earth_height` do `StopDef`. `--altura` é o `height` da camada.

## Folha do mapa (card #137)

`python tools/art_pipeline/map_sheet.py` faz as quatro imagens da folha do mapa a partir de `arte/mapas/originais/mapa_feira.jpg`. O que é cada uma está em `arte/mapas/LEIAME.md`. As posições dos lugares na folha (`content/regions/feira/map_node_*.tres`) seguem o recorte do script (`CROP` e `SIZE`): mudar o recorte pede conferir as duas.

## Prancha da fresta (card #71)

Mostra o visitante pela fresta da porta em vários ângulos, no jogo de verdade e com o shader final, e mede quantos pixels da tela cada sinal do retrato muda em cada ângulo: respiração, piscar, brilho do olho sob a lanterna e sombra do relâmpago. Serve para conferir o que o jogador vê sempre que mudar um retrato, a cabine, a lanterna ou o ângulo da porta.

```
GODOT="<caminho do Godot>" python tools/art_pipeline prancha
```

- O comando abre uma janela do Godot por uns 20 segundos, porque sem janela o Godot não renderiza. Ele usa o mesmo `GODOT` do `tools/test.sh`; `--godot <exe>` também serve.
- Gera `build/prancha-fresta/index.html`, que abre direto no navegador. `build/` fica fora do git.
- A janela abre em 1440×810 (o jogo em 3×). O pontilhado do shader muda com a escala, então numa tela menor os números saem um pouco diferentes. A página diz a escala usada; só compare pranchas da mesma escala.
- `--angulos 10,20,26,30` escolhe os graus. O ângulo do jogo (`GAP_ANGLE`) entra sempre, marcado como "hoje".
- `--visitantes visitor.mother` escolhe quem aparece. Sem ele, entram todos os visitantes do catálogo que têm retrato.
- `--so-pagina` refaz só a página, a partir da última captura.

A captura fica em `prancha_fresta.gd`, que roda pelo caminho completo porque o Godot ignora `tools/`. Os testes cobrem só a montagem da página (`test_prancha.py`). A captura precisa de janela e fica fora do gate.

## Tipos e moldes

Os tamanhos ficam em `moldes.toml` e são **Proposta**: nenhum documento os fixava. Trocar um número ali não mexe no código.

| Tipo | Recorta o verde | Molde |
| --- | --- | --- |
| `scenery` | sim | altura do mundo (270 px) |
| `sky` | não | altura do mundo (270 px) |
| `portrait` | sim | tira a margem vazia, corta na cintura e reduz para 160 px de altura |
| `item` | sim | corta a borda vazia e centraliza em 96×96 |
| `find` | sim | achado pintado numa parada, na densidade da pintura (38,6 px por metro): corta a borda vazia e centraliza em 16×16, ou no lado que a imagem tiver em `[kinds.find.box_overrides]` (card #110) |
| `icon` | sim | corta a borda vazia e centraliza em 32×32 |
| `map` | não | cabe em 480×270, centralizado |
| `texture` | não | textura que se repete no interior 3D: a imagem inteira, 128 px de altura, sem cortar borda (card #76) |
| `door` | não | a porta da cabine, peça única: 192 px de altura (card #76) |
| `decal` | sim | decalque projetado nas paredes da cabine: corta a borda vazia e centraliza em 128×128 (card #76) |
| `hand` | sim | a mão pintada do jogador na porta, fora do jogo desde o card #121: corta a borda vazia e reduz para 120 px de altura, com o braço na borda de baixo (card #83) |
| `plaque` | sim | a tábua das placas da interface: corta a borda vazia e reduz para 24 px de altura, para o jogo esticar pelas bordas (card #83) |
| `pointer` | sim | a mãozinha ☞ que marca a placa escolhida: corta a borda vazia e centraliza em 20×12 (card #83) |

Ficam de fora, de propósito, os outros tipos do guia: criatura e carta de enxerto. Nenhum deles tem tamanho decidido, e as cartas de enxerto estão fora do protótipo (`docs/prototipo.md`). Quando um deles for usado, ele ganha um molde aqui; até lá, o pipeline recusa o tipo com uma mensagem.

**Corte na cintura:** o prompt não conseguiu o corte em dois lotes (#65, pergunta 2), então o pipeline corta. Antes, a margem vazia em volta da figura sai, para que o verde a mais que o gerador deixou não mude o tamanho da figura. O padrão é uma fração da altura da figura, contada a partir do topo da cabeça (`waist = 0.70`). Quando o cinto de uma imagem cair longe do padrão, ela ganha um valor próprio em `[waist_overrides]`, pelo nome do arquivo sem extensão. Um corte mais baixo encolhe a figura ao lado das outras; `[height_overrides]` dá a esse retrato uma altura maior, para compensar (a coveira, card #198).

## Escolhas que parecem erro

- **Um original com fundo transparente mantém a transparência.** Um PNG exportado sem fundo não tem verde para recortar, e sem isso o fundo viraria um quadro preto opaco.

- **O recorte é por proporção de verde, não por distância até #00FF00.** O gerador suaviza a borda, e o contorno entre a figura e o fundo vira um verde escuro e sujo. Nenhum tom da paleta tem mais verde que vermelho e azul, então tudo o que for claramente mais verde é fundo, e todo pixel que sobra com mais verde que vermelho e azul perde esse excesso (despill: o verde desce até o maior dos outros dois).
- **A borda da figura perde 1 pixel na resolução original** (`erode_px`). Sem isso, sobra um contorno verde nas partes finas, como os raios da roda-gigante.
- **A transparência é só 0 ou 255.** O jogo amplia com `Nearest`, e uma borda meio transparente apareceria como um halo claro em volta de cada figura.
- **A redução é por média de área (BOX), não Lanczos.** O Lanczos cria um halo de cor na borda recortada, com tons que não estão nem na figura nem na paleta.

## Conferência

Rodado nas 12 imagens do lote #36, o `report` fica a no máximo 0,4 dos números publicados em `arte/cenarios/feira/LEIAME.md` e `arte/itens/LEIAME.md`.

Os testes ficam ao lado do código (`test_*.py`) e rodam no `tools/test.sh`.

## Olhos fechados pintados (cards #193 e #194)

```
python tools/art_pipeline/lids.py <retrato> <saida.png> x0,y0,x1,y1[,glass] x0,y0,x1,y1[,glass]
```

Faz a variante de olhos fechados sem gerar outra imagem: pinta uma pálpebra, com a cor da maçã do rosto e a linha dos cílios, sobre cada caixa dada em pixels do original. Com `glass`, o risco claro da lente fica na frente. Os dois do jogo, da raiz do repo:

```
python tools/art_pipeline/lids.py arte/retratos/originais/coveira.webp arte/retratos/originais/coveira_olhos_fechados.png 382,198,416,216 448,198,483,216
python tools/art_pipeline/lids.py arte/retratos/originais/velho_terno.webp arte/retratos/originais/velho_terno_olhos_fechados.png 374,215,408,233,glass 454,215,488,233
```
