# Pranchas de concept art (card #35)

As pranchas são o alvo visual do jogo. O `docs/brainstorm.md` partiu delas, e o `docs/guia-prompts-arte.md` manda anexá-las em toda geração de imagem e mediu a paleta nelas. Elas ficam aqui para o shader ser ajustado ao lado delas (card #40) e para a paleta ser conferida por script (card #41).

Foram geradas pelo Matheus no ChatGPT, em 1536×1024. Estes arquivos são os PNG originais que o gerador entregou. As cópias que circularam no WhatsApp são JPEG comprimidos: não as use no lugar destes. O registro de cada uma está em `arte/registro.csv`.

| Arquivo | O que mostra | No guia |
| --- | --- | --- |
| `prancha_1_quadro_conceitual.png` | As cinco regiões, a carruagem viva, sobreviventes, criaturas, equipamentos, interior, interface, detalhes do mundo e estilos visuais | De onde saíram as fichas dos quatro sobreviventes (painel "Sobreviventes") |
| `prancha_2_painel_gotico.png` | A carruagem na estrada, o interior, a janela do cocheiro, a porta com a mão e as placas Abrir / Segurar / Ignorar, o mapa, o equipamento, o enxerto, a sanidade, as estradas e o bestiário | A "prancha 2" do guia, a da mão do jogador na porta |
| `prancha_3_carruagem_viva.png` | Uma terceira prancha: a carruagem e a porta de entrada, o interior com a mão, três regiões com legenda, os equipamentos com nome, a sanidade, o mapa e "Decisões importam" | Não é citada no guia; entra como referência extra |

As três têm títulos, molduras e texto. Por isso a frase de referência do guia manda copiar só a paleta, a textura e o clima, nunca o layout.

## Medição contra a paleta do guia

Cada pixel (com a prancha reduzida a 384×256) vai para o tom mais próximo dos 15 do guia. A distância média segue o método do `arte/retratos/LEIAME.md`.

| Prancha | Pretos | Marrons escuros | Marrons médios | Claros | Vermelho | Distância média |
| --- | --- | --- | --- | --- | --- | --- |
| 1, quadro conceitual | 35,9% | 41,5% | 20,9% | 1,2% | 0,4% | 7,6 |
| 2, painel gótico | 35,5% | 32,5% | 25,5% | 6,1% | 0,3% | 7,2 |
| 3, carruagem viva | 47,0% | 34,2% | 16,6% | 1,4% | 0,8% | 6,7 |
| *Guia (proporção nas pranchas)* | *~35%* | *~33%* | *~26%* | *~6%* | *< 1%* | |

As proporções do guia batem com a prancha 2. A prancha 1 tem mais marrom escuro e menos claro, e a 3 é a mais escura das três. As três ficam com distância média abaixo de 8, contra 7,3 a 14,7 nos lotes gerados até agora (tabelas dos LEIAME de `retratos/`, `cenarios/feira/` e `itens/`).

O pergaminho das pranchas é escuro: o painel do mapa da prancha 2 tem cor média #7D5942. **Proposta:** é o tom que o estilo B do guia (gravura sobre pergaminho) deve buscar. Um lote de teste do #59 pediu só "aged parchment" e saiu bege-claro (cor média #D0BEA3 no mapa). A decisão fica com o card #65.
