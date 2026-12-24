# A Carruagem — guia de prompts para arte por IA

Dec 14, 2026 · Matheus, com o Claude

Este guia padroniza toda imagem gerada por IA para o jogo, fiel às duas pranchas de concept art. Cada prompt é montado em três peças: **estilo-base + modelo do tipo de asset + negativo**. Os prompts ficam em inglês porque os geradores respondem melhor assim; as explicações ficam em português.

Depois de gerada, toda imagem passa pelo pipeline do jogo (recorte do fundo, molde de tamanho, redução para a resolução do jogo; a paleta com dithering é aplicada depois, pelo shader do jogo). O prompt só precisa chegar **perto**: o pipeline termina a padronização.

## Regras de ouro

1. **Sempre anexar as duas pranchas como referência de estilo** e incluir a frase de referência abaixo. As pranchas têm molduras e títulos que a IA tende a copiar. Elas ficam em `arte/referencia/` (`prancha_1_quadro_conceitual.png` e `prancha_2_painel_gotico.png`, em PNG original; não use as cópias JPEG do WhatsApp).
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
| Vermelho de sombra | #361510, #5D211A | ~2 a 3% (Proposta, card #40) |

O vermelho é raro de propósito: só aparece em fontes de luz (lanterna, vela, janelas acesas, a lua) e em detalhes pequenos (uma fita, um capuz, um estandarte). Se uma imagem sair com muito vermelho, ela está fora do estilo.

**Proposta (card #40, 15/12):** os dois vermelhos de sombra foram medidos depois, numa linha própria, nas três pranchas de `arte/referencia/` reduzidas a 270 px de altura. A maioria dos pixels avermelhados das pranchas está na sombra, com brilho mediano 33 de 255, e os dois vermelhos acesos têm brilho 70 e 101. Só com estes, o shader final levava a sombra vermelha para marrom, e 15 a 18% dos pixels avermelhados continuavam vermelhos; com os quatro, 77 a 83%. Os tons de sombra são as médias dos dois grupos de vermelhos escuros (brilho abaixo de 60) nas pranchas. Eles entram na tira de destaque do shader, mas a medida de vermelho do pipeline (`report`) conta só os dois acesos: o "menos de 1%" continua valendo como antes, e os relatórios dos lotes anteriores continuam comparáveis.

## Estilo-base

Existem **duas famílias de estilo** nas pranchas, e cada asset usa uma delas.

### Estilo A: cena pintada escura

Para retratos, cenários, itens no mundo e criaturas.

```
dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood
```

**De propósito, o prompt não pede "pixel art".** Quando a IA desenha pixel art, cada imagem sai com pixels de tamanho diferente, e ao reduzir para a resolução do jogo isso vira borrão. Os pixels finais vêm do pipeline e o dithering vem do shader do jogo, iguais em todos os assets. A variante com pixel art (ver "Como validar um lote") fica para comparar no primeiro teste.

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

## Personagens (estilo A)

Os personagens são os assets que mais precisam de consistência. O mesmo sobrevivente aparece na porta, nas variantes de sinal e às vezes de novo mais tarde (ferido, hostil ou morto). Em todos os modelos abaixo, troque o que está entre colchetes e monte sempre como **modelo + estilo-base A + negativo**.

### Ordem de produção de cada personagem

1. Escrever a **ficha** do personagem.
2. Gerar o **retrato-base** e aprovar.
3. Fazer as **variantes** por *inpainting*, sempre a partir do retrato-base aprovado.
4. Gerar **outras poses e reencontros** usando o retrato-base aprovado como referência de personagem.

Nunca pule o passo 2. Tudo o que vem depois copia o retrato-base. Se ele mudar, todas as variantes precisam ser refeitas.

### 1. Ficha do personagem

A ficha é a descrição física, escrita uma vez e colada **sempre igual**, palavra por palavra, em todas as gerações daquele personagem. Molde:

```
a [IDADE E CORPO], [ROSTO E CABELO], [ROUPA PRINCIPAL], [ACESSÓRIO], [UM DETALHE MARCANTE RECONHECÍVEL EM SILHUETA]
```

- **Sem nome nem profissão solta.** A IA não sabe quem é "o ferreiro". Descreva o que se vê: avental de couro, mãos grossas, martelo no cinto.
- **Cores só dentro da paleta:** preto, marrom, sépia e cinza. No máximo **um** item vermelho por personagem, e nem todo personagem precisa de um.
- **Um detalhe marcante visível em silhueta** (chapéu, capuz, bengala, bolsa). É ele que deixa reconhecer o personagem de longe no reencontro, quando o rosto não aparece.
- **Manias não entram na ficha.** Gaguejar, piscar muito ou respirar pesado são feitos pela animação e pelo som do jogo, não pela imagem.
- **A posição das mãos também não entra.** Ela muda a cada pose (na porta, de costas, caído) e vai no espaço `[MÃOS]` do retrato-base. Na ficha ficam só as próprias mãos (luvas, ataduras).
- **Vitoriano pós-apocalíptico:** roupa de época do século XIX que sobreviveu ao fim do mundo, remendada, rasgada, manchada de fuligem, com peças improvisadas de outros tecidos. Nada moderno: sem zíper, plástico, tênis ou óculos de sol. Sem jeito de faroeste: chapéu de aba larga de caubói e sobretudo *duster* puxam a IA para o Velho Oeste.

**Antes de entregar um prompt** (lição do primeiro lote dos visitantes, card #47, 17/12). A cota do gerador é curta, e cada erro custa uma edição e mais uma variante de olhos fechados. Confira a ficha antes de gerar:

- **Olhos claramente abertos.** Nada de semicerrado, sonolento ou na sombra. O piscar e o brilho do olho são sinais da porta, e o pipeline precisa achar a diferença entre o olho aberto e o fechado. Com `squinting eyes`, os dois retratos do acendedor saíram quase iguais, e o pipeline não achou os olhos.
- **Nada mais claro que o pergaminho.** O tom mais claro da paleta é #B68F75. Tecido branco, marfim ou creme sai do tom; escreva `dim yellowed sepia, darkened by soot and age` e repita no fechamento. O vestido de noiva saiu com 15% da figura fora da paleta.
- **Objeto sobre o rosto com borda e amarração.** Máscara, véu ou capuz pedem a borda visível, como estão presos (cordão, grampo) e os olhos reais aparecendo. Sem isso, o gerador funde a máscara com o rosto, como maquiagem.
- **O detalhe que define o personagem é obrigatório.** Ele vem no começo da descrição do objeto e se repete no fechamento como "must" (`The doll must look unsettling, never cute: ...`). No meio de uma frase longa, o gerador o normaliza: a boneca macabra saiu como uma boneca comum.
- **Rosto no centro, e o que identifica o personagem na altura do rosto.** A 26°, a fresta da porta mostra do alto da cabeça até o peito, e só a metade esquerda do retrato, mais ou menos até o nariz. Rosto fora do centro some atrás da borda: a mãe saiu com os olhos de −2 a +18 px do centro e não piscava na fresta. Aba de chapéu ou fuligem em volta dos olhos apaga o piscar: o acendedor de boné mudava 2 px. E um objeto no colo não aparece: a boneca da mãe na altura do peito ficou fora da fresta. Escreva `his face exactly in the horizontal center of the image`, deixe os olhos sem sombra e ponha o objeto encostado no rosto, do lado esquerdo da imagem. Confira com `python tools/art_pipeline prancha` (ver `tools/art_pipeline/LEIAME.md`).
- **Meça antes de gerar a variante.** Rode `python tools/art_pipeline report portrait <imagem>` e `python tools/art_pipeline portrait <base> <olhos_fechados> <saida>` numa pasta fora do repo. Os retratos atuais ficam com distância perto de 10 e menos de 2% de pixels longe da paleta. Quando o pipeline responde `olhos: a caixa não tem dois lados`, amplie os olhos das duas imagens antes de gerar de novo. Se eles fecham de verdade, a imagem está certa, e quem falhou foi a detecção. Nesse caso, marque `eye_rect` e `eye_points` à mão, como a mensagem pede. O caso do acendedor, em que o brilho da íris de um olho apagava o outro olho, pequeno, foi corrigido no card #81. Só gere de novo quando a ampliação mostrar pálpebra caída em vez de fechada. Pixels longe da paleta só pedem edição quando formam uma área grande, como o vestido marfim inteiro. Quando são brilhos espalhados (renda, luvas, rosto pálido), o shader os leva ao tom pergaminho, e pedir para escurecer não muda nada: a noiva ficou em 7,6% depois de duas edições, e foi aceita assim.

**Fichas iniciais dos quatro sobreviventes da prancha** (painel "Sobreviventes"). Partiram do que se vê na imagem e foram levadas para o vitoriano pós-apocalíptico depois do primeiro retrato de teste, que saiu com cara de faroeste. Ajustem à vontade:

| Personagem (nome provisório) | Ficha | `[MÃOS]` no retrato-base |
| --- | --- | --- |
| O encapuzado | `a figure of unclear age with a thin build, face hidden in the deep shadow of a tattered dark hooded cloak stitched together from old sackcloth and torn curtain fabric, ragged cloak reaching the ground, pale bony hands wrapped in strips of grimy bandage` | `hands clasped together at the waist` |
| O homem de chapéu | `a tall broad man in his fifties, short dark beard streaked with grey, battered black top hat with a frayed brim, long dark wool greatcoat patched with mismatched leather and stained with soot, torn waistcoat over a collarless shirt, a worn leather belt with small pouches and a coil of rope at the hip, a faded crimson red neckerchief` | `both hands resting on his belt at waist level` |
| A moça de capuz vermelho | `a young woman in her twenties with a slim build, pale tired face with a thin healed scar across one cheek, framed by a frayed crimson red hood and shawl, long dark brown Victorian coat cinched at the waist, torn and mended at the hems, fingerless wool gloves, a scuffed leather satchel over her shoulder` | `one hand holding the strap of her satchel at waist level, the other hand at her side` |
| O velho de terno | `an elderly thin man in his seventies, gaunt face, short grey hair and grey stubble, round wire spectacles with one cracked lens, threadbare dark three-piece suit with patched elbows and a frayed high-collared shirt, a tarnished pocket-watch chain across the waistcoat` | `hands folded in front of his waist` |

Na prancha, o encapuzado tem olhos brilhando. No jogo, isso é uma **variante de sinal**, não o retrato-base: qualquer personagem pode ser impostor em uma run.

### 2. Retrato-base na porta

Proporção **3:4**. É o asset mais importante do jogo.

```
waist-up portrait of [FICHA DO PERSONAGEM], standing still and facing the viewer, centered, camera at eye level, the frame cuts at the waist, both shoulders visible, [MÃOS], neutral expression, soft dim frontal lighting with no strong directional light, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no environment, no cast shadow on the background
```

**O corte é na cintura em todos os retratos.** (Exceção no jogo desde o card #198: a coveira é cortada mais baixo, para a pá aparecer, e ganha altura própria no pipeline para não encolher. O prompt não muda.) O retrato aparece na fresta da porta sempre no mesmo molde; um personagem cortado na coxa pareceria menor que os outros. Por isso `[MÃOS]` põe as mãos na altura da cintura: no primeiro teste, o modelo pedia "mãos visíveis" com os braços caídos, e a IA abriu o quadro até a coxa para mostrá-las.

A luz fica neutra de propósito: a lanterna e o relâmpago são desenhados pelo jogo por cima do retrato. Uma luz forte já pintada na imagem brigaria com eles.

### 3. Variantes por inpainting

Selecione só a área (olhos ou rosto) no retrato-base aprovado e peça a mudança. O resto da imagem fica intacto.

| Variante | Área | O que pedir |
| --- | --- | --- |
| Olhos fechados (piscar) | Olhos | `eyes closed, same face, same lighting` |
| Olho que brilha (sinal) | Olhos | `eyes with a faint dull red glow reflecting lantern light, same face` |
| Sanidade baixa | Rosto | `face subtly wrong: eyes slightly too far apart, mouth slightly too wide, same lighting` |

### 4. Outras poses e reencontros

Anexe o retrato-base aprovado como **referência de personagem**:

- **Midjourney:** referência de personagem (`--cref` no v6, `--oref` no v7);
- **ChatGPT / Gemini:** anexar o retrato-base e começar o prompt com "the same character as in the attached portrait";
- **Stable Diffusion:** IP-Adapter com o retrato-base.

```
the same character as in the attached portrait, [POSE], keep exactly the same clothes, colors and silhouette, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject
```

Poses previstas:

| Situação | [POSE] |
| --- | --- |
| Reencontro de longe | `full body seen from behind, walking away, small in frame` |
| Reencontro hostil | `full body standing still in the distance, face hidden in shadow, head slightly tilted` |
| Reencontro morto | `slumped on the ground against a wall, face turned away, not visible` |
| No refúgio (se o refúgio mostrar os sobreviventes) | `full body sitting on a wooden crate, three-quarter view, calm` |

Prefira poses **sem rosto visível** (de costas, rosto na sombra, virado). O rosto é onde a IA mais erra a consistência, e a silhueta com o detalhe marcante da ficha já basta para o jogador reconhecer a pessoa.

### 5. A mão do jogador

O protagonista é visto em primeira pessoa, e a mão dele aparece na porta (como na prancha 2). Gere uma vez cada gesto, sempre com a mesma luva e manga:

```
first-person view of a right hand and forearm reaching forward from the bottom right of the frame, [worn dark leather glove], sleeve of a dark wool coat, [GESTO: pressing flat against a door / gripping a door handle / holding up a small lantern], isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject
```

## Outros assets

Troque o que está entre colchetes. Monte sempre como: **modelo + estilo-base + negativo**.

### 1. Camadas de cenário para parallax (estilo A)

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

### 2. Item ou equipamento no mundo (estilo A)

Proporção **1:1**.

```
a single [ITEM, ex.: brass echo horn grafted with dark organic roots], three-quarter view, centered, isolated on a solid flat pure green (#00FF00) background, no cast shadow
```

### 3. Criatura (estilo A)

Proporção **3:4**. Criaturas aparecem quase sempre como silhueta na névoa, então a forma importa mais que o detalhe.

```
full-body [CRIATURA, ex.: a gaunt elongated humanoid with too many joints and antler-like growths], standing in profile, readable silhouette, centered, isolated on a solid flat pure green (#00FF00) background
```

### 4. Interface, cartas de enxerto e bestiário (estilo B)

Proporção conforme a peça (carta: **2:3**; ícone: **1:1**; mapa: **4:3**).

```
[PEÇA, ex.: anatomical illustration of a grafted ribcage with red muscle fibers for a card, centered], [vazio para o texto: leave the bottom third empty plain parchment]
```

A IA nunca escreve o texto da carta ou do diário. O espaço fica vazio e o jogo escreve por cima.

### 5. Textura para o interior 3D (estilo próprio)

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

1. Gerem um lote pequeno de teste: o retrato-base de 2 personagens da seção Personagens (com a variante de olhos fechados de cada um), as camadas de uma região e 2 itens. Gerem os 2 retratos também com a **variante pixel art** do estilo A: troque `dark painterly illustration with a gritty, coarse, textured finish` por `painterly pixel art, low-resolution look with visible chunky pixels and ordered dithering`. Depois do pipeline, compara-se qual das duas fica mais fiel às pranchas.
2. Mandem para o Claude. Ele passa pelo pipeline, mede a paleta de cada imagem contra a tabela acima e aponta o que saiu do tom.
3. O que for ajustado volta para este guia, para que ele seja sempre a fonte da verdade do estilo.
