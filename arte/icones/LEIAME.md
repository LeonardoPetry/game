# Ícones dos achados do porão (card #59)

Os cinco achados que o porão do protótipo guarda (comida, óleo, remédio, página e máscara), gerados pelo Leonardo em 15/12/2026 no Gemini com os prompts v2 do Matheus e as pranchas 1 e 2 anexadas. São do estilo B do guia (gravura sobre pergaminho), em 2048×2048. **Nenhum está aprovado.** O prompt completo de cada imagem está em `arte/registro.csv`.

Esta pasta é dos ícones de interface. Os itens que aparecem no mundo (estilo A, como a lanterna e o gancho do #36) ficam em `arte/itens/`. A separação segue os tipos `icon` e `item` do pipeline (`tools/art_pipeline/moldes.toml`).

- `originais/achado_<nome>.jpg`: como o Gemini entregou, com o fundo verde.
- `previa_32px/achado_<nome>.png`: simulação de como o ícone fica no jogo, em 32×32 (a Proposta do `moldes.toml`). O recorte e o encaixe são do pipeline (`python tools/art_pipeline process icon ...`). Depois do pipeline, cada pixel vai para o tom mais próximo da LUT do card #39 (`assets/graphics/palette/`, os 13 tons de base e os 2 vermelhos), com pontilhado Bayer 4×4 (amplitude de 24 por canal), e a imagem é ampliada 4× sem suavizar, só para ver na tela. É o método da prévia do `arte/retratos/LEIAME.md` e uma aproximação do shader final (#40), que ainda não existe. O vermelho é o melhor caso: no jogo, o shader só o deixa na camada marcada como destaque, e a prévia o mostra em qualquer lugar.

## Medição

Saída do `python tools/art_pipeline report icon` (no tamanho de 32 px). A cor média é a dos pixels da figura na prévia.

| Ícone | Distância média | Longe da paleta | Vermelho | Cor média |
| --- | --- | --- | --- | --- |
| comida | 13,3 | 0,0% | 0,00% | #67503D |
| óleo | 7,4 | 0,0% | 0,00% | #3E2D21 |
| remédio | 8,4 | 0,0% | 0,00% | #493528 |
| página | 14,0 | 1,3% | 0,00% | #9C8063 |
| máscara | 8,9 | 0,2% | 0,00% | #513B2C |

## O que o lote mostrou

- **Nenhum ícone ganhou fita vermelha.** No #36, o Gemini amarrou uma fita vermelha nos dois itens; aqui o único vermelho é a boca da máscara, que some em 32 px.
- **Saíram como gravura colorida, não como pergaminho.** O fundo de pergaminho escuro que o prompt pede não aparece: o recorte só deixa o objeto, então isso não pesa no ícone.
- **A página e a comida ficam mais longe da paleta:**
  - a página é o objeto mais claro (média #9C8063), porque é papel;
  - a comida tem o pano e a lata cinzentos, e a paleta não tem cinza.
- **Em 32 px**, o óleo, o remédio e a máscara se leem bem. O pão com a lata vira um volume só, e a página vira um quadrado claro. Se o porão usar ícones desse tamanho, vale testar a página com uma dobra ou um rasgo mais marcado.
