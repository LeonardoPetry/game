# As mãos do jogador (cards #120 e #121)

## A mão que segura a lanterna (card #120)

A mão esquerda do jogador, de luva, fechada na alça da lanterna. Ela aparece sempre que o jogador segura a lanterna: carregando, erguida na porta e para fora da janela. Antes a lanterna flutuava na frente dos olhos, sem ninguém segurando. Por enquanto o punho flutua sozinho, sem braço: a manga que ia do punho até a borda da tela não encaixava na luva e ficou feia (Matheus, 21/12), e saiu até alguém modelar um braço.

Em 21/12/2026, o Matheus gerou no Gemini a imagem do punho fechado e, a partir dela, o modelo 3D no Tripo. Uma mão feita por script em `tools/blender/` saiu tosca, e a luva aberta que veio antes do Tripo precisava ter os dedos dobrados por script, o que os deixava com cara de salsicha.

- `referencia/punho_gemini.jpg`: o punho de luva sobre fundo verde, como o Gemini entregou.
- `originais/luva_fechada_tripo.glb`: o modelo como o Tripo entregou. É uma malha só, de 500.986 triângulos, com 1 unidade de altura e texturas de 4096 px. É uma mão direita, e o script a espelha.
- No jogo, em `assets/graphics/player/`: o modelo `hand.glb`, a textura `hand_albedo.png` e o material `glove.tres` (lê a textura com `Nearest`, sem mipmaps, como o piso da cabine). Os dois primeiros saem de `tools/blender/hand.py` (como gerar está em `tools/blender/LEIAME.md`). A cena é `game/carriage/carriage.tscn`, no nó `Fist`.

## A mão que alcança a porta (card #121)

A mão direita, de luva aberta, que sobe da borda de baixo quando o jogador vai até a porta. Ela tomou o lugar da mão pintada do #83 (`arte/interface/originais/mao_porta.webp`): ao lado do punho 3D, a pintada tinha outro traço e outra luz.

- `originais/luva_aberta_tripo.glb`: a luva como o Tripo entregou ao Matheus em 21/12/2026, antes do punho fechado. São 437.572 triângulos, com 1 unidade de altura e texturas de 4096 px. É uma mão direita na pose de alcançar, e fica como veio, sem espelhar nem girar.
- No jogo, em `assets/graphics/player/`: `open_hand.glb` (8.000 triângulos), `open_hand_albedo.png` (512 px) e o material `open_glove.tres`. Os dois primeiros saem de `tools/blender/open_hand.py`. A cena é `game/carriage/carriage.tscn`, no nó `ReachingHand`.
- Desde o card #137, a mesma luva segura o mapa, dos dois lados: a esquerda é o espelho dela. A pose é de `game/map/map_sheet.gd` (`GRIP` e `_hold`), medida nesta luva, e o `tests/game/test_map_sheet.gd` confere que nenhum dedo atravessa a folha.
- `SCALE`, no topo do script, vale só para este modelo: da dobra do pulso à ponta do dedo médio são cerca de 0,8 unidade, que viram 20 cm.

## Licença: a confirmar antes do merge

Vale para os dois modelos, o punho e a luva aberta.

A licença das saídas do plano gratuito do Tripo não foi confirmada (o que se sabe está em `arte/carruagem/LEIAME.md`), e `creditos/LEIAME.md` só aceita CC0, CC BY ou OFL. A carruagem por fora tinha a mesma pendência até ser refeita sem o Tripo (card #128). Se o plano gratuito não servir, o caminho é gerar de novo num plano pago e medir o modelo novo: o punho sai da mesma imagem (as medidas estão abaixo), e a luva aberta ainda não tem a imagem de origem registrada aqui.

## O que o tratamento faz no punho (#120)

| | Tripo | No jogo |
| --- | --- | --- |
| Triângulos | 500.986 | 8.076 |
| Tamanho | 1 unidade do punho da luva aos nós dos dedos | 10 cm de largura com o polegar, 18 cm da barra da alça ao fim do punho da luva |
| Textura de cor | 4096 px | 512 px, só os tons de base da paleta |

- **Os eixos da mão:** o comprimento é o eixo de maior espalhamento dos vértices, do punho da luva aos nós dos dedos. O lado da palma é para onde os dedos fechados olham, -Y no modelo do Tripo.
- **O canal do punho:** é o ponto por onde a barra da alça passa, entrando entre o polegar e o indicador e saindo embaixo do mindinho. Foi medido num corte pelo meio do punho: os dedos fecham um anel que vai dos nós (0,57 no comprimento), passa pelas juntas do meio (0,18 para o lado da palma) e chega às pontas encostadas na palma. A barra fica no meio desse anel, em `BAR`.
- **A posição no jogo:** a barra fica ao longo de X, com o polegar em +X. O dorso da mão fica para cima, e o punho da luva aponta para o jogador. A origem do modelo é o meio da barra, onde a cena põe o `LanternGrip` da lanterna.
- **A textura:** a do Tripo é repintada com os tons de base da paleta por `tools/art_pipeline/retexture.py`.

No jogo, a chama fica embaixo do punho, e a face de cima da mão só recebia a luz ambiente: a luva virava uma mancha preta. O material `glove.tres` liga a contraluz (`backlight`), e a luz da lanterna atravessa um pouco o couro.

## Para gerar o punho de novo a partir de outro modelo

As medidas no topo de `tools/blender/hand.py` (`BAR`, `THUMB` e `SCALE`) valem só para este modelo, e um modelo novo sai diferente. Antes de rodar o script sobre ele:

- refaça o corte pelo meio do punho e ache o anel dos dedos;
- confira para que lado ficam a palma e o polegar;
- confira numa prévia que a barra da alça entra no punho e que as laterais da alça descem por fora da mão.
