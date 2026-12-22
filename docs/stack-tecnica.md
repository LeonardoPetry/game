# A Carruagem — stack técnica do primeiro protótipo

Dec 14, 2026 · Leonardo, com o Claude

## Status deste documento

Este documento propõe a stack para começar o código. Ele parte do que o brainstorm do Matheus já decidiu (`docs/brainstorm.md`) e do guia de arte (`docs/guia-prompts-arte.md`), e só acrescenta o que falta para o primeiro protótipo: **uma região, a porta e a volta ao refúgio**, como sugere o esboço.

Tudo o que está aqui é **Proposta**, salvo onde diz **Decidido** (que vem do brainstorm). O jeito mais fácil de opinar é comentar na PR, direto na linha.

## O que já vem do brainstorm

- **Decidido:** visual híbrido (interior 3D, exterior em camadas 2D, que na Feira virou 3D no card #184, retratos 2D na porta) com um shader por cima de tudo: render em ~480×270, paleta de ~12 tons, dithering, vermelho reservado, grão e vinheta.
- **Decidido:** arte gerada por IA e padronizada por pipeline; nada de vozes reais.
- **Proposta do brainstorm:** Godot 4.7 com GDScript, GUT para testar as regras, Blender exportando `.glb`, Krita, Laigter, Audacity, Git LFS. Região, sobrevivente, final e números de equilíbrio como arquivos de dados, e um simulador que prova que toda run sorteada é justa.
- **Decidido (card #117, Leonardo e Matheus, 19/12):** o Blender exportando `.glb` entrou para a cabine. Os modelos são feitos por script (`tools/blender/`), em tons chapados da paleta do guia, e o shader final dá o grão. Como gerar e as regras dos scripts estão em `tools/blender/LEIAME.md`. **Proposta (card #123, 21/12), à espera do OK do Matheus:** as paredes, a porta, a escotilha e o banco, e o periscópio desde o card #124, ganham por cima do tom uma textura sem cor de madeira, ferro, couro ou latão.

## O que este documento acrescenta (proposta)

### Imagem

| Tema | Proposta | Por quê |
| --- | --- | --- |
| Renderizador | **Forward+** | A névoa volumétrica e a luz da lanterna são centrais, e só o Forward+ tem névoa volumétrica. O render em 480×270 mantém o custo baixo. O Compatibility fica como plano B para PCs fracos. |
| Baixa resolução | O mundo num `SubViewport` de 480×270, ampliado por fator inteiro com filtro `Nearest`; a interface por cima, na mesma grade de pixel | Refinado em `docs/arquitetura.md` ("Imagem em camadas"): o texto longo precisa de uma camada legível, e decidir isso depois mexeria em todas as telas. |
| Shader final | Um shader sobre o mundo que converte para a paleta por uma **LUT** (uma textura pequena com os tons) | A LUT sai por script das cores medidas no guia de arte. Trocar um tom não mexe em código. |

### Regras e dados

| Tema | Proposta | Por quê |
| --- | --- | --- |
| Código das regras | Porta, sinais, consequências e finais em **classes GDScript puras**, separadas das cenas, com GDScript tipado | O GUT e o simulador testam as regras sem abrir o jogo, e as cenas só mostram o que as regras decidem. |
| Sorteio | Um `RandomNumberGenerator` com **seed por run**, gravada no save | Uma run com bug se reproduz pela seed, e o simulador repete runs exatas. |
| Arquivos de dados | **Resources do Godot** (`.tres`), uma classe por tipo: Região, Visitante, Final, Equilíbrio | São tipados, editáveis no inspetor, salvos em texto (o diff na PR fica legível) e não pedem parser. |
| Simulador | Script do Godot rodando sem janela (`--headless`) com as mesmas classes das regras | Uma única fonte da regra. Um simulador à parte, em outra linguagem, divergiria do jogo. |
| Testes | GUT, versão compatível com o Godot 4.7 (a conferir na instalação) | É o que o brainstorm propõe. |

### Som

- Barramentos de áudio do próprio Godot. O barramento da porta ganha um filtro passa-baixa cujo corte abre junto com a fresta: é o abafamento da porta que o brainstorm pede, sem dependência nova.
- Estéreo primeiro, como diz o brainstorm. FMOD ou Steam Audio só se o Vale Mudo não funcionar assim.

### Pipeline de arte

- Script em **Python** (Pillow + numpy), rodando fora do Godot.
- **Recorte por chroma key** do verde #00FF00: o guia já manda gerar tudo em fundo verde chapado, então o rembg vira só plano B.
- Depois do recorte: encaixar no molde de tamanho do tipo de asset e reduzir para a resolução do jogo.
- Feito em `tools/art_pipeline/` (card #41), com os moldes em `moldes.toml` e o modo de usar no `LEIAME.md` de lá.

## Estrutura do repositório

O projeto Godot fica na raiz do repo. A estrutura de pastas está em `docs/arquitetura.md` ("Pastas e nomes"), que substitui a lista que estava aqui.

- `.gitignore` do Godot (`.godot/`) e `.gitattributes` com Git LFS para `png`, `kra`, `blend`, `glb`, `wav` e `ogg`, **antes do primeiro asset**. Migrar para o LFS arquivos que já estão no histórico dá trabalho.

## Fica para depois

- FMOD ou Steam Audio, só se o estéreo não bastar.
- ffmpeg para padronizar os sons, quando eles chegarem.

## Decidido em 14/12/2026 (card #31)

- **Dithering em um lugar só: no shader final.** O guia mandava o pipeline converter cada imagem para a paleta com dithering, e o brainstorm punha outro dithering no shader. A lanterna, o relâmpago e a chuva são aplicados por cima do retrato dentro do jogo, então a imagem seria pontilhada duas vezes. O pipeline só recorta, encaixa e reduz (no máximo aproximando o tom); o guia e o brainstorm foram ajustados.
- **Godot 4.7.2 nos dois PCs e na CI.** Patches diferentes fazem o `project.godot` e os imports mudarem a cada commit. Subir de patch é uma decisão dos dois, feita nos dois PCs e na CI no mesmo dia.
- **Projeto na raiz do repo**, com as pastas de fora do jogo marcadas com `.gdignore` (ver `docs/arquitetura.md`, "Pastas e nomes").
- **Código em inglês**, com o glossário PT → EN de `docs/arquitetura.md`. Textos do jogo e documentos em português.
- **Línguas da primeira versão: `pt_BR` (origem) e `en`.** Outras línguas latinas cabem sem refactor; outros alfabetos ficam para uma decisão futura.
