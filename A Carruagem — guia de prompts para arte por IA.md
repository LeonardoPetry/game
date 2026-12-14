# A Carruagem — guia de prompts para arte por IA

Dec 14, 2026 · Matheus, com o Claude

Este guia padroniza toda imagem gerada por IA para o jogo, fiel às duas pranchas de concept art. Cada prompt é montado em três peças: **estilo-base + modelo do tipo de asset + negativo**. Os prompts ficam em inglês porque os geradores respondem melhor assim; as explicações ficam em português.

Depois de gerada, toda imagem passa pelo pipeline do jogo (recorte do fundo, molde de tamanho, conversão para a paleta com dithering). O prompt só precisa chegar **perto**: o pipeline termina a padronização.

## Regras de ouro

1. **Sempre anexar as duas pranchas como referência de estilo** e incluir a frase de referência abaixo. As pranchas têm molduras e títulos que a IA tende a copiar.
2. **Um assunto por imagem.** Um personagem, uma camada de cenário ou um item. Nunca uma cena composta para recortar depois.
3. **Fundo verde chapado (#00FF00)** em tudo que vai ser recortado. A paleta do jogo não tem verde, então o recorte fica limpo.
4. **Não desenhar chuva, névoa nem texto.** O jogo adiciona chuva, névoa e luz por cima, e o texto da interface é escrito pelo motor. Chuva desenhada na imagem duplica com a do jogo.
5. **Gerar na maior resolução que a ferramenta der.** O pipeline reduz depois.
6. **Registrar cada imagem aprovada** (ver "Registro" no fim). Serve para reproduzir o estilo e para a declaração de uso de IA na Steam.

**Frase de referência** (colar quando anexar as pranchas):

```
Use the attached images ONLY as a style reference: copy their color palette, chunky pixel texture, dithering, film grain and mood. Do NOT copy their panel layout, borders, frames or titles.
```

## Paleta medida nas pranchas

Os tons foram extraídos das duas imagens por script. Servem para conferir se uma imagem gerada saiu do tom.

| Faixa | Tons (hex) | Proporção nas pranchas |
| --- | --- | --- |
| Pretos quentes | #070302, #0D0705, #110B08, #180F0C | ~35% |
| Marrons escuros | #211511, #2D1914, #362720, #46322A | ~33% |
| Marrons médios | #563C31, #6F5244, #8C6954 | ~26% |
| Claros / pergaminho | #A98269, #B68F75 | ~6% |
| Vermelho de destaque | #913326 (médio), #BC4F3D (vivo) | **menos de 1%** |

O vermelho é raro de propósito: só aparece em fontes de luz (lanterna, vela, janelas acesas, a lua) e em detalhes pequenos (uma fita, um capuz, um estandarte). Se uma imagem sair com muito vermelho, ela está fora do estilo.

## Estilo-base

Existem **duas famílias de estilo** nas pranchas, e cada asset usa uma delas.

### Estilo A: cena pintada escura

Para retratos, cenários, itens no mundo e criaturas.

```
dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood
```

**De propósito, o prompt não pede "pixel art".** Quando a IA desenha pixel art, cada imagem sai com pixels de tamanho diferente, e ao reduzir para a resolução do jogo isso vira borrão. Os pixels e o dithering finais vêm do pipeline, iguais em todos os assets. A variante com pixel art (ver "Como validar um lote") fica para comparar no primeiro teste.

### Estilo B: gravura sobre pergaminho

Para interface, mapa, diário, cartas de enxerto, ícones de equipamento no inventário e bestiário.

```
antique woodcut engraving illustration on aged parchment, dark brown ink linework with cross-hatching, limited palette of parchment beige and sepia ink, a single accent of deep crimson red used sparingly, slightly worn and stained paper, 19th-century anatomical and naturalist illustration style, clean silhouette, centered
```

## Negativo (vale para os dois estilos)

```
text, letters, words, captions, titles, labels, frame, border, panel, vignette frame, watermark, signature, logo, bright colors, blue, green, purple, saturated colors, smooth gradients, photorealistic, 3D render, CGI, anime, cartoon, chibi, clean vector art, lens flare, bloom, rain, fog
```

Exceções: nos modelos com fundo verde, tire `green` do negativo. No estilo B, tire `vignette frame` se quiser a mancha de papel nas bordas.

## Modelos por tipo de asset

Troque o que está entre colchetes. Monte sempre como: **modelo + estilo-base + negativo**.

### 1. Retrato de quem bate na porta (estilo A)

Proporção **3:4**. É o asset mais importante e o que mais precisa de consistência.

```
waist-up portrait of [FICHA DO PERSONAGEM], standing still and facing the viewer, centered, camera at eye level, both shoulders and hands visible, neutral expression, soft dim frontal lighting with no strong directional light, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no environment, no cast shadow on the background
```

A luz fica neutra de propósito: a lanterna e o relâmpago são desenhados pelo jogo por cima do retrato. Uma luz forte já pintada na imagem brigaria com eles.

**Ficha do personagem:** escreva uma vez e cole **sempre igual**, palavra por palavra, em todas as gerações do mesmo personagem. Exemplo:

```
a tall gaunt man in his fifties, wide-brimmed black hat, long dark wool overcoat with a torn left sleeve, grey stubble, deep-set tired eyes, a red cloth tied around his right wrist
```

**Variantes por inpainting** (editar só a área, mantendo o resto da imagem):

| Variante | O que pedir na área selecionada |
| --- | --- |
| Olhos fechados (piscar) | `eyes closed, same face, same lighting` |
| Olho que brilha (sinal) | `eyes with a faint dull red glow reflecting lantern light, same face` |
| Sanidade baixa | `face subtly wrong: eyes slightly too far apart, mouth slightly too wide, same lighting` |

### 2. Camadas de cenário para parallax (estilo A)

Proporção **21:9** (panorâmica). Cada região tem de 4 a 8 camadas, **cada uma gerada separada**. A distância se mostra pelo contraste: quanto mais longe, mais clara e apagada; quanto mais perto, mais escura e contrastada.

**Céu (camada do fundo, sem recorte):**

```
only the sky, wide panorama, heavy overcast storm clouds, [a low blood-red moon / no moon], no ground, no buildings, no trees, camera at eye level
```

**Camadas recortadas (longe → perto):**

```
[DISTANT / MIDDLE / NEAR] layer for a side-scrolling parallax background: [ELEMENTOS, ex.: a row of dead trees and a broken wooden fence], [REGIÃO, ex.: misty silent valley], straight-on side view, camera at eye level, horizon at the lower third, [DISTANT: low contrast, pale washed-out silhouettes / MIDDLE: medium contrast / NEAR: dark, high contrast, detailed], isolated on a solid flat pure green (#00FF00) background, no sky
```

**Regras das camadas:**

- Todas as camadas da mesma região usam a **mesma linha do horizonte** ("horizon at the lower third") e a mesma câmera ("straight-on side view, camera at eye level").
- A borda de baixo de cada camada recortada deve ir até o chão. Elementos flutuando ficam errados no parallax.
- Para a vista **frontal** da janela do cocheiro, troque `straight-on side view` por `view straight down a road, one-point perspective`.

### 3. Item ou equipamento no mundo (estilo A)

Proporção **1:1**.

```
a single [ITEM, ex.: brass echo horn grafted with dark organic roots], three-quarter view, centered, isolated on a solid flat pure green (#00FF00) background, no cast shadow
```

### 4. Criatura (estilo A)

Proporção **3:4**. Criaturas aparecem quase sempre como silhueta na névoa, então a forma importa mais que o detalhe.

```
full-body [CRIATURA, ex.: a gaunt elongated humanoid with too many joints and antler-like growths], standing in profile, readable silhouette, centered, isolated on a solid flat pure green (#00FF00) background
```

### 5. Interface, cartas de enxerto e bestiário (estilo B)

Proporção conforme a peça (carta: **2:3**; ícone: **1:1**; mapa: **4:3**).

```
[PEÇA, ex.: anatomical illustration of a grafted ribcage with red muscle fibers for a card, centered], [vazio para o texto: leave the bottom third empty plain parchment]
```

A IA nunca escreve o texto da carta ou do diário. O espaço fica vazio e o jogo escreve por cima.

### 6. Textura para o interior 3D (estilo próprio)

Proporção **1:1**. Texturas precisam de luz neutra porque a iluminação vem do jogo. Por isso este modelo **não** usa o estilo-base A.

```
seamless tileable texture of [MATERIAL, ex.: dark aged wooden planks with worn varnish], flat top-down view, even flat lighting, no shadows, no perspective, no highlights, muted sepia browns, slightly pixelated, game texture
```

## Adaptação por ferramenta

| Ferramenta | Referência de estilo | Negativo | Proporção |
| --- | --- | --- | --- |
| Midjourney | `--sref <links das pranchas>` (fixe também `--sw`) | `--no` + a lista | `--ar 3:4` |
| ChatGPT / Gemini | Anexar as pranchas + frase de referência | Escrever "Avoid: ..." no fim | Pedir no texto ("vertical 3:4 image") |
| Stable Diffusion / ComfyUI | IP-Adapter com as pranchas | Campo de prompt negativo | Tamanho na geração |

- **ChatGPT e Gemini lidam mal com lista negativa:** citar "text" pode até induzir texto. Nessas ferramentas, prefira frases positivas ("plain background, no writing anywhere") e use a lista curta.
- **Nem toda ferramenta gera 21:9** (o ChatGPT, por exemplo, só gera quadrado, vertical 2:3 e horizontal 3:2). Gere no formato mais largo disponível e estenda as laterais com *outpainting* até a panorâmica.

**Use sempre a mesma ferramenta para o mesmo tipo de asset.** Trocar de gerador no meio de um conjunto (por exemplo, metade dos retratos em uma e metade em outra) é a maior fonte de inconsistência.

## Registro de cada imagem aprovada

Uma linha por imagem aprovada, numa planilha ou num arquivo `arte/registro.csv`:

| Arquivo | Tipo | Ferramenta e versão | Prompt completo | Seed (se houver) | Data | Quem gerou |
| --- | --- | --- | --- | --- | --- | --- |
| retrato_homem_chapeu.png | Retrato | (ex.: Midjourney v7) | (o prompt inteiro) | (ex.: 12345) | 2026-12-14 | Leonardo |

## Como validar um lote

1. Gerem um lote pequeno de teste: 2 retratos, as camadas de uma região e 2 itens. Gerem os 2 retratos também com a **variante pixel art** do estilo A: troque `dark painterly illustration with a gritty, coarse, textured finish` por `painterly pixel art, low-resolution look with visible chunky pixels and ordered dithering`. Depois do pipeline, compara-se qual das duas fica mais fiel às pranchas.
2. Mandem para o Claude. Ele passa pelo pipeline, mede a paleta de cada imagem contra a tabela acima e aponta o que saiu do tom.
3. O que for ajustado volta para este guia, para que ele seja sempre a fonte da verdade do estilo.
