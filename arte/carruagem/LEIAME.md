# Carruagem por fora (card #118)

O modelo 3D da carruagem vista de fora. Em 18/12/2026, o Matheus gerou no Gemini o conceito e quatro vistas, com as pranchas de `arte/referencia/` anexadas e os prompts montados pelo Claude. Em 19/12, gerou no Tripo, no plano gratuito, o modelo 3D a partir dessas imagens. O prompt de cada imagem está em `arte/registro.csv`.

- `referencia/`: o conceito (vista de três quartos por trás) e as vistas de trás, da frente, do lado direito e de cima, como o Gemini entregou (1344×756).
- `originais/carruagem_tripo.glb`: o modelo como o Tripo entregou: uma malha só, de 473.524 triângulos, com cerca de 1 m de comprimento e texturas de 4096 px.
- `previa_jogo/`: quadros do modelo já tratado, pelo shader final do jogo, à noite, com a luz da lanterna. `textura_antes_depois.png` mostra a textura do Tripo (à esquerda) e a tratada (à direita).
- No jogo, em `assets/graphics/carriage/`: o modelo `exterior.glb`, a textura `exterior_albedo.png` e o material `carriage_body.tres`, que a lê com `Nearest`, sem mipmaps e sem compressão com perdas, como o piso da cabine. Os dois primeiros saem de `tools/blender/exterior.py` (como gerar está em `tools/blender/LEIAME.md`). A cena é `game/carriage/carriage_exterior.tscn`. **Nenhuma cena do jogo a instancia ainda:** o jogador nunca sai da carruagem, e, em volta da cabine de 2 × 2 m de hoje, as paredes de fora tapariam as janelas.

## Licença: a confirmar antes do merge

`creditos/LEIAME.md` só aceita CC0, CC BY ou OFL. A licença das saídas do plano gratuito do Tripo não foi confirmada:

- algumas páginas do próprio Tripo dizem CC BY 4.0, com atribuição;
- outras dizem que o plano gratuito é só para uso não comercial, ou que o Tripo fica com os direitos (Termos de Serviço, seção 5.2.1);
- as páginas oficiais de preço, de termos e de uso comercial recusam leitura automática.

Antes do merge, alguém abre no navegador `https://www.tripo3d.ai/pricing` e os Termos de Serviço e confere o que vale para o plano gratuito:

- **CC BY:** a carruagem entra nos créditos, com atribuição ao Tripo.
- **Não comercial, ou direitos do Tripo:** gerar de novo num plano pago, com as mesmas imagens, e rodar `tools/blender/exterior.py` sobre o modelo novo. As medidas do script valem só para este modelo, então precisam ser tiradas de novo (ver abaixo).

## O que o tratamento faz

Medido em 19/12, no modelo deste arquivo. A medida da textura sai de `python tools/art_pipeline report texture <png>`, e as falhas, de `retexture.bare_mask` na textura do Tripo reduzida a 1024 px:

| | Tripo | No jogo |
| --- | --- | --- |
| Triângulos | 473.524 | 20.000 |
| Caixa (largura × comprimento × altura) | 0,30 × 0,57 × 0,30 (sem escala) | 3,2 × 4,9 × 2,6 m |
| Tudo, com rodas, varal e lanterna | 0,59 × 1,0 × 0,53 | 5,7 × 8,7 × 4,6 m |
| Textura de cor | 4096 px, com cerca de 18% de falhas cinza | 1024 px, só os tons de base da paleta |
| Medida da textura no pipeline (`report texture`) | dist 16,9, longe 17,5%, vermelho 0,29% | dist 6,2, longe 0%, vermelho 0% |

- **A largura cresce por faixas** (Proposta de cabine futura de uns 3,0 × 4,8 × 2,4 m por dentro): a faixa da porta fica como está; as faixas entre a porta e as paredes esticam 1,86 vez; o que fica das paredes para fora só se desloca. As rodas continuam redondas, porque o comprimento e a altura crescem pela mesma escala.
- **As falhas cinza** (pixels claros e sem cor que o Tripo deixou sem pintar) pegam a cor da madeira em volta. As ilhas cinza grandes demais para isso, como as pontas de ferro, escurecem até o tom do ferro da cabine. Depois, cada pixel vira o tom de base de brilho mais próximo (`tools/art_pipeline/retexture.py`). O brilho vermelho que o Tripo pintou na madeira perto da lanterna vira marrom.
- **O vidro da lanterna** sai como peça própria (`lantern_glass`), no vermelho de destaque. A cena o marca com `WorldView.mark_accent` e acende uma luz dentro dele. É o único vermelho do modelo.
- **A origem** é o centro do chão da cabine, e a parede da porta fica na porta da cabine (-Z no Godot). Posto onde a cabine está, o modelo a envolve. As rodas tocam o chão 1,35 m abaixo do piso da cabine, mais fundo que o chão do palco de hoje (`GROUND_HEIGHT` de -0,9 m em `game/stage/stage.gd`).

## Para gerar de novo a partir de outro modelo

As medidas no topo de `tools/blender/exterior.py` são deste modelo: as paredes, a parede da porta, o piso, o teto, a faixa da porta e a caixa do vidro da lanterna. Um modelo novo sai diferente e precisa ser medido de novo, com vistas de cima e de trás, e os limiares das falhas cinza em `retexture.py` precisam ser conferidos na textura nova. Sem o vidro na caixa, o script para com o erro "nenhuma face do vidro da lanterna".
