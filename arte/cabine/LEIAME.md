# Cabine da carruagem (card #76)

A arte do interior da carruagem, que até aqui era a cabine em bloqueio do #42. O Leonardo gerou as sete imagens em 16/12/2026 no Gemini, com as pranchas 1 e 2 anexadas e os prompts montados pelo Claude a partir do guia: as texturas pela seção 5 de "Outros assets" (textura para o interior 3D), a lanterna e as raízes pelo estilo A com fundo verde. O prompt completo de cada uma está em `arte/registro.csv`.

- `originais/cabine_<peça>.jpg`: como o Gemini entregou (2048×2048; a porta em 1512×2688).
- `previa_jogo/`: quadros do jogo com a arte aplicada, já pelo shader final, os dois primeiros de antes do card #117 (ainda com as caixas e o sprite da lanterna). `porta_fresta_lanterna.png` é a vista de quem está sentado, com a fresta aberta, a lanterna erguida e a visitante de teste na fresta; `parede_raizes.png` mostra a parede esquerda com as raízes, perto da porta.
- `previa_jogo/textura_antes_depois.png` e `textura_antes_depois_apagada.png`: porta, banco, parede direita e escotilha antes (em cima) e depois (embaixo) das superfícies do card #123, com a lanterna acesa e apagada.
- No jogo, em `assets/graphics/cabin/`, pelos tipos `texture` e `decal` do pipeline (`tools/art_pipeline/moldes.toml`) e pelo comando `surface`.
- **Desde o card #117 (19/12), as paredes, a porta, o banco, a escotilha e a lanterna são modelos 3D** feitos por script no Blender (`tools/blender/`), em tons da paleta. As texturas da parede, do couro do banco e da lanterna saíram do jogo; os originais seguem aqui. A da porta saiu no card #124, com o periscópio.
- **Desde o card #124 (21/12), o periscópio também é um modelo** (`tools/blender/periscope.py`), no lugar das duas caixas do #42. Segue `referencia/periscopio.jpg`, gerada pelo Leonardo no Gemini só para a forma: ela não entra no jogo. `previa_jogo/periscopio_antes_depois.png` mostra antes (à esquerda) e depois, de pé, de perto e com a lanterna apagada.
- **Desde o card #123 (21/12, Proposta), esses modelos usam superfícies**: `cabine_madeira_lisa.jpg`, `cabine_ferro.jpg` e `cabine_couro_liso.jpg`, geradas pelo Leonardo só com o material, viram texturas sem cor por cima do tom de cada peça (`python tools/art_pipeline surface`). As antigas não serviam: trazem tábuas, frestas e pregos pintados, que cairiam no meio das tábuas modeladas.

| Peça | Arquivo no jogo | Onde está na cabine |
| --- | --- | --- |
| madeira lisa | `surface_wood.png` | paredes, molduras, folha da porta, escotilha e madeira do banco; uma repetição a cada 2 m |
| ferro | `surface_iron.png` | ferragens da porta, da escotilha e do periscópio |
| couro liso | `surface_leather.png` | assento e encosto do banco; pegas e borda da ocular do periscópio |
| latão | `surface_brass.png` | tubo e ocular do periscópio |
| parede | (fora do jogo desde o #117) | as paredes são o modelo `walls.glb` |
| piso | `floor.png` | chão; uma repetição a cada 2 m |
| teto | `ceiling.png` | teto; uma repetição a cada 2 m |
| couro do banco | (fora do jogo desde o #117) | o banco é o modelo `bench.glb`, com o capitonê em volume |
| porta | (fora do jogo desde o #124) | a folha da porta é o modelo `door.glb` desde o #117 |
| lanterna | (fora do jogo desde o #117) | a lanterna é o modelo `lantern.glb`; erguida, fica à esquerda da linha da fresta |
| raízes | `roots.png` | decalque na parede esquerda, perto da porta (**Proposta**) |
| pano da janela | `window_cloth.png` | o pano remendado da janela direita, enrolado acima do vão e solto por cima dele (card #98); o rolo e a folha usam a mesma textura, uma repetição a cada 0,65 m |

## Medição

Mesmo método dos outros `arte/*/LEIAME.md` (`python tools/art_pipeline report <tipo> <original>`).

| Peça | Distância média | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| parede | 8,5 | 0,0% | 0,00% |
| piso | 6,8 | 0,0% | 0,00% |
| teto | 8,4 | 0,0% | 0,00% |
| couro do banco | 7,2 | 0,0% | 0,00% |
| porta | 6,8 | 0,0% | 0,00% |
| lanterna | 15,4 | 10,5% | 0,00% |
| lanterna v2 (fora do jogo) | 6,6 | 0,0% | 0,00% |
| raízes | 6,7 | 0,0% | 0,00% |
| pano da janela | 9,4 | 0,0% | 0,00% |
| madeira lisa | 7,0 | 0,0% | 0,00% |
| ferro | 10,6 | 0,0% | 0,00% |
| couro liso | 6,1 | 0,0% | 0,00% |
| latão | 9,8 | 0,0% | 0,00% |

As pranchas ficam entre 6,7 e 7,6 (`arte/referencia/LEIAME.md`). As texturas, a porta e as raízes caem nessa faixa ou perto dela, menos o ferro do #123 (10,6), que tem a ferrugem laranja, e o latão do #124 (9,8), que puxa para o verde; no jogo os dois entram sem cor.

## O que o lote mostrou

- **O Gemini entregou texturas que se repetem.** Medida a diferença entre a primeira e a última coluna (e linha) de cada uma, a emenda fica entre 1 e 3 vezes a variação normal entre pixels vizinhos. Reduzidas a 128 px e postas 2×2, nenhuma mostra a costura. A parede tem uma faixa de fuligem que se repete; por isso a escala dela é uma repetição por altura de parede, e a faixa aparece uma vez só.
- **A porta saiu sem janela, como o prompt pediu.** A porta não pode ter vidro: o jogador vê o visitante pela fresta, e uma janela entregaria quem está do lado de fora.
- **A lanterna está fora do tom.** O latão saiu amarelado e o vidro vazio saiu bege-claro; são os 10,5% longe da paleta. No jogo, pelo shader, ela ficava nos tons da paleta e lia como lanterna, então entrou assim (até o modelo do #117). **Proposta:** se os dois quiserem, gerar de novo pedindo `soot-blackened glass` e `dark tarnished brass`.
- **A segunda lanterna (card #84) está no tom, mas lê como apagada.** `cabine_lanterna_v2.jpg` fica em 6,6 de distância e 0,0% longe da paleta. Só que a lanterna do jogo está sempre acesa, e é o vidro claro da primeira que o shader mostra como luz. Com o vidro escuro sobra só a chama, uma mancha oval. Por isso o jogo seguiu com a primeira, até o modelo do #117.
- **Nenhuma imagem trouxe vermelho**, nem a fita que o Gemini amarrou nos itens do #36.
- **O pano da janela (card #98) veio de outro lote.** O Matheus o gerou em 18/12/2026, no mesmo Gemini e com as mesmas pranchas, pelo modelo de textura em peça única. Ficou mais longe da paleta que as outras peças (9,4), mas sem nenhum pixel longe dela e sem vermelho: é o pano mais claro que a madeira, e o shader o leva aos tons da paleta. Saiu com 1024 px de lado, que o pipeline reduz para 128.
- **As raízes são Proposta.** O quanto a carruagem viva aparece por dentro depende do card #17 ("o que é a carruagem viva"). O decalque está num nó só (`Roots` em `game/carriage/carriage.tscn`), que sai sem mexer no resto.
