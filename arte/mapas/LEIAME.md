# Mapa da Feira (card #59)

O desenho do mapa da região do protótipo, gerado pelo Leonardo em 15/12/2026 no Gemini com o prompt v2 do Matheus e as pranchas 1 e 2 anexadas. É do estilo B do guia (gravura sobre pergaminho), em 4:3 (2304×1728), sem fundo verde. Está no jogo desde o card #137, por aprovação do Matheus em 22/12/2026; falta o OK do Leonardo na PR. O prompt completo está em `arte/registro.csv`.

- `originais/mapa_feira.jpg`: como o Gemini entregou.
- `previa_480x270/mapa_feira.png`: simulação de como o mapa fica no jogo, encaixado em 480×270 e centralizado pelo pipeline (`python tools/art_pipeline process map ...`). Depois do pipeline, cada pixel vai para o tom mais próximo da LUT do card #39 (`assets/graphics/palette/`, os 13 tons de base e os 2 vermelhos que ela tinha então), com pontilhado Bayer 4×4 (amplitude de 24 por canal), e a imagem é ampliada 4× sem suavizar, só para ver na tela. É o método da prévia do `arte/retratos/LEIAME.md` e uma aproximação do shader final (#40, `game/shaders/final.gdshader`), feito depois. O vermelho é o melhor caso: no jogo, o shader só o deixa na camada marcada como destaque, e a prévia o mostra em qualquer lugar.

## No jogo (card #137)

`python tools/art_pipeline/map_sheet.py` separa a tinta do papel e grava em `assets/graphics/map/`:

- `ink.png`: o desenho inteiro, só a tinta.
- `sketch.png`: os lugares sozinhos, sem o terreno em volta, para o estudo a grafite dos que o protagonista ainda não alcançou.
- `places.png`: de que lugar é cada ponto do desenho, para um lugar ganhar tinta sem os outros.
- `paper.png`: a folha vazia, com dobras e manchas, feita por ruído.

O portão não existe no original, que só tem a estrada saindo: o script o desenha.

## Medição

| Imagem | Distância média | Longe da paleta | Vermelho | Cor média |
| --- | --- | --- | --- | --- |
| mapa_feira | 10,9 | 0,0% | 0,00% | #594330 |

Distância, longe e vermelho são do `python tools/art_pipeline report map`. A cor média é a da imagem original inteira.

## O que o lote mostrou

- **O pergaminho escuro funcionou.** A v1 do prompt pedia só "aged parchment" e saiu bege-claro (média #D0BEA3 no mapa, `arte/referencia/LEIAME.md`). A v2 descreve o papel como escuro e manchado, e a média caiu para #594330, mais escura até que o painel do mapa da prancha 2 (#7D5942), que é a Proposta do card #65 para o estilo B.
- **O pedido foi cumprido:** os quatro lugares (carrossel, roda-gigante, cabine de máscaras e semicírculo de carroções) aparecem afastados entre si, com estradas pontilhadas, árvores secas e cercas. Não há letras, rosa dos ventos nem marcadores.
- **A cabine de máscaras do mapa tem teto de lona.** A da parada é toda de madeira. Num mapa desenhado à mão a diferença pode passar; se não passar, fica para o card #65 decidir.
- **Há uma bandeirinha vermelha no topo do carrossel.** Ela é pequena demais para aparecer na medição.
