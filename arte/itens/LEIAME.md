# Itens: lote de teste (card #36)

Dois itens do protótipo, a lanterna a óleo (o relógio da expedição) e o gancho, gerados pelo Leonardo em 14/12/2026 no Gemini com o modelo de item do guia, **sem as pranchas anexadas**. Cada item tem duas versões, a pintada e a pixel art, em 2048×2048. **Nenhum está aprovado.** O prompt completo de cada imagem está em `arte/registro.csv`.

- `originais/<item>_<pintado|pixel>.jpg`: como o Gemini entregou, com o fundo verde.
- `previa_96px/`: o item reduzido a 96 px de altura, com o pontilhado da prévia dos retratos. O tamanho do item no jogo ainda não foi decidido; 96 px é só para ver.

## Medição

Mesmo método da segunda tabela do `arte/retratos/LEIAME.md`.

| Item | Distância média (pintado / pixel) | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| lanterna | 10,7 / 9,4 | 1,0 / 0,7% | 0,75 / 0,21% |
| gancho | 12,0 / 12,7 | 0,4 / 0,1% | 0,05 / 0,22% |

## O que o lote mostrou

- **A paleta está certa** nos dois, e o recorte do verde sai limpo mesmo na alça fina da lanterna e nas fibras da corda.
- **O Gemini amarrou uma fita vermelha nos dois itens** sem o prompt pedir. O estilo-base pede o vermelho "on light sources and small cloth details", e o gerador cria um pano para cumprir isso. É o mesmo padrão do lenço vermelho que apareceu em quase todos os retratos do primeiro lote. **Proposta para o guia:** nos assets sem item vermelho, acrescentar `no red cloth or ribbon` (o `arte/retratos/LEIAME.md` já sugeria `no red clothing` nas fichas).
