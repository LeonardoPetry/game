# A Carruagem — HUD

19 de dez. de 2026 · Leonardo, com o Claude

## Status deste documento

Proposta de HUD do card #103, "feat: HUD redesenhada, só com o que serve à ação do momento". O código entrou numa PR seguinte do mesmo card (branch `feat/103-hud-codigo`), por decisão do Leonardo em 19/12, antes do OK do Matheus: o que ele mudar aqui volta para o código. A seção 11 diz o que entrou e onde o código se afastou do esboço. A seção 10 diz o que a reforma da run vai mudar.

- **Esboço visual:** `arte/interface/referencia/esboco_hud_103.html` abre no navegador sem internet. São 10 pranchas desenhadas sobre quadros reais do jogo, na grade de 480×270 ampliada 3 vezes. A última prancha mostra a porta de hoje, para comparar. No canvas em que o esboço foi feito, o botão **Tweaks** de cada prancha trocava as teclas entre teclado e controle, e algumas pranchas trocavam também a situação: para onde a mira aponta, onde está a lanterna, se o gancho mira ou está preso.
- **Escolhas do Leonardo em 19/12**, à espera do OK do Matheus: voltar ao refúgio só pelo mapa (mudou no card #170: é da corda), botões próprios no controle para Deixar subir e Ignorar, soltar a corda na tecla de levantar e a fonte pixel nesta Proposta. Elas estão marcadas como **Decidido pelo Leonardo** nas seções abaixo. O resto é **Proposta**.
- **Contratos que este documento muda:** a seção 11 de `docs/arquitetura.md` (Entrada) ganha `door_climb` e `door_ignore` na lista das intenções, e eles ganham teclas e botões novos (seção 5). A mudança entra lá como Proposta, nesta mesma PR.

## 1. A HUD de hoje

Inventário de cada tela na `main` em `e785022`:

| Situação | O que aparece | Onde está no código |
| --- | --- | --- |
| Andando | A mira: um ponto que vira uma cruz sobre o que dá para usar, sem dizer o que é. Com nada a usar na cabine, e até abrir o mapa pela primeira vez, "[M] Abrir o mapa". A legenda da jornada (o grito de quem caiu, a fala pelo vidro, o papel que o vento arrasta no acampamento, os dedos de quem espia batendo na moldura de uma janela e o que entra por ela, quem anda no teto e a escotilha forçada, o chamado de quem ficou na porta, o aviso de quem vigia a estrada), baixa no meio | `game/ui/crosshair.gd`, `game/ui/map_hint.gd`, `game/ui/journey_caption.gd` |
| Porta | À direita, as placas Abrir, Deixar subir, Segurar e Ignorar, apagadas quando não servem (Abrir com a cabine cheia, sem dizer por quê). À esquerda, as investigações: a fresta e Erguer a lanterna, esta só com a lanterna na mão. Embaixo à esquerda, o nome, a fala letra por letra, Falar/Continuar e as opções da conversa. No alto, a reação, o ponto sensível e o suspiro. Embaixo à direita, Voltar ao refúgio (some nas paradas). A mãozinha ☞ ao lado da placa em foco | `game/door/door.gd`, `game/door/door.tscn`, `game/ui/plaque_pointer.gd` |
| Porta, numa cena (a saída, o silêncio, segurar) | Só a fala do visitante. As placas e as investigações saem da tela | `door.gd`, `_show_where` |
| Janela | Uma placa no canto: o nome do lugar, Erguer a lanterna (só na mão; apagada depois de usada nesta visita) e uma nota do que o jogador sente | `game/stop/stop.gd` |
| Periscópio | Só o anel da ocular, que fica todo escuro com a lanterna apagada | `game/ui/eyepiece.gd` |
| Escotilha | A placa com o nome do lugar e um botão que muda: Lançar o gancho, Recolher o gancho, Soltar a corda. A nota da mão ferida ou do gancho perdido. Lançar e puxar são o clique em qualquer ponto da vista, sem nada que diga isso | `game/stop/stop.gd`, `game/stop/hook_view.gd` |
| Mapa | A folha nas mãos do jogador, com o nome da região em cima, os lugares e os rumores escritos nela, e Partir (no refúgio) ou Voltar ao refúgio (na região) | `game/map/map.gd`, `game/map/map_sheet.gd`, `game/map/map_paper.gd` |
| Dois na porta (card #196, **Proposta**) | O rosto do segundo aparece na fresta por trás do primeiro, acima do ombro. No alto das investigações, à esquerda, a placa "Ao lado: A mãe" diz quem é e vira para ele, por foco e clique, sem tecla própria. A fresta aberta para um segue aberta para o outro, e a placa dela passa a dizer "Espiar pela fresta". O periscópio do teto mostra só quem está na frente, e o resto da porta é sempre dele |
| Antes da última partida, com quem não sabe que é impostor (card #196, **Proposta**) | Em "Quem vai?", o pedido dele, "Se eu não responder amanhã, não abre.", aparece embaixo da linha com o nome, e a placa dele ganha mais uma opção, Vai embora. Numa run salva antes do #179, que ainda passa a última noite no refúgio, ao puxar a corda em "Passar a noite", a caixa de quem vai mostra o pedido dele, "Se eu não responder amanhã, não abre.", e uma linha com o nome e a placa Fica ou Vai embora. "Terminar a viagem" confirma. Fechar a caixa faz a pergunta voltar no aperto seguinte. Sem ninguém que peça, nada muda |
| Manhã depois da última noite (card #50, **Proposta**) | A tela fica preta de uma vez, e sobe "De manhã": uma linha por pessoa que entrou, com o nome à esquerda e o que foi dela à direita, a cena que o impostor deixou embaixo do nome dele, e a placa "Começar outra viagem" com a tecla de usar. Nem a pausa nem o mapa abrem por cima | `game/refuge/morning.gd` |
| Pausa | O título, o volume (de 0 a 200%) com a aparência padrão do Godot, e Continuar | `game/ui/pause.gd` |

Os problemas que o card quer resolver:

- **Nenhuma tela diz a tecla.** A única dica de tecla é a do mapa, e só a do teclado. Quem joga não sabe que Q ergue a lanterna, que C deixa subir, nem que R levanta.
- **Ações apagadas sem motivo.** Abrir apaga com a cabine cheia, e Erguer a lanterna apagava com a lanterna no gancho, sem dizer por quê (anotado no card).
- **Falas e decisões parecem a mesma coisa.** São botões de texto lado a lado, e Ignorar fica a um aperto de distância de uma fala.
- **A mira não diz o que faz.** A cruz acende, mas não diz se aquilo atende a porta, pega a lanterna ou cobre a janela.
- **A fonte é a padrão do Godot,** lisa, ampliada 3 vezes sobre um mundo de pixels.

## 2. As regras

**Proposta.** Elas saíram da pesquisa de práticas consolidadas feita para o card (jogos de terror em primeira pessoa e jogos de conversa) e valem para toda tela nova:

1. **A tela fica vazia por padrão.** Andando, só a mira. Quando ela aponta para algo usável, acende e mostra a tecla e o verbo: "[E] Atender a porta".
2. **Só aparece o que dá para fazer agora.** O que não serve agora some (a lanterna fora da mão, a investigação já feita). O que existe mas está bloqueado aparece apagado e com o motivo: Abrir com a cabine cheia diz "Cabine cheia (2 de 2)".
3. **Cada tipo de coisa tem um lugar fixo:** as falas embaixo à esquerda, as decisões à direita, o que se investiga no alto à esquerda, a reação do visitante no alto ao centro, e levantar no canto de baixo à direita.
4. **As falas aparecem inteiras, numa lista.** A roda de diálogo ficou de fora: ela serve a um conjunto fixo de ações, não a falas. A paráfrase curta foi o erro que mais se repetiu em Mass Effect, Dragon Age 2 e Fallout 4, e o Starfield voltou à lista. Aqui pesa mais, porque um impostor se reconhece pelo detalhe da fala.
5. **Uma decisão sem volta nunca fica na lista das falas.** Ela tem outra forma (a placa de madeira), outro lugar (a direita) e a própria tecla.
6. **A tecla mostrada é a do último aparelho usado,** teclado ou controle (seção 6).
7. **O texto é legível:** a legenda tem fundo escuro e no máximo 2 linhas, e o corpo da letra tem 7 px ou mais na grade de 480×270.
8. **O que já está no mundo fica no mundo:** o óleo na chama, a lanterna na mão, a paciência nos suspiros. Nenhuma barra. Isso segue o "o preço nunca aparece" do brainstorm (Matheus, 15/12).
9. **Todos os controles ficam na pausa,** para consulta.

## 3. Cada situação

**Proposta**, exceto onde está marcado. Os números de prancha são os do esboço.

| Situação | O que aparece | O que sai em relação a hoje |
| --- | --- | --- |
| Andando (prancha 5) | Só a mira. Sobre algo usável, a cruz e, ao lado, a tecla e o verbo do que ela aponta ("[E] Atender a porta", "[E] Pegar a lanterna"; na escotilha forçada por fora, "[E] Segurar (não solte)", com a tecla apertada). Embaixo à esquerda, a ajuda para quem travou (card #181, **Proposta**; o canto é do card #137): só na primeira expedição, até a segunda partida, e só depois de 50 s sem avançar. Ela diz a tecla e o que leva adiante dali: partir, atender quem bate, escolher a estrada, seguir, voltar ou pescar a página. Some assim que o jogador faz a coisa. Com a lanterna na mão, embaixo à direita, "[Q] Apagar a lanterna" ou "Acender"; a que não acende fica apagada, com "O pavio não pega." (card #92). A legenda da jornada continua baixa no meio | A dica da corda, que ficava na tela desde o começo |
| Sentado no banco ou agachado (card #125) | O mesmo de andando e, embaixo à direita, "[R] Levantar". Com a lanterna na mão, a dica dela vai para o lado, na mesma linha, abaixo da legenda da jornada. De pé, a mira no banco diz "[E] Sentar no banco"; a tecla de agachar só aparece na pausa (regra 1) | — |
| No acampamento do refúgio (card #97) | O mesmo de andando, sem a linha da ajuda: há uma clareira inteira para andar. A mira num tronco diz "[E] Sentar no tronco", e sentado aparece "[R] Levantar". Em quem está sentado no fogo, "[E] Conversar": o nome e uma fala dele, letra a letra, embaixo no meio; apertar de novo completa a fala e depois traz a próxima (card #133, **Proposta**). A primeira fala de cada volta é um rumor, sem nada que o marque (card #130, **Proposta**) | — |
| Alguém no banco (card #162, **Proposta**) | De pé ou sentado ao lado, a mira na pessoa diz "[E] Pedir para vigiar a estrada", e em quem já vigia, "[E] Dispensar da vigia". Só se pede com a estrada livre: com alguém na porta ou no cerco, a mira não oferece a vigia. Dispensar dá sempre. Quem vigia fica com o rosto na porta. A resposta e os avisos são a legenda da jornada, com o nome de quem fala, também sobre o mapa | Dizer se o aviso estava certo |
| Vigiando a estrada (card #158) | Sem ninguém na porta, a mira nela diz "[E] Vigiar a estrada". Com a porta aberta, só "[R] Fechar a porta", embaixo à direita; a tecla de usar também fecha. Sem mira, sem placas e sem dizer a que distância ele está | O cursor e a dica da lanterna |
| Porta, chegada (prancha 2) | À direita, as quatro decisões, sempre na mesma ordem, cada uma com a tecla ao lado: Abrir, Deixar subir, Segurar, Ignorar. No alto à esquerda, as investigações (a fresta; Erguer a lanterna, com Q, só com ela na mão). Embaixo à esquerda, o nome, a fala e Falar com a tecla de usar. Embaixo à direita, "[R] Levantar" | Voltar ao refúgio |
| Porta, conversa (prancha 1) | A lista das opções inteiras sob a fala, a ☞ na que tem o foco. O "…" e o encerrar ficam no fim da lista. A reação no alto ao centro | — |
| Porta, cabine cheia (prancha 3) | Abrir apagado, com o motivo embaixo: "Cabine cheia (2 de 2)". O mesmo para Deixar subir com o estribo cheio | O botão apagado sem motivo |
| Porta, segurar (prancha 4) | Tudo sai, menos a fala do visitante e, no meio, a tecla de segurar grande, batendo, com "Segurar" embaixo e "A porta cede. Aperte sem parar!" no alto. Não aparece nenhum medidor de apertos (o preço nunca aparece) | — |
| Janela (prancha 6) | O nome do lugar no alto à esquerda, "[Q] Erguer a lanterna" (só com ela na mão; a que não acende, uma vez por visita) e "[R] Levantar" | A placa do canto |
| Parada que gira, com a lanterna acesa (card #175, **Proposta**) | O de sempre da janela, do periscópio e da escotilha e, no lugar da nota da mão ferida, "Com a lanterna acesa, nada aqui gira." A nota da mão ferida e a do gancho perdido vêm antes dela | — |
| Periscópio | O anel da ocular, o nome do lugar e, embaixo à direita, "[Mouse] Olhar" (card #109) sobre "[R] Levantar". O esboço não tem prancha própria: segue a da janela | — |
| Janela e periscópio no cerco da Feira (card #49) | O nome do lugar e "[R] Levantar", sem buscas: a multidão tapa a parada. Com a mira num visitante com nome no meio da multidão (o cursor, na janela; o meio da vista, no periscópio, desde o card #109, e no controle), "[E] Chamar à porta", e o rosto mirado acende. A legenda da jornada diz que a multidão cercou a carruagem | As buscas da janela, que não acham nada no cerco |
| Clandestino no teto, pelo periscópio (card #99) | O de sempre do periscópio e, com o meio da lente em quem está agarrado, "[E] Chamar à porta". Antes disso, só a legenda do barulho na cabine. Com a porta na tela, toda legenda da jornada fica embaixo das decisões, à direita, e não por cima da conversa | Que há alguém no teto, ou quem é, antes de o jogador o ver |
| Escotilha, mirando (prancha 7) | O nome do lugar, "[Mouse] Mirar" (o mouse preso, como no periscópio, desde o card #175), "[Clique] Lançar o gancho" e "[R] Levantar", que recolhe o gancho. Ao chegar à escotilha, o gancho já sai mirando, e clareia quando o lançamento pegaria | O botão Lançar/Recolher o gancho |
| Escotilha, corda fora (prancha 7; card #214) | "[Clique] Segure para recolher a corda" e "[R] Soltar a corda". Levantar não aparece enquanto a corda está fora. Quanto falta, o barulho e a tensão se veem no sarilho, no gancho e na corda, sem barra. A nota da mão ferida aparece na hora | A placa Soltar a corda (**Decidido pelo Leonardo** em 19/12) |
| Escotilha, sem gancho | A nota do gancho perdido e "[R] Levantar" | — |
| No teatro, com as três peças (card #179, **Proposta**) | A mira no cartaz diz, uma de cada vez, "[E] Vestir a máscara", "[E] Ler a última fala" e "[E] Amarrar a corda no pano". A última fala sobe na legenda da jornada. Depois, a mira na escotilha diz "[E] Puxar a corda do pano". Quem puxa a corda da janela lê por que a carruagem não anda | — |
| Escotilha, com a corda do pano (card #179, **Proposta**) | "[Mouse] Olhar", "[Clique] Segure para baixar o pano" e "[R] Levantar", que guarda o que desceu. Quanto falta se vê no pano, sem barra | O gancho |
| Fim: o pano desceu (card #180, **Proposta**) | Nada na tela durante a cena, e só a pausa responde. Depois, a tela preta da manhã com "O espetáculo acabou" e o que foi de cada um. Se só havia impostor a bordo, a página não diz quem tomou o lugar do jogador | `game/refuge/curtain_call.gd`, `morning.gd` |
| Derrota: ele levou o jogador (card #160, **Proposta**) | A mesma tela preta da manhã, com "Ele levou você", "O aplauso parou." e a placa "Começar outra viagem". Não diz o que ninguém era | `game/refuge/morning.gd` |
| Mapa (prancha 8) | A mira no prego, à esquerda da porta, diz "[E] Pegar o mapa" (card #170, **Proposta**). A folha sobe nas duas mãos, e a cabine continua em volta; a lanterna que estava na mão desce, ainda acesa (card #137, **Proposta**). A legenda da jornada vai para o alto à direita, fora da folha. Embaixo à direita, "[R] Devolver"; a tecla de usar também devolve. A folha só mostra: nada nela se aperta. O tempo corre, e na estrada o anel anda com a carruagem (card #156, **Proposta**). Cada saída tem a sua folha, inteira desde o refúgio, e a estrada deixada para trás ganha um X. Na região, com a lanterna apagada, a folha fica em branco e diz "Escuro demais para ler." Na última saída, com uma peça do espetáculo na parada, ela diz "A carruagem não anda. Falta uma peça aqui." (card #167, **Proposta**) | Partir, voltar e escolher a estrada, que são das cordas |
| A corda, no refúgio (card #170, **Proposta**) | A mira nela diz "[E] Partir" ou, depois da última expedição, "[E] Passar a noite". Sem nada a responder, a carruagem parte. Com alguém recrutado, abre "Quem vai?" sobre a cabine: uma linha por pessoa, com a placa Dentro, No estribo ou Fica, e quantos cabem (card #133, **Proposta**). Partir confirma, e fechar (R, Esc, B) deixa a carruagem onde está. A última noite sempre pergunta, com a placa "Terminar a viagem" (card #50, **Proposta**). A placa não aceita aperto nos primeiros 0,4 s | — |
| O Apresentador na porta (card #160, **Proposta**) | Embaixo no meio, "Quem vai com ele?": uma placa por pessoa a bordo, com Dentro ou No estribo ao lado, "Se ninguém for, vai você." e "[E] Apontar". A lista abre apagada, e um aperto só vale depois de meio segundo sem nenhum, para quem martelava a tecla de segurar não entregar alguém sem querer. O tempo não aparece em número nem barra: é a mão dele chegando perto. Depois da cena, a legenda diz quem foi | Tudo o mais: o posto, o mapa, as placas, a mira. Só a pausa abre por cima |
| Pausa (prancha 9) | À esquerda, o título, as opções em três colunas (nome, controle, valor): o volume geral, o da música (card #186), o tremor da câmera (card #187, **Proposta**) e a tela cheia, com a tecla dela ao lado do nome; embaixo, Continuar e "Guardar e sair", que volta à tela de começar (card #227, **Proposta**); se a viagem não pôde ser guardada, a placa diz "Não guardou. Sair?" e só o próximo aperto sai, passado um instante para ler; fechar a janela pelo X avisa do mesmo jeito. Com a viagem já encerrada, a placa é só "Sair". O "Sair" da página do fim faz o mesmo com a viagem que não pôde ser apagada: "A viagem ficou guardada. Sair?". À direita, a lista dos controles do aparelho em uso. O nome da linha em foco acende | O controle de volume padrão do Godot |
| Tela de começar (card #227, **Proposta**) | O nome do jogo em texto, "Continuar a viagem" (só com uma guardada), "Começar uma viagem", o volume, a tela cheia e "Fechar o jogo". Começar por cima de uma guardada pergunta antes, com o foco em Voltar. Um save que não se lê é dito na tela, e também o jogo já aberto em outra janela | — |

- **Voltar ao refúgio é da corda** (card #170, **Proposta**), no portão do fim de cada saída. Muda o **Decidido pelo Leonardo** em 19/12, que o deixava só no mapa: o mapa não leva mais a carruagem a lugar nenhum. O motivo de não estar na porta continua: ali a ação do momento é decidir sobre o visitante.
- **Na escotilha, levantar recolhe o gancho.** A manivela do card #214 manteve assim.
- **A fresta não tem tecla própria.** Ela fica por foco e clique, como hoje: no controle, o direcional para a esquerda leva o foco da lista de falas às investigações.

## 4. Onde cada coisa fica

**Proposta.** Posições na grade de 480×270, a mesma do esboço dividida por 3:

| Elemento | Posição | Forma |
| --- | --- | --- |
| Investigações | Alto à esquerda, a 13 px da borda | Placa de madeira do #83 (`assets/graphics/ui/plaque.png`) |
| Reação do visitante | Alto ao centro, a 9 px do topo | Texto com contorno escuro |
| Decisões | Direita, a 13 px da borda, a partir de 96 px do topo, sem passar de 131 px de largura com a tecla (card #141) | Placa de madeira, com a tecla do lado de dentro |
| Fala e opções | Embaixo à esquerda, numa caixa de 240 px de largura com fundo escuro a 80% | Nome, fala, um traço, a lista das opções |
| Levantar | Canto de baixo à direita | A tecla e o verbo, sem placa |
| Mira e o que ela usa | Centro | O ponto ou a cruz; a tecla e o verbo logo abaixo |
| Nome do lugar (parada) | Alto à esquerda | Texto com contorno escuro |

**No código (19/12):** a fonte de 11 px (seção 7) é mais larga que a do esboço, então três números mudaram. As decisões começam a 96 px, não a 77; a reação tem 180 px de largura, no meio; e a caixa da fala tem 240 px, não 213. Assim, as três reações juntas, cada uma em duas linhas, cabem acima das decisões e da caixa da fala (`tests/game/test_door_scene.gd`, `test_the_reactions_stand_apart_from_the_dialogue`).

**Nada das decisões entra na abertura da porta** (card #141, **Proposta**). Na fresta, o rosto do visitante vai até a borda direita da abertura, em x 336 na grade, e é nele que se procuram os sinais. A tecla "Espaço" ao lado de "Segurar a porta" cobria metade dele. Por isso a placa diz só "Segurar", a tecla dela é a barra de espaço desenhada (⎵, card #144) em vez da palavra, que fica na disputa e na pausa, as quatro têm no mínimo 80 px, e o motivo de um lugar cheio cabe em uma linha. Uma tecla ou um texto novo aqui precisa caber nos 131 px (`tests/game/test_door_scene.gd`, `test_the_choices_keep_clear_of_the_door_s_opening`). Alternativa descartada: passar as placas para baixo ou para a esquerda, onde ficam a fala e as investigações.

**A mãozinha ☞ fica ao lado do que a linha mostra** (card #144, **Proposta**), e não na borda da coluna, e também não entra na abertura. A investigação já feita some e o lugar dela fica vazio (Esperar não some, porque pode ser repetido): se as outras subissem, a lanterna pararia embaixo do cursor, e um clique duplo na fresta gastaria paciência.

**A caixa da tecla** é desenhada pelo código na grade, como a mira: um retângulo de cantos levemente arredondados, com borda clara de 1 px e fundo escuro. No controle, os botões de uma letra (A, B, X, Y) ficam num círculo. As cores são as da paleta: borda `#B68F75` e fundo `#110B08`.

## 5. Teclas e botões

A lista completa, como a pausa vai mostrar:

| Ação | Intenção | Teclado e mouse | Controle |
| --- | --- | --- | --- |
| Andar | `move` | W A S D | Analógico esquerdo |
| Olhar | `look` | Mouse | Analógico direito |
| Usar | `interact` | E, clique | A |
| Levantar | `leave_post` | R, clique direito | B, LB |
| Agachar | `crouch` (nova, card #125) | Ctrl | Direcional para baixo |
| Abrir | `door_open` | F | Y |
| Deixar subir | `door_climb` | C | **RT** (novo) |
| Segurar a porta | `door_hold` | Espaço | RB |
| Ignorar | `door_ignore` (nova) | **G** (novo) | **LT** (novo) |
| Acender e apagar a lanterna, andando; erguer, na porta e na janela | `lantern` | Q | X |
| Mirar o gancho | `hook_aim` | Mouse | Analógico direito |
| Lançar o gancho e recolher a corda | `hook_pull` | Clique | RT |
| Pausa | `pause` | Esc | Start |
| Tela cheia (a tecla aparece na linha dela, fora da lista) | `fullscreen` (nova, card #227) | F11, Alt+Enter | — (pela pausa) |

- **Deixar subir e Ignorar ganham botões no controle** (**Decidido pelo Leonardo** em 19/12, que segue a regra 5). O LT é o único botão livre que não se aperta sem querer (o clique do analógico esquerdo escapa ao andar).
  - O RT já lança o gancho e recolhe a corda, mas só na escotilha, e a porta só atende as decisões no posto da porta. Uma batida guarda o gancho e levanta o jogador da escotilha, mesmo com a corda fora (`game/stop/hook_view.gd`, `_refresh`). Ainda assim, o código testa o RT na porta e na escotilha, com o evento entregue pelo motor, e confere que ele nunca deixa ninguém subir fora da porta.
  - Um gatilho manda um evento a cada passo do curso. A porta conta um aperto quando ele passa da zona morta, e outro só depois que ele volta. O Godot não entrega eixo ao `_shortcut_input`, então os gatilhos chegam à porta pelo `_unhandled_input`.
  - Deixar subir fica no gatilho da direita, junto com Abrir (Y) e Segurar (RB): os três agem sobre a porta. Ignorar, que é dar as costas, fica no gatilho da esquerda.
  - Alternativas descartadas: o LB, que já é "sair do posto" (Decidido no #88); o direcional, que move o foco na lista das falas; e manter as duas só pelo foco e o A, que deixa as decisões sem volta mais lentas no controle que no teclado.
- **Ignorar ganha a ação `door_ignore` e a tecla G.** Hoje ele não tem tecla nenhuma. O G fica junto do F e do C, na mão esquerda. Quando as opções de remapear existirem, isso muda sem mexer nas telas (seção 11 da arquitetura).
- **Soltar a corda fica no `leave_post`** (R, clique direito, B e LB) enquanto a corda está fora (**Decidido pelo Leonardo** em 19/12). Assim, "sair do que estou fazendo" é sempre a mesma tecla, em qualquer posto.

## 6. A tecla do último aparelho

**Proposta.**

- A HUD mostra as teclas do aparelho que mandou o último evento: tecla ou clique é o teclado; botão ou eixo do controle, acima da zona morta, é o controle. O jogo começa mostrando o teclado. É o que o selo Steam Deck Verified pede: os ícones na tela são os do aparelho em uso.
- **O nome da tecla sai do InputMap**, nunca escrito na tela. Assim, uma tecla trocada nas opções aparece certa, como o `key_prompt.gd` já faz. No teclado, o nome é o da tecla no layout de quem joga (`DisplayServer.keyboard_get_label_from_physical`): no AZERTY, o W A S D aparece como Z Q S D. "Espaço", "Clique" e "Mouse" são chaves de tradução.
- **No controle, os nomes são os do Xbox** (A, B, X, Y, LB, RB, LT, RT, View, Start) para qualquer controle. Alternativa descartada por ora: ler o modelo pelo `Input.get_joy_name` e mostrar os nomes do PlayStation. Isso fica para quando houver arte de ícones de controle.

## 7. A fonte

**Decidido pelo Leonardo** em 19/12 que a fonte pixel entra nesta Proposta. A escolha da fonte em si é **Proposta**:

- **Pixelify Sans**, a fonte do esboço, com licença SIL Open Font License 1.1, que `docs/brainstorm.md` ("Lançamento e créditos") aceita. Ela entra em `assets/fonts/`, vira a fonte padrão do `game/ui/plaque_theme.tres` e ganha uma linha nos créditos (`creditos/`). Só o peso regular: o foco já se marca pela ☞ e pela cor.
- **Conferido no jogo (19/12):**
  - O traço da letra mede 91 unidades em 1000, então o tamanho em que ele cai inteiro na grade é **11 px**. As maiúsculas ficam com 7 px. No 10, os traços se partem; no 8 e no 9, os acentos somem.
  - **Os acentos são desenhados em meio pixel.** Rasterizada no tamanho da grade, a fonte deixa o agudo com um pixel só: "é" parece "ė". Por isso ela é rasterizada na escala da janela (`oversampling` 0 no import), sem suavização. Cada pixel da letra vira um bloco de 3×3 na janela de 1440×810, e o meio pixel dos acentos aparece. O preço: as letras ficam até 2/3 de pixel fora da grade do mundo, o que não se nota no olho.
  - ç, ã, õ, á, é, í, ó, ú, â, ê, ô, à, o travessão e as reticências estão na fonte e foram vistos na captura da porta.
  - Em inglês, a porta (com a cabine cheia e a conversa aberta) e a pausa cabem na tela (captura de 19/12). A pseudolocalização ainda **não** foi conferida.
- **Antes de entrar, conferir no jogo:**
  - o tamanho em que os pixels da letra caem inteiros na grade de 480×270, com corpo de 7 px ou mais (hoje o tema usa 8);
  - os sinais do português e do inglês: ç, ã, õ, á, é, í, ó, ú, â, ê, ô, à, o travessão e as reticências;
  - o texto mais longo em inglês e na pseudolocalização (seção 10 da arquitetura).
- Se ela falhar em algum desses pontos, a próxima candidata também precisa ser OFL, ter letra de pixel e cobrir o latim estendido. A troca fica só no tema.
- Fontes de reserva para outros alfabetos continuam fora, como diz a seção 10 da arquitetura.

## 8. Arte

**Proposta.** A HUD nova não pede imagem nova. As placas e a ☞ são as do #83. A caixa da tecla, a mira e o fundo da legenda são desenhados pelo código na grade, sem texto em imagem. Por isso o item 3 do card (arte no Gemini) não vira card `arte:`. Ícones de controle desenhados ficam para quando os nomes do PlayStation entrarem (seção 6).

## 9. Fora desta Proposta

Cada um destes tem card próprio ou fica anotado aqui:

- **"fix: a conversa acaba sozinha e não diz o que houve" (#113):** é sobre o que a conversa diz quando acaba, não sobre onde as coisas ficam. A caixa da fala desta Proposta é onde esse aviso vai aparecer.
- **O gancho (#112):** virou manivela no card #214 (linha da escotilha, seção 3).
- **"feat: periscópio por mouse e W A S D" (#109):** entrou em 21/12, com "[Mouse] Olhar" na ocular. A dica fica no canto, e não no meio como a da escotilha: embaixo no meio ela cobriria a vista.
- **"decisão: os diálogos definitivos dos visitantes" (#101):** a lista desta Proposta cabe as poucas opções por fala que o #101 pede.
- **Guardar o volume entre sessões:** continua fora, porque não há arquivo de opções (`game/ui/pause.gd`).
- **Opções de remapear teclas:** continuam fora. A HUD só lê o InputMap.

## 10. O que a reforma da run muda

**Fora do código até os cards entrarem.** A forma nova da run está em `docs/run.md`.

- **O mapa deixa de abrir de qualquer lugar** (**Decidido**, Leonardo, 22/12, card #151). **No código desde o card #170** (**Proposta**): ele é um item, num prego ao lado da porta, e só mostra. Partir, "Quem vai?", voltar ao refúgio e a última noite são das cordas das janelas (seção 3).
- **O cartaz do espetáculo no lugar de uma tela de objetivo** (**Proposta**, card #171): pregado na cabine, com três espaços vazios que as peças preenchem. Nenhum texto de HUD diz o objetivo.
- **A bifurcação** (**Proposta**, no código desde o card #168): a mira na corda ao lado de cada janela mostra a tecla e o verbo, "Virar para este lado" ou, com um caminho só, "Seguir viagem". Na estrada, a corda não responde; no refúgio, no portão do fim e com uma peça a pegar, ver a seção 3. As pistas da estrada ficam no mundo, nunca em ícones na tela.
- **Na segunda saída** (#164), a corda oferece o lampião, a luva ou deixar os dois. O olho fica à esquerda da porta, acima do mapa. As pálpebras se afastam na reverência e a pupila pode seguir o jogador. Na escotilha, o braço se estende ao mirar na reserva de óleo. Na volta do gancho, um brilho corre para o braço e a legenda informa a medida perdida. Dentro da cabine, quando o jogador olha para o braço, ele fecha a mão e a recolhe na madeira (#165).
- **Na volta ao refúgio** (#163), a porta emperra e as tábuas se abrem. A primeira fita aparece em texto por cinco segundos antes de sumir. Depois, a lista mostra cada oferta e pede confirmação pelo nome antes de levar uma pessoa. Quem adia pode passear pelo refúgio. A próxima tentativa de partir mostra a escolha da carruagem e permite mudar de ideia. Sem sobrevivente, o aviso da madeira continua visível. A boca (#218) se abre no piso em frente à porta enquanto a tela está aberta, e a cabeça do jogador baixa até ela. Os sons são os de madeira já presentes no jogo.
- **O Apresentador e a fome não têm medidor** (**Proposta**, cards #157 e #163). É a regra 8: a distância está no aplauso e na poeira da porta.

## 11. Como entra no código

Na PR de código do mesmo card (branch `feat/103-hud-codigo`), nesta ordem:

1. **A fonte,** medida no jogo (seção 7).
2. **As teclas,** num módulo só: o nome de cada ação para o aparelho em uso, e o aparelho do último evento. As telas só perguntam a ele.
3. **A mira** com a tecla e o verbo. A dica de como partir (a do mapa até o card #170, a da corda desde então) está no canto de baixo à esquerda, e desde o card #181 é o último passo da ajuda para quem travou.
4. **A porta:** as teclas nas decisões, o motivo nas placas apagadas, Voltar ao refúgio fora, a tecla grande na disputa e o "Levantar" no canto.
5. **A parada:** a janela, o periscópio e a escotilha sem a placa do canto.
6. **O mapa e a pausa:** a lista dos controles e o volume no tema.
7. **A arquitetura** (seção 11) passa a Decidido com o que entrou.

**O que entrou (19/12):** os itens 1 a 6. O item 7 espera o OK do Matheus: a seção 11 diz que `door_climb` e `door_ignore` estão no código, ainda como Proposta.

- As teclas ficam em `game/ui/input_prompts.gd`, num nó de `Main` que olha todo evento, até na pausa. O aparelho fica numa variável estática, não num autoload. A caixa da tecla é `game/ui/key_cap.gd`, e a tecla com o verbo é `game/ui/key_prompt.gd`.
- Na janela, as buscas (a lanterna) viraram tecla e verbo, mas o texto ainda aceita o clique e o foco do controle. Uma busca feita nesta visita sai da tela. A ocular do periscópio diz "[R] Levantar".
- O "Lançar o gancho" da escotilha virou a tecla de `hook_pull` com o verbo, e o botão de recolher saiu: levantar recolhe. Com a mira guardada pelo Esc, o mesmo clique (ou RT) pega o gancho de novo, e a escotilha diz "[Clique] Pegar o gancho".
- Teclas que não são letra (Espaço, Esc, Enter, as setas) e o direcional do controle vêm de chaves de tradução: a fonte não tem as setas ↑↓←→.
- O B vem antes do LB no `leave_post`, para o controle mostrar "B Levantar".
- Ficou de fora: as teclas nas opções da conversa (o A aperta a que tem o foco, e a ☞ mostra qual é).

Os testes de tela entregam os eventos pelo motor (`SubViewport.push_input(evento, true)`), nunca chamando a função que trata o evento, e testam o RT na porta e na escotilha.
