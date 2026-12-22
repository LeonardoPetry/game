# Itens no mundo (cards #36 e #84)

## Lote de teste (card #36)

Dois itens do protótipo, a lanterna a óleo (o relógio da expedição) e o gancho, gerados pelo Leonardo em 14/12/2026 no Gemini com o modelo de item do guia, **sem as pranchas anexadas**. Cada item tem duas versões, a pintada e a pixel art, em 2048×2048. **Nenhum está aprovado.** O prompt completo de cada imagem está em `arte/registro.csv`.

- `originais/<item>_<pintado|pixel>.jpg`: como o Gemini entregou, com o fundo verde.
- `previa_96px/`: o item reduzido a 96 px de altura, com o pontilhado da prévia dos retratos. O tamanho do item no jogo ainda não foi decidido; 96 px é só para ver.

### Medição

Mesmo método da segunda tabela do `arte/retratos/LEIAME.md`.

| Item | Distância média (pintado / pixel) | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| lanterna | 10,7 / 9,4 | 1,0 / 0,7% | 0,75 / 0,21% |
| gancho | 12,0 / 12,7 | 0,4 / 0,1% | 0,05 / 0,22% |

### O que o lote mostrou

- **A paleta está certa** nos dois, e o recorte do verde sai limpo mesmo na alça fina da lanterna e nas fibras da corda.
- **O Gemini amarrou uma fita vermelha nos dois itens** sem o prompt pedir. O estilo-base pede o vermelho "on light sources and small cloth details", e o gerador cria um pano para cumprir isso. É o mesmo padrão do lenço vermelho que apareceu em quase todos os retratos do primeiro lote. **Proposta para o guia:** nos assets sem item vermelho, acrescentar `no red cloth or ribbon` (o `arte/retratos/LEIAME.md` já sugeria `no red clothing` nas fichas).

## Achados das paradas (card #84)

Os seis achados que aparecem pintados nas paradas da Feira (velas, comida, óleo, remédio, página e máscara), no estilo A, gerados pelo Leonardo em 17/12/2026 no Gemini (modelo Hydrogen). Eles substituem a arte de teste do #55: cinco ícones do porão (estilo B) e uma caixa de velas desenhada por script. **Escolhidos pelo Leonardo em 17/12**, depois de ver o antes e depois no jogo; o Matheus ainda não viu. O prompt completo de cada um está em `arte/registro.csv`.

- `originais/achado_<nome>_mundo.jpg`: como o Gemini entregou (2048×2048), com o fundo verde.
- `previa_96px/achado_<nome>_mundo.png`: o item a 96 px nos tons da paleta, ampliado 4×.
- No jogo, em `assets/graphics/finds/`, por `python tools/art_pipeline process find ...` (até o card #110, `process item`, em 96×96).

| Achado | Distância média | Longe da paleta | Vermelho |
| --- | --- | --- | --- |
| velas | 11,0 | 1,2% | 0,00% |
| comida | 11,0 | 0,1% | 0,03% |
| óleo | 8,7 | 0,4% | 0,00% |
| remédio | 9,6 | 0,2% | 0,08% |
| página | 11,2 | 0,0% | 0,00% |
| máscara | 17,9 | 13,6% | 0,00% |

- **Nenhum item ganhou fita vermelha.** O prompt tirou do estilo-base a frase do vermelho e pediu `No red cloth or ribbon`, a Proposta do lote #36.
- **A máscara é mais clara que a paleta**, na testa e nas bochechas. No jogo, o shader leva esses tons ao pergaminho, e ela se destaca das máscaras pintadas na parede do teatro.
- **A comida ficou larga e baixa**, porque o prompt pediu um vão entre o pão e a lata. No molde quadrado ela encolheria, então `find.food` passou de 0,45 para 0,6 m de altura.
- **Os achados têm os pixels da pintura (card #110).** A 96 px, eles tinham de 160 a 240 pixels por metro sobre uma pintura de 38,6, e pareciam adesivos. Agora têm de 16 a 24 px de lado, e a altura no mundo mudou até 4% para a conta fechar em pixels inteiros. A máscara é a exceção: cresceu de 0,40 para 0,57 m, perto do tamanho das máscaras pintadas na parede, porque a 16 px os olhos sumiam. Com isso o gancho a acerta com mais folga: a pontaria aceita uma distância proporcional à altura do achado (`game/stop/hook_view.gd`, `aim_quality`). Um achado novo segue a mesma conta (`tools/art_pipeline/moldes.toml`, `[kinds.find]`), e `tests/content/test_stop_catalog.gd` a confere.
- **Três achados estavam soltos no ar desde o #55** e foram reposicionados: a comida da roda-gigante foi para o balcão, ao lado da lanterna; as velas do acampamento, para a soleira da porta do carroção; e o remédio do teatro desceu 3 px, até o palco. Os doze achados foram vistos no jogo.
