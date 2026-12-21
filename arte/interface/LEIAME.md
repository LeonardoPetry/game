# Interface da porta (card #83)

A mão do jogador (no jogo até o card #121, que a trocou por uma 3D) e as placas que substituem a barra marrom da porta e da parada. O Matheus gerou as três imagens em 17/12/2026 no Gemini, com as pranchas 1 e 2 anexadas e os prompts montados pelo Claude a partir do guia. O prompt completo de cada uma está em `arte/registro.csv`.

- `originais/`: como o Gemini entregou, com o fundo verde.
- `referencia/esboco_hud_103.html`: o esboço da HUD nova (card #103, `docs/hud.md`), 10 pranchas sobre quadros reais do jogo, desenhadas pelo Claude num canvas em 19/12 e exportadas num HTML só, com os quadros e a fonte Pixelify Sans (OFL) dentro dele. Abre no navegador sem internet. É referência de layout, não arte do jogo.
- No jogo, pelos tipos `plaque` e `pointer` do pipeline (`tools/art_pipeline/moldes.toml`). A mão usava o tipo `hand`.

| Peça | Original | Arquivo no jogo | Onde aparece |
| --- | --- | --- | --- |
| mão | `mao_porta.webp` | saiu do jogo no card #121 | até o #121, subia da borda de baixo quando o jogador ia até a porta; no lugar dela entrou a mão 3D (`arte/mao/LEIAME.md`) |
| placa | `placa_tabua.jpg` | `assets/graphics/ui/plaque.png` (70×24) | cada placa da porta e da parada; o jogo estica a tábua pelas bordas (9-slice), e o texto vai por cima |
| mãozinha ☞ | `mao_indicadora.jpg` | `assets/graphics/ui/pointer.png` (20×12) | ao lado da placa escolhida, pelo cursor, pelo teclado ou pelo controle |

## Medição

Mesmo método dos outros `arte/*/LEIAME.md` (`python tools/art_pipeline report <tipo> <original>`), medido com os tipos `item` (mão e placa) e `icon` (mãozinha), antes de os tipos próprios existirem.

| Peça | Distância média | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| mão | 6,7 | 0,0% | 0,00% |
| placa | 13,5 | 0,6% | 0,00% |
| mãozinha | 20,4 | 17,5% | 0,00% |
| mãozinha a 80% do brilho | 13,3 | 0,0% | 0,00% |

## O que o lote mostrou

- **A primeira placa saiu certinha demais:** moldura entalhada, arabescos e cantos retos, longe das tábuas rústicas da referência do Matheus. O prompt pedia "borda entalhada" e "gravura", e o Gemini leu como moldura ornamentada. A segunda pede uma tábua cortada à mão, sem moldura, no estilo pintado das pranchas, e acertou de primeira num chat novo.
- **A mãozinha saiu clara demais:** a pele ficou acima do pergaminho, o tom mais claro da paleta. A interface não passa pelo shader, então o jogo a escurece a 80% do brilho, o que zera os pixels fora da paleta sem mudar o desenho. Gerar de novo não foi preciso.
- **A mão acertou de primeira:** a luva escura evita o erro de dedo, e o braço sai cortado pela borda, como o prompt pedia.

Nenhuma das três tem o OK do Leonardo ainda.
