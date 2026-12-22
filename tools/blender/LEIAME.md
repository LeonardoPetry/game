# Modelos do Blender (card #117)

Os modelos 3D da cabine são feitos por script no Blender, sem abrir a janela dele. O script é a fonte de cada modelo: fica no git, é revisado como código e gera a mesma geometria a cada execução (o que é sorteado, como a largura das tábuas, sai de uma seed fixa). Os vértices saem iguais, mas o arquivo não: o Blender muda a ordem dos triângulos de uma execução para outra (conferido em 19/12). Por isso, gerar de novo sem mudar o script ainda muda o `.glb` no git; faça commit só dos modelos que você mudou.

| Script | Gera | Origem do modelo (onde a cena o põe) |
| --- | --- | --- |
| `lantern.py` | `lantern.glb` | o meio da chama, onde fica o `LanternFlame`; o meio da barra da alça fica 0,1763 m acima dela (o script imprime `GRIP`), onde a cena põe o `LanternGrip` |
| `bench.py` | `bench.glb` | o chão, no meio da pegada do banco |
| `cabin.py` | `walls.glb`, `door.glb`, `hatch.glb` | o centro do chão da cabine; a dobradiça da porta (`DoorHinge`); o meio da escotilha (`Hatch`) |
| `periscope.py` | `periscope.glb` | o meio da flange, no teto; o eixo da ocular fica 0,44 m abaixo, na altura do `PeriscopeSpot`, virado para +Z (card #124) |
| `exterior.py` | `exterior.glb` e `exterior_albedo.png`, em `assets/graphics/carriage/` | o centro do chão da cabine, com a parede da porta na porta da cabine (card #118; ver "A carruagem por fora") |
| `hand.py` | `hand.glb` e `hand_albedo.png`, em `assets/graphics/player/` | o meio da barra da alça da lanterna, dentro do punho (card #120; ver "A mão que segura a lanterna") |
| `open_hand.py` | `open_hand.glb` e `open_hand_albedo.png`, em `assets/graphics/player/` | o meio da mão (card #121; ver "A mão que alcança a porta") |

`common.py` tem o que os scripts dividem: a paleta, os materiais, as caixas em coordenadas do jogo e a exportação.

## Como gerar

O Blender (5.3 ou mais novo) não está no PATH. No PC do Leonardo, pelo Git Bash, na raiz do repo:

```bash
BLENDER="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" bash tools/blender/build.sh
```

Os `.glb` vão para `assets/graphics/cabin/` (no Git LFS). Para gerar um só, ou em outra pasta para comparar:

```bash
"$BLENDER" --background --factory-startup --python tools/blender/bench.py -- /c/temp/modelos
```

Depois de gerar, o Godot reimporta os `.glb` ao abrir o projeto (ou com `--import`). Rode `tests/game/test_cabin_models.gd`: ele confere que o relevo não fecha o vão da porta nem as janelas, que o pano da janela desce sem atravessar o marco, que o banco não entra na parede, que a porta gira na dobradiça, que a lanterna não faz sombra na própria luz, que o periscópio fica na altura dos olhos de quem o usa e acima dos de quem passa por baixo, e que as superfícies chegam ao modelo com o tom da paleta, os pixels do tamanho dos do piso e o veio no comprimento da peça.

## Regras

- **Cores só da paleta.** Cada material pede um tom pelo hexadecimal, e `common.py` confere o tom na tabela "Paleta medida nas pranchas" de `docs/guia-prompts-arte.md`, pelo mesmo leitor do pipeline de arte. Um tom fora da paleta para o script com erro.
- **Superfície por cima do tom (card #123, Proposta, à espera do OK do Matheus; substitui o "Sem textura" do #117).** Um material pode pedir uma superfície (`surface="wood"`, `"iron"`, `"leather"` ou `"brass"`): uma textura sem cor que só clareia e escurece o tom dele, então cada tábua mantém a cor que tem. A textura mostra só o material: tábua, fresta, prego e ferragem são relevo.
  - **De onde vem:** `python tools/art_pipeline surface <original> assets/graphics/cabin/surface_<nome>.png` (ver `tools/art_pipeline/LEIAME.md`). Os originais estão em `arte/cabine/originais/`.
  - **Como chega ao modelo:** o `.glb` leva o tom e as UVs, sem imagem, e o nome do material diz a superfície (`wood__frame`). O `game/carriage/cabin_model_import.gd`, posto como `import_script` no `.import` dos cinco modelos, põe a textura na importação. Um modelo novo com superfície precisa dessa linha no `.import`.
  - **O pixel é do tamanho dos do piso e do teto** (128 px a cada 2 m), e **o veio segue o lado mais comprido de cada peça** (`lay_surface`). Uma peça partida em pedaços curtos teria o veio atravessado.
  - **Ficam sem superfície** os pregos, os rebites, os botões e as tachas, que têm cerca de um pixel, as peças miúdas do periscópio (até dois pixels), o fundo preto atrás das tábuas e a lanterna.
- **Coordenadas do jogo.** `common.G(x, y, z)` recebe um ponto do Godot (Y para cima) e devolve o do Blender (Z para cima). A exportação para glTF desfaz a troca, e o modelo cai onde a cena espera.
- **Sem chama nem luz na lanterna.** A chama e a luz são do jogo (card #57: a chama mostra o óleo, e só ela tem a marca de vermelho). A cena desliga a sombra das peças da lanterna, senão o vidro e a cúpula prenderiam a luz.
- **A colisão é da cena.** Os modelos são só imagem; as caixas de colisão continuam em `Walls`, no `game/carriage/carriage.tscn`.

## A carruagem por fora (card #118, Proposta)

`exterior.py` é a exceção às regras acima, e por isso é **Proposta** até o Leonardo concordar. Ele não constrói o modelo: lê a malha que o Tripo gerou (`arte/carruagem/originais/carruagem_tripo.glb`), porque a carruagem com raízes sai tosca por script. Depois alarga, gira, reduz e repinta essa malha. Por isso:

- **O script não é a fonte da forma.** A fonte é o modelo do Tripo, e as medidas no topo do script valem só para ele (`arte/carruagem/LEIAME.md`).
- **Tem textura**, e ela é repintada só com os tons de base da paleta (`tools/art_pipeline/retexture.py`): as falhas cinza do Tripo pegam a cor da madeira em volta. Um tom chapado por material apagaria a madeira, as raízes e o couro que a textura desenha.
- **Tem vermelho:** só o vidro da lanterna, como peça própria (`lantern_glass`), que a cena `game/carriage/carriage_exterior.tscn` marca com `WorldView.mark_accent`. A luz é da cena, como na cabine.

Ele fica fora do `build.sh`: leva cerca de um minuto, e o `.glb` muda a cada execução. Para gerar, na raiz do repo:

```bash
"$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/exterior.py
```

A textura sai num arquivo à parte, `exterior_albedo.png`, e o `.glb` vai sem imagem. O Godot é dono do `.import` de uma textura que ele extrai de um `.glb` e, a cada reimportação, volta a gerar mipmaps, que misturam os tons da paleta. O material `carriage_body.tres` lê o PNG com `Nearest`, como o piso da cabine, e o `.import` do `.glb` o usa no lugar do material do glTF. Rode `tests/game/test_carriage_exterior.gd`: ele confere que só o vidro está marcado, que a luz fica dentro dele e faz sombra, que a porta está em -Z com as rodas no chão e que a textura só tem tons de base e chega à tela sem mipmaps nem compressão.

## A mão que segura a lanterna (card #120, Proposta)

`hand.py` segue o caminho do `exterior.py` e é **Proposta** pelo mesmo motivo: lê o punho que o Matheus gerou no Tripo (`arte/mao/originais/luva_fechada_tripo.glb`), porque a mão feita por script saiu tosca. Ele espelha a mão direita do Tripo para virar a esquerda, põe o canal do punho na barra da alça, reduz a malha, e repinta a textura com os tons de base da paleta. Sem braço: a manga que o script acrescentava não encaixava na luva, e o punho flutua até alguém modelar um braço. As medidas e a licença estão em `arte/mao/LEIAME.md`.

A alça da lanterna (`lantern.py`) é mais larga que o punho, para os dedos fecharem em volta da barra sem tocar as laterais. A argola que ela tinha antes era mais estreita que a mão.

Como o `exterior.py`, ele fica fora do `build.sh`, e a textura sai num arquivo à parte. Para gerar, na raiz do repo:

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

## Fora de propósito

- Piso e teto, que seguem como caixas com a arte do card #76.
- No periscópio, três dos quatro botões da referência (`arte/cabine/referencia/periscopio.jpg`), que teriam cerca de um pixel, e o tubo comprido dela: a cabine só tem 0,48 m entre o teto e a base da ocular.
- Texturas com desenho próprio (tábua, prego, ferragem) sobre o relevo, e a face de fora da porta.
- Modelos orgânicos complexos (a carruagem com raízes, `docs/brainstorm.md`, "Limitações"): saem toscos por script. A carruagem por fora veio do Tripo (ver acima).
- O Blender no gate: os testes leem os `.glb` já gerados, e nem todo PC tem o Blender.
