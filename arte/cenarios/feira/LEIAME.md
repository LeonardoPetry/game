# Feira dos Sorridentes: camadas do lote de teste (card #36)

Quatro camadas (céu, longe, meio e perto) geradas pelo Leonardo em 14/12/2026 no Gemini, com os modelos de camada do guia, **sem as pranchas anexadas**. Cada camada tem duas versões, a pintada e a pixel art. O conteúdo de cada camada foi sugerido pelo Claude para o lote: o visual da Feira ainda não foi discutido. O Gemini entregou 21:9 direto (2986×1280), sem precisar estender as laterais. **Nenhuma está aprovada.** O prompt completo de cada imagem está em `arte/registro.csv`.

- `originais/<camada>_<pintado|pixel>.jpg`: como o Gemini entregou. O céu não tem fundo verde.
- `previa_270px/`: cada camada reduzida a 270 px de altura (a altura do jogo), com o pontilhado da prévia dos retratos (`arte/retratos/LEIAME.md`). `_composicao_<estilo>.png` empilha as quatro camadas no mesmo quadro, sem deslocar nenhuma.

## Medição

Mesmo método da segunda tabela do `arte/retratos/LEIAME.md`.

| Camada | Distância média (pintado / pixel) | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| céu | 9,8 / 9,2 | 0,1 / 0,2% | 0,25 / 0,21% |
| longe | 13,8 / 14,7 | 0,2 / 0,4% | 0,04 / 0,03% |
| meio | 11,6 / 10,7 | 0,2 / 0,1% | 0,05 / 0,10% |
| perto | 9,1 / 9,3 | 0,3 / 0,1% | 0,03 / 0,02% |

## O que o lote mostrou

- **A paleta está certa.** A camada de longe é a mais distante dela porque o "pale washed-out" do guia puxa para um bege-cinza claro, e a paleta só tem dois tons claros. O vermelho ficou quase todo onde o guia pede: a lua, as lanternas e as janelas acesas, mais alguns trapos na cerca.
- **Empilhadas sem deslocamento, a camada de longe some.** A vila no morro fica na mesma altura das barracas do meio e atrás da cerca de perto: cada camada trouxe o próprio chão até a borda de baixo, e o "horizon at the lower third" não alinhou as três. Há dois caminhos, e a escolha é dos dois:
  - **o palco desloca as camadas** (card #48): sobe a de longe até a vila aparecer por cima das barracas. Não custa prompt novo, mas o vão entre as barracas pode mostrar o chão da camada de longe;
  - **Proposta para o guia:** cada camada ganha a própria linha de chão. Os elementos de longe ficam mais altos e pequenos, perto do horizonte, e os do meio não passam de uma altura fixa. Pede um novo lote só de camadas para conferir.
- **O resto do palco funciona:** céu, meio e perto juntos já leem como a Feira, com a máscara sorrindo no chão e as lanternas acesas.
