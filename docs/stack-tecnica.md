# A Carruagem — stack técnica do primeiro protótipo

Dec 14, 2026 · Leonardo, com o Claude

## Status deste documento

Este documento propõe a stack para começar o código. Ele parte do que o brainstorm do Matheus já decidiu (`docs/brainstorm.md`) e do guia de arte (`docs/guia-prompts-arte.md`), e só acrescenta o que falta para o primeiro protótipo: **uma região, a porta e a volta ao refúgio**, como sugere o esboço.

Tudo o que está aqui é **Proposta**, salvo onde diz **Decidido** (que vem do brainstorm). O jeito mais fácil de opinar é comentar na PR, direto na linha.

## O que já vem do brainstorm

- **Decidido:** visual híbrido (interior 3D, exterior em camadas 2D, retratos 2D na porta) com um shader por cima de tudo: render em ~480×270, paleta de ~12 tons, dithering, vermelho reservado, grão e vinheta.
- **Decidido:** arte gerada por IA e padronizada por pipeline; nada de vozes reais.
- **Proposta do brainstorm:** Godot 4.7 com GDScript, GUT para testar as regras, Blender exportando `.glb`, Krita, Laigter, Audacity, Git LFS. Região, sobrevivente, final e números de equilíbrio como arquivos de dados, e um simulador que prova que toda run sorteada é justa.

## O que este documento acrescenta (proposta)

### Imagem

| Tema | Proposta | Por quê |
| --- | --- | --- |
| Renderizador | **Forward+** | A névoa volumétrica e a luz da lanterna são centrais, e só o Forward+ tem névoa volumétrica. O render em 480×270 mantém o custo baixo. O Compatibility fica como plano B para PCs fracos. |
| Baixa resolução | Viewport do projeto em 480×270, esticamento em modo `viewport` com escala inteira, filtro `Nearest` nas texturas 2D e nos materiais 3D | É o jeito mais simples de o 3D, o 2D e a interface saírem no mesmo pixel. |
| Shader final | Um `CanvasLayer` no topo com um shader que lê a tela e converte para a paleta por uma **LUT** (uma textura pequena com os tons) | A LUT sai por script das cores medidas no guia de arte. Trocar um tom não mexe em código. |

**Risco a testar cedo:** texto em 480×270 fica pequeno. O diário e as cartas talvez precisem de uma camada de interface em resolução maior, por cima do shader.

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

## Estrutura do repositório

O projeto Godot fica na raiz do repo:

```
project.godot
addons/gut/          → testes (GUT)
cenas/               → cenas do Godot: carruagem, porta, região, refúgio, interface
sistemas/            → regras puras: porta, sinais, consequências, finais, sorteio
dados/               → Resources (.tres): regiões, visitantes, finais, equilíbrio
graficos/            → arte já processada pelo pipeline, que o jogo usa
audio/               → sons já padronizados
testes/              → testes do GUT
arte/                → originais gerados, arquivos do Krita e arte/registro.csv (do guia)
ferramentas/         → scripts: pipeline de arte, LUT da paleta, padronização de som
creditos/            → origem e licença de cada recurso de terceiros (do brainstorm)
docs/                → documentos de design e planejamento
```

- `arte/`, `ferramentas/` e `docs/` levam um arquivo `.gdignore`, para o Godot não importar os originais em alta resolução nem os scripts.
- `.gitignore` do Godot (`.godot/`) e `.gitattributes` com Git LFS para `png`, `kra`, `blend`, `glb`, `wav` e `ogg`, **antes do primeiro asset**. Migrar para o LFS arquivos que já estão no histórico dá trabalho.

## Fica para depois

- FMOD ou Steam Audio, só se o estéreo não bastar.
- ffmpeg para padronizar os sons, quando eles chegarem.
- CI no GitHub rodando o GUT e o simulador, quando houver regra para testar.

## Em aberto (para combinar)

- [ ] **Dithering em um lugar só.** O guia manda o pipeline converter cada imagem para a paleta com dithering, e o brainstorm põe outro dithering no shader final. A lanterna, o relâmpago e a chuva são aplicados por cima do retrato dentro do jogo, então a imagem seria pontilhada duas vezes. Proposta: o pipeline só recorta, encaixa e reduz (no máximo aproximando o tom), e o dithering acontece só no shader.
- [ ] **Mesmo patch do Godot nos dois PCs.** O PC do Leonardo está na 4.7.2. Patches diferentes fazem o `project.godot` e os imports mudarem a cada commit.
- [ ] **Projeto na raiz ou numa subpasta.** A proposta é a raiz, com as pastas de fora do jogo marcadas com `.gdignore`. Uma subpasta (`jogo/`) deixaria a raiz mais limpa, mas acrescenta um nível em todo caminho.
