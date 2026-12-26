# Modelos do Blender (card #117)

Os modelos 3D da cabine são feitos por script no Blender, sem abrir a janela dele. O script é a fonte de cada modelo: fica no git, é revisado como código e gera a mesma geometria a cada execução (o que é sorteado, como a largura das tábuas, sai de uma seed fixa). Os vértices saem iguais, mas o arquivo não: o Blender muda a ordem dos triângulos de uma execução para outra (conferido em 19/12). Por isso, gerar de novo sem mudar o script ainda muda o `.glb` no git; faça commit só dos modelos que você mudou.

| Script | Gera | Origem do modelo (onde a cena o põe) |
| --- | --- | --- |
| `lantern.py` | `lantern.glb` | o meio da chama, onde fica o `LanternFlame`; o meio da barra da alça fica 0,1763 m acima dela (o script imprime `GRIP`), onde a cena põe o `LanternGrip` |
| `bench.py` | `bench.glb` | o chão, no meio da pegada do banco |
| `cabin.py` | `walls.glb`, `door.glb`, `hatch.glb` | o meio do chão, entre as janelas (a cabine cresce daí para o fundo, até z 3,8); a dobradiça da porta (`DoorHinge`); o meio da escotilha (`Hatch`) |
| `periscope.py` | `periscope.glb` | o meio da flange, no teto; o eixo da ocular fica 0,44 m abaixo, na altura do `PeriscopeSpot`, virado para +Z (card #124) |
| `furniture.py` | `furniture.glb` | o meio do chão, entre as janelas, como `walls.glb` (card #128; ver "A mobília") |
| `exterior.py` | `exterior.glb`, em `assets/graphics/carriage/` | o mesmo ponto, com a parede da porta atrás da porta da cabine (card #128; ver "A carruagem por fora") |
| `hand.py` | `hand.glb` e `hand_albedo.png`, em `assets/graphics/player/` | o meio da barra da alça da lanterna, dentro do punho (card #120; ver "A mão que segura a lanterna") |
| `open_hand.py` | `open_hand.glb` e `open_hand_albedo.png`, em `assets/graphics/player/` | o meio da mão (card #121; ver "A mão que alcança a porta") |
| `lamplighter.py` | `lamplighter.glb`, `lamplighter_albedo.png` e `lamplighter_eyes_closed.png` (a mesma pintura com as pálpebras fechadas, para piscar), em `assets/graphics/visitors/` | o chão, embaixo do quadril; a pose sentada vai no `.glb` como a animação `sit` (card #126). A forma e a pintura saem das três imagens de `arte/visitantes/originais/`: é a exceção à regra das cores da paleta, e o shader do jogo leva a pintura aos tons. Roda à parte do `build.sh`, porque só muda quando as imagens mudam: `"$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/lamplighter.py` |
| `women.py` | `bride.glb` e `mother.glb`, cada um com o seu `_albedo.png` e o seu `_eyes_closed.png`, em `assets/graphics/visitors/` | como o `lamplighter.py`, de quem usa as peles, o esqueleto e a exportação (card #135): o vestido, o cabelo preso e o que cada uma traz (o véu jogado para trás, as flores e o buquê; o xale e a boneca, pintada a partir do retrato da porta). Também roda à parte do `build.sh`, com o mesmo comando. Quem mudar o `lamplighter.py` gera os sete visitantes (a coveira pelo `tripo_body.py`) e o Apresentador; quem mudar o `women.py` gera também a moça do capuz, a coveira e, se for `crown` ou `ellipse`, o menino e, no caso de `ellipse`, o Apresentador |
| `boy.py` | `masked_boy.glb`, `masked_boy_albedo.png` e `masked_boy_eyes_closed.png`, em `assets/graphics/visitors/` | como o `lamplighter.py` e o `women.py`, de quem usa as peças (card #148): o menino, menor que os outros, com a máscara de borda própria, o cachecol e as mãos nas bordas do casaco, como na porta. Mede em pixels das imagens dele, e não nas unidades do acendedor. Também roda à parte do `build.sh`, com o mesmo comando |
| `courier.py` | `courier.glb`, `courier_albedo.png` e `courier_eyes_closed.png`, em `assets/graphics/visitors/` | como o `women.py`, de quem usa a cabeça, o tronco e a saia (card #192): a moça do capuz, com o capuz aberto em volta do rosto, o xale, o casaco curto e a bolsa no colo, debaixo das duas mãos. A bolsa é pintada a partir do retrato da porta e fica do lado dele: do pescoço para baixo, a imagem da frente é espelhada. Também roda à parte do `build.sh`, com o mesmo comando |
| `tripo_body.py` | `gravedigger.glb`, `gravedigger_albedo.png` e `gravedigger_eyes_closed.png`, em `assets/graphics/visitors/` | como o `lamplighter.py`, de quem usa o esqueleto, a pose sentada e a exportação (card #213): a coveira, a partir do modelo que o Matheus gerou no Tripo Pro (`arte/visitantes/originais/coveira_tripo.glb`). O script reduz a malha, prende cada ponto aos ossos por regra, repinta as costas com a imagem `coveira_costas.jpg`, porque o Tripo as inventou, e pinta as pálpebras. As medidas no topo valem só para este modelo. A pintura tem 1024 × 1280: a faixa de baixo é da pá. Também roda à parte do `build.sh`, com o mesmo comando |
| `gravedigger.py` | nada sozinho | a pá da coveira e a pose dos braços dela, que o `tripo_body.py` usa. A pá tem um osso só dela, `leant`, que o `Crowd` recolhe quando a figura está de pé (card #198) |
| `ticket_seller.py` | `ticket_seller.glb`, `ticket_seller_albedo.png` e `ticket_seller_eyes_closed.png`, em `assets/graphics/visitors/` | como o `lamplighter.py`, de quem usa o corpo e o casaco (card #193): o velho de terno, feito só da imagem de frente. O perfil é o do acendedor, e a pintura das costas sai da própria frente. Também roda à parte do `build.sh`, com o mesmo comando |
| `ringmaster.py` | `ringmaster.glb` e `ringmaster_albedo.png`, em `assets/graphics/visitors/` | como o `boy.py`, com as mesmas peças (cards #159 e #161): o Apresentador, com cerca de 2,35 m, em pé e sem animação, porque quem o move é o jogo, osso por osso (`game/carriage/ringmaster_figure.gd`). O pescoço, os braços e as pernas são mais compridos que nas imagens. Também roda à parte do `build.sh`, com o mesmo comando |

O `camp.py` gera os 28 modelos do acampamento do refúgio (card #97), em `assets/graphics/refuge/`; ver "O acampamento do refúgio".

`common.py` tem o que os scripts dividem: a paleta, os materiais, as caixas em coordenadas do jogo e a exportação.

## Como gerar

O Blender (5.3 ou mais novo) não está no PATH. No PC do Leonardo, pelo Git Bash, na raiz do repo:

```bash
BLENDER="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" bash tools/blender/build.sh
```

Os `.glb` vão para `assets/graphics/cabin/`, e o `exterior.glb`, para `assets/graphics/carriage/` (no Git LFS). Para gerar um só, ou em outra pasta para comparar:

```bash
"$BLENDER" --background --factory-startup --python tools/blender/bench.py -- /c/temp/modelos
```

Depois de gerar, o Godot reimporta os `.glb` ao abrir o projeto (ou com `--import`). Rode `tests/game/test_cabin_models.gd`: ele confere que o relevo não fecha o vão da porta nem as janelas, que o pano da janela desce sem atravessar o marco, que o banco não entra na parede, que a porta gira na dobradiça, que a lanterna não faz sombra na própria luz, que o periscópio fica na altura dos olhos de quem o usa e acima dos de quem passa por baixo, e que as superfícies chegam ao modelo com o tom da paleta, os pixels do tamanho dos do piso e o veio no comprimento da peça.

## Regras

- **Cores só da paleta.** Cada material pede um tom pelo hexadecimal, e `common.py` confere o tom na tabela "Paleta medida nas pranchas" de `docs/guia-prompts-arte.md`, pelo mesmo leitor do pipeline de arte. Um tom fora da paleta para o script com erro.
- **Superfície por cima do tom (card #123, Proposta, à espera do OK do Matheus; substitui o "Sem textura" do #117).** Um material pode pedir uma superfície (`surface="wood"`, `"iron"`, `"leather"` ou `"brass"`): uma textura sem cor que só clareia e escurece o tom dele, então cada tábua mantém a cor que tem. A textura mostra só o material: tábua, fresta, prego e ferragem são relevo.
  - **De onde vem:** `python tools/art_pipeline surface <original> assets/graphics/cabin/surface_<nome>.png` (ver `tools/art_pipeline/LEIAME.md`). Os originais estão em `arte/cabine/originais/`.
  - **Como chega ao modelo:** o `.glb` leva o tom e as UVs, sem imagem, e o nome do material diz a superfície (`wood__frame`). O `game/carriage/cabin_model_import.gd`, posto como `import_script` no `.import` dos modelos, põe a textura na importação. Um modelo novo com superfície precisa dessa linha no `.import`.
  - **O pixel é do tamanho dos do piso e do teto** (128 px a cada 2 m), e **o veio segue o lado mais comprido de cada peça** (`lay_surface`). Uma peça partida em pedaços curtos teria o veio atravessado.
  - **Ficam sem superfície** os pregos, os rebites, os botões e as tachas, que têm cerca de um pixel, as peças miúdas do periscópio (até dois pixels), o fundo preto atrás das tábuas e a lanterna.
- **Coordenadas do jogo.** `common.G(x, y, z)` recebe um ponto do Godot (Y para cima) e devolve o do Blender (Z para cima). A exportação para glTF desfaz a troca, e o modelo cai onde a cena espera.
- **Sem chama nem luz na lanterna.** A chama e a luz são do jogo (card #57: a chama mostra o óleo, e só ela tem a marca de vermelho). A cena desliga a sombra das peças da lanterna, senão o vidro e a cúpula prenderiam a luz.
- **A colisão é da cena.** Os modelos são só imagem; as caixas de colisão continuam em `Walls` e `Furniture`, no `game/carriage/carriage.tscn`.

## A carruagem por fora (card #128, Proposta)

`exterior.py` constrói a carruagem inteira em volta da cabine, no lugar do modelo do card #118, que só tratava uma malha do Tripo. Segue o teste que o Matheus mandou em 21/12, mas nada vem da malha dele. Vale o mesmo das outras regras, com três pontos próprios:

- **Peças separadas.** As seis rodas têm a origem no eixo, e a porta e a escotilha, na dobradiça, para o jogo poder girá-las. `door` e `panes` (o que fecha as janelas) servem para quando não há cabine dentro. A tampa da escotilha (`hatch`) é a de fora, em cima da que a cabine tem no teto.
- **Tem vermelho:** só o vidro da lanterna (`lantern_glass`), que o `game/carriage/carriage_exterior.gd` marca com `WorldView.mark_accent`. Em volta da cabine, a lanterna de fora sai de cena: a única chama ali é a que mostra o óleo.
- **O vão das janelas é medido.** O posto da janela olha para fora na diagonal, e uma moldura ou raiz no lugar errado esconde um achado. Rode `tests/game/test_window_framing.gd` depois de mexer perto delas.

As raízes são a parte cara: são fundidas numa massa só e reduzidas a 15 mil triângulos. Rode também `tests/game/test_carriage_exterior.gd`: ele confere que nada entra na cabine, que as rodas tocam o chão do palco e giram no eixo, que os tons são da paleta e que o periscópio e a corda não veem o casco.

## A mobília (card #128, Proposta)

`furniture.py` faz o que a cabine maior tem depois das janelas: beliche, prateleira, fogareiro, bancada, baú, barril, caixotes, tapete e o que pende. O que balança é peça à parte, com o nome começando por `sway_` e a origem no gancho; o `game/carriage/hanging_things.gd` a balança. O que muda de lugar precisa mudar também nas caixas de `Cabin/Furniture`, no `carriage.tscn`: é nelas que o jogador esbarra e é por elas que a lanterna na mão se afasta.

## A mão que segura a lanterna (card #120, Proposta)

`hand.py` é a exceção às regras acima, e por isso é **Proposta**: não constrói o modelo, lê o punho que o Matheus gerou no Tripo (`arte/mao/originais/luva_fechada_tripo.glb`), porque a mão feita por script saiu tosca. Ele espelha a mão direita do Tripo para virar a esquerda, põe o canal do punho na barra da alça, reduz a malha, e repinta a textura com os tons de base da paleta. Sem braço: a manga que o script acrescentava não encaixava na luva, e o punho flutua até alguém modelar um braço. As medidas e a licença estão em `arte/mao/LEIAME.md`.

A alça da lanterna (`lantern.py`) é mais larga que o punho, para os dedos fecharem em volta da barra sem tocar as laterais. A argola que ela tinha antes era mais estreita que a mão.

Ele fica fora do `build.sh`, e a textura sai num arquivo à parte. Para gerar, na raiz do repo:

```bash
"$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/hand.py
```

Rode `tests/game/test_lantern_fist.gd`: ele confere que o punho segura a lanterna pela alça onde o jogador a segura, que ela pende reta do punho para onde a cabeça virar, sem o punho girar olhando para cima, que ninguém segura a que o jogador não carrega, que o punho e a chama ficam na vista na porta e andando, que o punho não esconde o visitante na porta nem toca o batente da janela, que não faz sombra e que a textura não perde os tons. O `test_window_framing.gd` confere que ele não esconde os achados da janela.

## A mão que alcança a porta (card #121, Proposta)

`open_hand.py` faz o mesmo com a luva aberta (`arte/mao/originais/luva_aberta_tripo.glb`), a mão direita que sobe na porta no lugar da mão pintada do #83. Ela já veio do Tripo na pose certa (mão direita, dorso para o jogador, dedos para cima e para a frente), então o script só a põe em escala, reduz e repinta. Também não tem braço: a borda de baixo da tela corta o punho da luva. A posição e o giro são da cena (`ReachingHand`, nos olhos do jogador). O material `open_glove.tres` é mais escuro e mais lustroso que o do punho, escolhido pelo Matheus em 21/12 numa comparação de capturas: com o do punho, a luva ficava quase cor de pele perto da lanterna. Ele tem mais dois ajustes: um brilho próprio fraco (`emission`), porque com a lanterna apagada a luva caía inteira no tom mais escuro da paleta, e o `z_clip_scale`, que a desenha mais perto dos olhos do que ela está, porque quem chegava à porta com o corpo encostado nela via a mão cortada pela madeira. Para gerar, na raiz do repo:

```bash
"$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/open_hand.py
```

Rode `tests/game/test_reaching_hand.gd`: ele confere que a mão só aparece na porta, que sobe e desce pela borda de baixo sem sumir à vista, que a borda corta o punho, que ela não esconde o visitante nem é cortada pela porta, nem com o corpo encostado nela, que não faz sombra e que a textura não perde os tons. O `tests/render/render_test_reaching_hand.gd` confere que ela se lê com a lanterna apagada e que não fica clara demais ao lado dela erguida.

## O acampamento do refúgio (card #97, Proposta)

`camp.py` faz as peças do acampamento: a fogueira com o tripé, os troncos, a cerca, a carroça quebrada, barris, caixotes, sacos, a barraca do comerciante, os postes de lampião, as bandeirolas, o varal, as árvores mortas, a escada da carruagem e a Feira ao longe. A referência são as camadas pintadas do refúgio (`assets/graphics/stage/feira/near.png` e `middle.png`). Ele segue as regras acima, com três diferenças:

- **Quatro superfícies a mais** (`bark`, `stone`, `cloth`, `straw`), em `assets/graphics/refuge/`. Elas vêm de ruído, e não de uma imagem gerada: `python tools/blender/camp_surfaces.py`.
- **Sombra de contato nos vértices.** Cada canto guarda quanto céu ele vê (`occlude`), e o Godot multiplica isso pelo tom.
- **O vermelho é peça à parte**, com o nome começando em `red_`. O modelo sai em tom de base, e a cena (`game/refuge/camp.gd`) dá o vermelho e a marca de destaque.

Ele fica fora do `build.sh`. Para gerar tudo, ou só as peças cujo nome vier depois do `--`:

```bash
"$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/camp.py
"$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/camp.py -- cart fence
```

Um modelo novo precisa do `import_script` no `.import`, como os da cabine. Rode `tests/game/test_camp_scene.gd`.

## A estrada e as paradas em 3D (card #184)

As paradas da Feira usam o kit do `camp.py` e as regras do acampamento, e também ficam fora do `build.sh`:

| Script | Gera |
| --- | --- |
| `stops.py` | `ferris_wheel`, `booth`, `wagon`, `wagon_lit` e `banner_pole`, em `assets/graphics/stop/models/` |
| `carousel.py` | `carousel.glb`: a estrutura do `stops.py` com o cavalo que o Matheus gerou no Tripo |
| `theater.py` | `mask_theater.glb`, `lost_mask.glb` e o achado `mask.glb`, com a máscara do Tripo |
| `finds.py` | os outros achados, em `assets/graphics/finds/` |

O `tripo.py` tem o que os dois modelos do Tripo dividem. Eles são exceção à regra da paleta, como as mãos: têm textura própria (`tripo_*.png`), que a cena liga à malha pelo nome (`game/stop/stop_model.gd`).

```bash
for script in stops finds carousel theater; do "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/$script.py; done
```

Onde cada peça, luz e achado fica é dado da parada (`StopDef.model` e `StopFindDef.model_at`), não do modelo. Rode `tests/game/test_road_in_3d.gd` e veja o resultado com `tools/captura/estrada.gd`. O Apresentador, visto da porta, sai em `tools/captura/perseguicao.gd`.

## Fora de propósito

- Piso e teto, que seguem como caixas com a arte do card #76.
- No periscópio, três dos quatro botões da referência (`arte/cabine/referencia/periscopio.jpg`), que teriam cerca de um pixel, e o tubo comprido dela: a cabine só tem 0,48 m entre o teto e a base da ocular.
- Texturas com desenho próprio (tábua, prego, ferragem) sobre o relevo, e a face de fora da porta.
- Mãos por script: saíram toscas, e vieram do Tripo (ver acima).
- O Blender no gate: os testes leem os `.glb` já gerados, e nem todo PC tem o Blender.
