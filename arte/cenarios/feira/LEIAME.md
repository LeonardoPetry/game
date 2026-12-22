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
- **Em uso provisório no jogo (card #48):** as quatro camadas pintadas formam o palco da Feira, em `assets/graphics/stage/feira/`, como arte de teste. A aprovação continua com os dois (#65). Desde o card #184 a estrada e as paradas da Feira são 3D, e só o céu e a camada de longe aparecem no jogo.

# Paradas da Feira (card #59)

Quatro camadas de primeiro plano, uma por parada do protótipo (carrossel, roda-gigante, teatro de máscaras e acampamento), geradas pelo Leonardo em 15/12/2026 no Gemini com os prompts v2 do Matheus. Desta vez **com as pranchas 1 e 2 anexadas**, e também o `ceu_pintado.jpg` e o `longe_pintado.jpg`, para a parada casar com o céu e o fundo que ela divide com as outras. Só a versão pintada. Saíram em 2986×1280, o mesmo tamanho do lote do #36. **Nenhuma está aprovada.** O prompt completo de cada imagem está em `arte/registro.csv`.

**Em uso provisório no jogo (card #55):** o carrossel, o teatro e o acampamento na versão v2 e a roda-gigante na v1 são as vistas das paradas, em `assets/graphics/stop/feira/`, como arte de teste. A aprovação continua com os dois (#65 e #67).

- `originais/parada_<nome>_pintado.jpg`: como o Gemini entregou, com o fundo verde.
- `previa_270px/parada_<nome>_pintado.png`: simulação da camada sozinha. O recorte do verde e a redução para 270 px são do pipeline (`python tools/art_pipeline process scenery ...`). Depois, o fundo recortado vira o tom mais escuro da paleta, como nas prévias do #36, e cada pixel vai para o tom mais próximo da LUT do card #39 (`assets/graphics/palette/`, os 13 tons de base e os 2 vermelhos que ela tinha então), com pontilhado Bayer 4×4 (amplitude de 24 por canal). Por fim, a imagem é ampliada 4× sem suavizar, só para ver na tela. É o método da prévia do `arte/retratos/LEIAME.md` e uma aproximação do shader final (#40, `game/shaders/final.gdshader`), feito depois. O vermelho é o melhor caso: no jogo, o shader só o deixa na camada marcada como destaque, e a prévia o mostra em qualquer lugar.
- `previa_270px/_composicao_parada_<nome>.png`: a parada na frente do `ceu_pintado` e do `longe_pintado`, empilhados em 270 px sem deslocar nenhuma camada (como a `_composicao_pintado.png` do #36). A paleta e o pontilhado são aplicados no quadro já empilhado, como o shader faz no jogo. É a prévia que mostra a parada como ela aparece.

## Medição

Saída do `python tools/art_pipeline report scenery`, que fica a no máximo 0,4 do método da tabela de cima (`tools/art_pipeline/LEIAME.md`). Para comparar, o `perto_pintado.jpg` do #36 dá 8,8 na mesma medição.

| Parada | Distância média | Longe da paleta | Vermelho | Figura |
| --- | --- | --- | --- | --- |
| carrossel | 8,7 | 1,1% | 1,11% | 42% |
| roda-gigante | 6,5 | 0,3% | 0,25% | 30% |
| teatro de máscaras | 6,6 | 0,2% | 0,38% | 43% |
| acampamento | 8,1 | 0,1% | 0,07% | 51% |

## O que o lote mostrou

- **A paleta ficou mais perto que no #36** (6,5 a 8,7, contra 9,1 a 14,7). As pranchas anexadas parecem ser a diferença; o guia já manda anexá-las.
- **O recorte sai limpo** nas quatro, sem contorno verde, inclusive nos raios da roda-gigante, nas varas do carrossel e no varal do acampamento.
- **O "Layout:" do prompt funcionou** em todas: o chão de lama ocupa a faixa de baixo, e as laterais acima do chão ficam vazias, menos no acampamento.
- **O carrossel passa do vermelho do guia** (1,11%, o guia pede menos de 1%). As duas lanternas acesas tingem de vermelho as varas e os cavalos em volta delas.
- **O acampamento descumpre duas regras do guia:**
  - os carroções têm letreiros pintados (ilegíveis, mas são letras), e o guia proíbe texto na imagem;
  - os carroções do fundo, nas duas bordas, saem cinza-claros, como se estivessem atrás de névoa, que o guia também proíbe. Eles ainda são cortados pela borda da imagem, então a camada não tem fim dos lados.

  Pede uma nova geração ou uma edição na mesma conversa.
- **O teatro tem uma tábua solta no chão**, à esquerda do banco. O prompt pedia o chão vazio, porque os achados entram por cima.
- **Na composição, as quatro paradas casam com o céu**: o chão de lama de cada uma fecha a parte de baixo do quadro. A vila da camada de longe, porém, só aparece como uma faixa clara na linha do chão, e no acampamento some quase toda atrás dos carroções. É o mesmo efeito da composição do #36, e quem decide o deslocamento das camadas é o card #48.

# Variações do céu da Feira (card #66)

No #59, as quatro paradas usam o mesmo `ceu_pintado.jpg`, e o céu igual se repete em todas. A Proposta do brainstorm (Custo de arte) dizia que os pontos da mesma região dividem céu e fundo; este lote revisa isso só para o céu. Quatro variações geradas pelo Leonardo em 15/12/2026 no Gemini, com o modelo de céu do guia, as pranchas 1 e 2 anexadas e o `ceu_pintado.jpg` como referência de luz, lua e altura das nuvens. Todas pedem **a mesma noite**: a lua e a luz são as mesmas, e mudam as nuvens e onde a lua está. Saíram em 2986×1280, sem fundo verde (tipo `sky` do pipeline). **Nenhuma está aprovada.** O prompt completo de cada uma está em `arte/registro.csv`.

- `originais/ceu_<variação>_pintado.jpg`: como o Gemini entregou. As variações são `lua_esquerda` (lua baixa à esquerda, meio coberta), `lua_encoberta` (lua escondida, só o brilho nas bordas das nuvens), `rasgo` (lua num rasgo das nuvens, à direita) e `sem_lua` (sem lua, nuvens baixas iluminadas de baixo).
- `previa_270px/ceu_<variação>_pintado.png`: o céu sozinho, no método da prévia das paradas do #59.
- `previa_270px/_composicao_parada_<parada>_ceu_<variação>.png`: cada parada do #59 na frente da variação e do `longe_pintado`, empilhados em 270 px sem deslocar nenhuma camada, com a paleta e o pontilhado aplicados no quadro já empilhado. São as 16 combinações; as `_composicao_parada_<parada>.png` do #59 continuam sendo as do `ceu_pintado`. O script refeito para este lote reproduz pixel a pixel a `_composicao_parada_carrossel.png` e a `parada_teatro_mascaras_pintado.png` do #59.

## Medição

Saída do `python tools/art_pipeline report sky`. A coluna "Vermelho no quadro" conta os pixels nos dois tons de vermelho da LUT na composição, já com a paleta e o pontilhado, e mostra quanto da lua sobra visível atrás das paradas.

| Céu | Distância média | Longe da paleta | Vermelho | Vermelho no quadro (carrossel / roda-gigante / teatro / acampamento) |
| --- | --- | --- | --- | --- |
| `ceu_pintado` (#59) | 9,8 | 0,1% | 0,25% | 0,46 / 0,08 / 0,16 / 0,04% |
| `lua_esquerda` | 8,7 | 0,3% | 0,29% | 0,48 / 0,10 / 0,18 / 0,04% |
| `lua_encoberta` | 8,4 | 0,1% | 0,08% | 0,46 / 0,08 / 0,16 / 0,04% |
| `rasgo` | 7,6 | 0,2% | 0,23% | 0,65 / 0,27 / 0,34 / 0,04% |
| `sem_lua` | 9,1 | 0,0% | 0,17% | 0,46 / 0,08 / 0,16 / 0,04% |

## O que o lote mostrou

- **As quatro passam no guia:** vermelho entre 0,08% e 0,29%, sem chuva, névoa nem texto, e todas mais perto da paleta que o `ceu_pintado`.
- **Só a lua do `rasgo` aparece na composição.** Ela fica na altura das tendas da camada de longe, à direita do centro, e se vê no carrossel, na roda-gigante e no teatro; no acampamento, os carroções a cobrem. A lua do `lua_esquerda`, como a do `ceu_pintado`, fica atrás da camada de longe e do chão, e no quadro essas variações leem como céus sem lua. Se o palco (#48) subir o céu ou descer as camadas, isso muda.
- **O `sem_lua` tem outro acabamento no original:** a pincelada é mais gráfica e a faixa de baixo puxa para ferrugem. Depois da paleta e do pontilhado, a diferença quase some, e ele casa com as paradas como os outros.
- **Falta decidir (os dois):** quantas variações ficam, qual vai em cada parada e se a lua precisa aparecer em alguma.

# Segunda versão de três paradas (card #68)

O lote do #59 deixou três paradas fora do guia (ver "O que o lote mostrou" do #59). Geradas pelo Leonardo em 15/12/2026 no Gemini:

- **acampamento:** geração nova, com o prompt do #59 ajustado: sai o "painted" dos carroções, que puxava os letreiros, e entra uma frase pedindo todos os carroções na mesma distância, escuros, nítidos e inteiros dentro da imagem. As pranchas 1 e 2, o `ceu_pintado.jpg` e o `longe_pintado.jpg` foram anexados, como no #59;
- **carrossel** e **teatro de máscaras:** edição da imagem do #59, anexada sozinha, mudando só o ponto apontado (o brilho vermelho das lanternas; a tábua solta no chão). As pranchas ficaram de fora de propósito: a imagem já tem o estilo, e mais anexos confundem qual imagem editar.

As v1 do #59 continuam no repo. Escolher a v1 ou a v2 de cada parada é do card #67. **Nenhuma está aprovada.** O prompt completo de cada imagem está em `arte/registro.csv`.

- `originais/parada_<nome>_v2_pintado.jpg`: como o Gemini entregou, com o fundo verde, em 2986×1280.
- `previa_270px/parada_<nome>_v2_pintado.png` e `previa_270px/_composicao_parada_<nome>_v2.png`: no mesmo método das prévias do #59, com o `ceu_pintado` e o `longe_pintado` na composição, para comparar direto com a v1.

## Medição

Saída do `python tools/art_pipeline report scenery`, v1 do #59 → v2.

| Parada | Distância média | Longe da paleta | Vermelho | Figura |
| --- | --- | --- | --- | --- |
| carrossel | 8,7 → 7,9 | 1,1 → 0,5% | **1,11 → 0,24%** | 42 → 42% |
| acampamento | 8,1 → 7,6 | 0,1 → 0,0% | 0,07 → 0,05% | 51 → 43% |
| teatro de máscaras | 6,6 → 6,5 | 0,2 → 0,1% | 0,38 → 0,38% | 43 → 43% |

## O que o lote mostrou

- **As três correções pegaram.** O carrossel desce para 0,24% de vermelho, com o vermelho só dentro do vidro das lanternas. O acampamento sai sem letreiros e sem carroções claros de névoa, todos inteiros dentro da imagem (a figura cai de 51% para 43%: nenhum carroção encosta mais nas bordas, e os do fundo saíram menores). No teatro, a tábua do chão sumiu.
- **A edição muda um pouco mais que o pedido.** No carrossel e no teatro, a composição ficou igual, mas o Gemini redesenhou detalhes miúdos: as máscaras do teatro mudaram de expressão, e o banco tombado mexeu poucos pixels. Ninguém nota na prévia em 270 px.
- **O acampamento v2 é mais limpo que as outras paradas:** o traço fica mais de ilustração e o chão perto dos carroções sai mais liso. A luma média da faixa de baixo (46) fica dentro da das outras paradas (33 a 48), então o tom do chão casa; a diferença é de textura.

# O chão da estrada (card #119)

Em pé na cabine, a terra pintada da parada acabava num corte sobre o chão do palco, que era de uma cor só. O Matheus propôs e gerou em 21/12/2026, no Gemini, uma estrada de terra macabra vista de cima (`originais/chao_estrada.jpg`, 1024×1024, prompt em `arte/registro.csv`). Falta o OK do Leonardo.

- **No jogo:** `assets/graphics/stage/feira/ground.png`, feito por `python tools/art_pipeline ground arte/cenarios/feira/originais/chao_estrada.jpg assets/graphics/stage/feira/ground.png`. Sai em cinza e com o contraste reforçado: a cor vem do tom da região e, perto da parada, do tom da terra dela (`game/stage/stage_ground.gdshader`).
- **Medição:** distância 7,1 da paleta, 0,0% longe dela, 0,00% de vermelho, emenda 0,8 (acima de 3 a repetição aparece).
- **Escala:** uma repetição a cada 8 m. O par de sulcos do meio da imagem fica embaixo da carruagem.
- **O que se vê:** da janela e da porta leem bem os sulcos, as raízes e a terra revirada. Os ossos ficam pequenos demais para se reconhecer a essa distância.
- **Pintura de parada nova ou refeita:** rode `python tools/art_pipeline ground-end <pintura.png>` e copie `ground_color` e `earth_height` para o `StopDef`, ou o corte volta. O `test_ground.py` falha se os dois ficarem para trás.
- `previa_270px/_chao_estrada_janela.png`: o jogo, em pé junto da janela, no carrossel.
