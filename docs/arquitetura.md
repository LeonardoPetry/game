# A Carruagem — arquitetura da fundação

Dec 14, 2026 · Leonardo, com o Claude

## Status deste documento

Este documento define os **contratos** que todo código do jogo segue. São as escolhas caras de mudar depois: se ficarem para o meio do projeto, viram refactor de tudo o que já existe.

O objetivo é um teste simples. Depois da fundação:

- visitante novo = **dado**;
- final ou consequência nova = **regra em dado**;
- região nova = **dado + arte** (e uma cena só se ela trouxer uma mecânica nova);
- língua nova = **um arquivo de tradução**.

Se um card precisar mexer no núcleo para entregar uma dessas quatro coisas, a fundação falhou, e o certo é corrigir este documento primeiro.

**Decidido** pelos dois em 14/12/2026 (PR #9 e card #31). Mudar um contrato pede uma PR neste documento antes do código. Os contratos que a reforma da run muda, ainda fora do código, estão na seção 17. O código é em inglês; o glossário no fim faz a ponte com os termos do jogo.

## 1. Visão geral

```
 content/ (dados .tres)          i18n/ (traduções)
        │ lidos por                    │
        ▼                              ▼
 core/ (regras puras) ◄── comandos ── game/ (cenas: interior, porta, mapa, parada, refúgio, interface)
        │                              ▲
        ├─► estado da run              │ sinais: "fato registrado", "estado mudou"
        └─► fatos ─────────────────────┘
```

Três camadas, com uma regra de dependência só: **`core/` não conhece `game/`**.

| Camada | O que tem | O que nunca tem |
| --- | --- | --- |
| `content/` | Definições de conteúdo: visitantes, mapas, paradas, achados, regras de consequência, números de equilíbrio | Lógica. Um `.tres` guarda dados, nunca comportamento |
| `core/` | Regras puras em classes `RefCounted`: estado da run, fatos, sorteio, consequências, save | `Node`, árvore de cenas, `Input`, áudio, tempo real, `randf()` global |
| `game/` | Cenas, câmera, shaders, áudio, interface, minijogos | A verdade do jogo. Uma cena nunca guarda estado que as regras precisem |

Por que isso importa: o GUT e o simulador rodam o `core/` inteiro sem abrir o jogo, o save é só o estado do `core/`, e trocar a apresentação (outra câmera, outra interface) não toca em regra nenhuma.

## 2. Regra separada da tela

- **A tela pede, o núcleo decide.** Toda decisão do jogador vira um **comando**: um objeto pequeno de dados (`OpenDoor`, `LetClimb`, `HoldDoor`, `IgnoreVisitor`, `Investigate`, `TravelRoad`, `PullHook`, `StoreInHold`…). A cena entrega o comando ao núcleo, e o núcleo valida, aplica as regras, registra os fatos e avisa a tela por sinal.
- **Habilidade é medida na tela, consequência é decidida no núcleo.** No gancho, a cena mede quão bem o jogador mirou e manda esse resultado no comando (`PullHook(quality = 0.8)`). O que vem na corda, o núcleo decide com o sorteio. Na manivela (card #214), a cena toca o ritmo (`game/stop/winch.gd`) e conta ao núcleo só o que tem consequência: o barulho somado (`RattleWinch(steps)`), a corda puxada de volta (`YankRope`) e a corda toda recolhida (`WindIn`). Na porta, segurar contra quem força é uma disputa (card #94): a cena conta quantas vezes o jogador apertou e manda no comando (`HoldDoor(visitor, presses)`), e o núcleo compara com o que aquele visitante exige (`presses_to_hold`, que sobe quanto menos paciente ele é).
- **Estado escondido fica escondido.** Valores que o design quer invisíveis (confiança, consequências acumuladas, óleo exato) só são lidos pelas regras. A tela pergunta ao núcleo **o que o jogador percebe** (o tamanho da chama, se a pessoa na porta respira) e nunca o número. É assim que a fundação protege o princípio "nunca uma barra".
- Comandos também servem ao simulador e aos testes: os dois alimentam o núcleo com a mesma sequência de comandos que um jogador produziria.
- **O tempo também é um comando** (decidido no card #85, no código desde o #87). O relógio corre o tempo todo (a paciência cai e a lanterna acesa gasta óleo), mas o núcleo nunca lê o relógio do sistema: a tela soma o tempo de jogo e o entrega como `PassTime(passos)`, em passos inteiros (por exemplo, décimos de segundo), guardando o resto para o próximo; só a pausa não manda tempo (nem a tela que fecha a run, card #50, nem a cena de quem o Apresentador leva, card #160). Com passos inteiros, uma pergunta feita no instante de um relâmpago cai do mesmo lado em qualquer FPS, e o simulador e os testes continuam reproduzindo uma run só com comandos. Entrar num posto e sair dele também são comandos (`EnterPost(posto)`, `LeavePost`), porque as regras precisam saber onde o jogador estava quando o relâmpago caiu. Um passo é um décimo de segundo (`PassTime.STEPS_PER_SECOND`), e quem soma os quadros é o `GameClock` (`game/clock.gd`), sob o `Main`, que pausa com a árvore. O `PassTime` não grava fato nem sorteia por conta própria, e é o único comando que não dispara `state_changed`: ele chega dez vezes por segundo, e toda tela se redesenha nesse sinal. Os cards que tornam o tempo perceptível avisam a tela quando o que o jogador percebe muda. Desde o card #90, o relâmpago que o tempo alcança cai dentro do `PassTime`: grava o seu fato, sorteia a hora do próximo no gerador do clima e dispara `state_changed`. Cada relâmpago cai na sua vez, então um passo longo traz os mesmos relâmpagos, fatos e sorteios que muitos curtos, em qualquer FPS. Desde o card #92, o `PassTime` também queima o óleo da lanterna acesa e conta o tempo fora, só dentro de uma região (no refúgio ele não gasta nem conta), e avisa a tela quando a chama muda de estado.

## 3. Estado da run

- **Um objeto só**, `RunState`, guarda tudo o que a run sabe: a seed e os geradores, o dia, onde a carruagem está (refúgio, mapa, estrada, parada), o que o mapa já revelou e as anotações de rumor, o óleo e a lanterna (card #92), o conteúdo do porão, os visitantes da run (com a natureza e os sinais sorteados), os moradores do refúgio e o registro de fatos.
- **Definição × instância.** A definição vem de `content/` e nunca muda durante o jogo (`VisitorDef`: retrato, personalidade, falas). A instância vive no `RunState` e guarda o que esta run sorteou e viveu (`VisitorInstance`: natureza, sinais sorteados, onde está, quanta paciência já gastou). O mesmo vale para mapa, parada e achado.
- **O que já aconteceu fica só no registro de fatos.** Os sinais que o jogador já viu são fatos (`tell_seen`), e a instância não guarda uma cópia: as regras de consequência contam fatos, e dois registros do mesmo dado acabam divergindo.
- **O estado guarda ids, nunca referências a recursos.** É isso que deixa o save simples e o conteúdo mudar sem corromper runs.
- **Serializável desde o dia 1:** `to_dict()` e `from_dict()` só com tipos primitivos, mesmo antes de existir a tela de save (ver Save).
- Desde o card #87, o `RunState` guarda a hora do dia (`time_of_day`, em passos desde o começo do dia, zerada a cada dia novo) e o posto em que o jogador está (`post`; andando, nenhum), no save da versão 5. Para trocar de posto, o jogador se levanta primeiro (`LeavePost`).
- Desde o card #90, o `RunState` guarda o clima do dia (`weather`: seco, chuva ou tempestade) e a hora do próximo relâmpago (`next_lightning`, em passos da hora do dia), no save da versão 6. Um save da versão 5 recebe o gerador do clima como uma run nova com a mesma seed o teria, e as regras sorteiam o clima do dia ao carregá-lo.
- Desde o card #91, cada `VisitorInstance` guarda a paciência que o tempo gastou (`worn_steps`, em passos), no save da versão 7. Como a `patience_spent`, ela não volta com um encontro novo. Um save da versão 6 começa com nada gasto pelo tempo.
- Desde o card #94, o `RunState` guarda a hora da próxima batida que uma estrada trouxe (`next_knock`, em passos da hora do dia), no save da versão 8. As batidas vêm das estradas: no começo da run ninguém bate, porque ela começa no refúgio, que é zona segura; até alguém chegar à porta pela primeira vez na run, toda estrada traz alguém, menos a que chega ao cerco, que segura a porta (a batida do prólogo, **Decidido**, Leonardo e Matheus, 22/12, card #134); depois disso, cada estrada sorteia no gerador da porta se traz alguém e quantos segundos depois, com a chance subindo com a medida da expedição e no escuro; nunca bate um segundo sem uma estrada no meio. Viajar, entrar na região ou voltar ao refúgio com alguém batendo grava `visitor_ignored`, e quem foi segurado, ignorado ou foi embora só volta a bater numa expedição seguinte. O dia novo não traz mais ninguém. Um save da versão 7 carrega sem batida a caminho, e quem batia continua batendo, na sua vez.
- Desde o card #96, o gerador da viagem (`RunRngs.JOURNEY`) entra no save da versão 9, e o lugar do visitante ganha `lost`: quem se perdeu do estribo numa estrada sai da run e nunca mais bate. Um save da versão 8 recebe o gerador da viagem como uma run nova com a mesma seed o teria.
- Desde o card #98, o `RunState` guarda se o pano está descido sobre a janela direita (`window_covered`) e o plano do último visitante ignorado que ainda está por vir (`ignored`, `ignored_plan` e `ignored_due`, em passos da hora do dia, como o `next_knock`), no save da versão 11, junto com o gerador do ignorado (`RunRngs.IGNORED`). O plano é campo, e não fato, porque o jogador nunca fica sabendo dele; é um de cada vez, e um mais novo toma o lugar do antigo. Estrada, entrada numa região, refúgio e dia novo o apagam: quem ficou para trás não faz mais nada hoje. Um save da versão 10 abre com a janela descoberta, sem plano, e com o gerador como uma run nova com a mesma seed o teria. Cobrir e descobrir são comandos do núcleo (`CoverWindow`, `UncoverWindow`), porque quem está fora só vê o jogador pela janela descoberta.
- Desde o card #127, o `RunState` guarda também se o pano está descido sobre a janela esquerda (`left_window_covered`), no save da versão 14. Nenhuma regra pergunta por ele: ninguém olha por essa janela, e nada se busca por ela. Os comandos são os mesmos (`CoverWindow` e `UncoverWindow`, com `left`). Um save da versão 13 abre com ela descoberta.
- Desde o card #99, um visitante pode estar no teto (`VisitorInstance.ON_ROOF`), o clandestino, e o `RunState` guarda a hora do próximo barulho dele (`next_noise`, em passos da hora do dia, como o `next_knock`), no save da versão 15, junto com o gerador dele (`RunRngs.STOWAWAY`). Há no máximo um, só numa região: o refúgio e o dia novo o devolvem ao mundo. Subir grava `stowaway_climbed(visitor)`, que nenhuma tela pode mostrar, porque o jogador não sabe; cada barulho grava `stowaway_heard(visitor, noise)`, e a tela mostra só o barulho. O jogador o chama à porta com o comando `CallStowaway`, só do periscópio, numa parada, com a lanterna acesa e ninguém à porta, fora do cerco (`RunRules.can_call_stowaway`); ele toma o lugar da batida que a estrada tenha sorteado, e o encontro é o de sempre (grava `visitor_knocked`). Um save da versão 14 abre sem ninguém no teto, com o gerador como uma run nova com a mesma seed o teria.
- Desde o card #50, a run tem fim: sem expedição sobrando e no refúgio, o comando `SpendLastNight` passa a última noite. Cada impostor que estava no fogo vai para o lugar `lost`, com um humano sorteado entre os que sobraram, e a run grava `run_ended`, sempre o último fato. Daí em diante `RunRules.run_ended()` vale, e o núcleo recusa todo comando, até o tempo. `RunRules.morning()` diz o que foi de cada um que entrou, para a tela (`game/refuge/morning.gd`). O gerador da noite (`RunRngs.NIGHT`) entra no save da versão 16.
- Desde o card #49, o mundo de cada região (`RegionInstance`) guarda a parada do cerco (`siege_stop`), sorteada no gerador da região quando a região tem um `SiegeDef`, no save da versão 12. Se o cerco já começou e quem espera na multidão não é campo: os dois saem dos fatos (`siege_began`, as recusas da expedição) e do lugar de cada visitante. Um save da versão 11 abre as regiões sem parada sorteada, e as regras a sorteiam quando voltam a sortear a região (ao pegar a run, ou ao entrar nela), como uma run nova com a mesma seed a teria.
- Desde o card #92 (Proposta do #85, agora no código), o `RunState` guarda o óleo (`oil`, e em `oil_steps` a parte já queimada do ponto em uso), se o jogador quer a lanterna acesa (`lantern_lit`), se ela está pendurada na janela (`lantern_at_window`), se ela queima a última gota (`last_drop`) e o tempo fora desde o refúgio (`steps_out`, com a parte no escuro em `steps_dark`), no save da versão 13. O óleo é campo porque o gasto por tempo não sai dos fatos. Acender, apagar e tirar da janela são comandos (`LightLantern`, `PutOutLantern`, `TakeLanternDown`) e não gravam fato: nenhuma regra pergunta quantas vezes foi. A lanterna que um impostor apagou não é campo: sai do `lantern_snuffed` desta visita, e `LightLantern` é recusado até a próxima estrada. Um save da versão 12 abre com o óleo por contar (`RunState.OIL_NOT_COUNTED`): as regras, que têm o equilíbrio, contam uma última vez a partir dos fatos, como até ali; as estradas dele valem como iluminadas, e o tempo fora começa do zero.
- Desde o card #156, o `RunState` guarda a estrada em que a carruagem está (`road`, `road_to`, `road_steps`, `road_left` e `road_lit`), no save da versão 17 (seção 17).
- Desde o card #157, o `RunState` guarda onde o Apresentador está (`pursuit`, um objeto `Pursuit` com fase, distância, quanto falta da fase, reverências e se o jogador vigia a estrada), no save desde a versão 18 (seção 17).
- Desde o card #175, o `RunState` guarda quanto o carrossel já girou naquela visita (`turn_steps`, em passos da volta de `StopDef.turn_seconds`), no save da versão 20. O núcleo o avança com o `PassTime`: no escuro ele dá voltas, e com a lanterna acesa só termina a volta em que está e para. O achado que gira (`StopFindDef.turns_in_the_dark`) está à vista desde a chegada e só entra em `finds_to_hook` com a lanterna apagada; nenhuma busca nem relâmpago o entrega. Passar pela frente na hora do lançamento é da tela (`StopView.in_reach`), como a mira.
- Desde o card #162, o `RunState` guarda quem vigia a estrada (`lookout`, um objeto `Lookout` com a pessoa, os passos até a próxima olhada e o que um atrasado viu e ainda não contou), no save da versão 21 (seção 17).
- **Proposta do card #89** (a do #100, ajustada no código): escolher uma opção da conversa na porta é um comando do núcleo (`Choose`) e grava fato; a tela só mostra a fala e as opções que o núcleo devolve. O ponto da conversa não é campo: ele sai dos fatos do encontro (a saudação, e a fala seguinte de cada opção escolhida), o único registro do que foi escolhido. O estado guarda só onde o encontro começa no registro (`VisitorInstance.encounter_from`), no save da versão 10, porque uma opção que não custa paciência não é investigação, e o encontro não pode mais ser contado para trás pelas investigações. Um save da versão 9 recebe a marca na primeira investigação do encontro, onde a conta antiga começava. Descartado: guardar o nó da conversa no estado, uma segunda cópia do que os fatos já dizem.

## 4. Fatos e regras de consequência

O brainstorm já decidiu que finais são regras de dados conferidas em pontos fixos. A fundação generaliza isso para todas as consequências.

- **Fato:** o registro imutável de algo que aconteceu. Ex.: `door_opened(visitor: hat_man, day: 2)`, `find_collected(find: lamp_oil, stop: mill)`, `hook_lost`, `road_travelled`. O registro só cresce; nada apaga um fato.
- Da parada (card #55): `stop_searched(stop, action, saw)` a cada busca, em que `saw` diz se ela tinha a luz de que precisa (card #92: o que uma busca mostrou continua para o gancho quando a luz acaba na mesma visita, e a feita às cegas pode ser refeita com luz), e `find_seen(stop, find)` na primeira vez que uma busca mostra o achado na run.
- Do gancho (cards #56 e #214): `hook_thrown(stop, find)` a cada lançamento, `hook_held(stop, find, by)` quando ele pega e a corda fica fora, com o que há nela (`snag` ou `alive`), `hook_yanked(stop, find)` a cada vez que ela é puxada de volta, `find_collected` ou `hook_released(stop, find)` como desfecho (solto, o achado fica no lugar), e os castigos `hook_lost(stop)`, `hand_hurt(stop)` e `rope_followed(stop, visitor)`. O que o gancho tirou da parada, a corda fora, o gancho perdido e a mão ferida saem desses fatos, sem campo no `RunState`; quanto da corda já veio é da tela, e uma run carregada recomeça a recolher. `find_lost` só existe em saves anteriores ao #214, e neles o achado continua perdido.
- Do óleo (card #57, revisto no #92): nenhum tipo novo. O óleo é campo (seção 3), gasto por estrada, por busca e por tempo, com os custos nos dados (`RoadDef.length`, `BalanceDef`, `InvestigationDef.oil_cost`). O `road_travelled` tem o argumento `lit` (`FactTypes.LIT` ou `DARK`): se a lanterna estava acesa ao sair. A que um impostor apagou na estrada anterior volta a queimar nesta, então conta como acesa.
- Da medida da expedição (card #92): `RunRules.expedition_strain` soma o comprimento das estradas desde o último `refuge_returned` (`BalanceDef.strain_per_length`) e o tempo fora (`strain_per_minute`), e o escuro pesa o que a região diz (`RegionDef.dark_strain_factor`; abaixo de 1, o escuro é o mais seguro). Óleo buscado, dado ou roubado não entra nela. A chance da batida ainda é multiplicada por `RegionDef.dark_knock_factor` quando a lanterna está apagada, no lugar do `knock_dark_factor` que era do equilíbrio.
- Da porta da jornada (card #94): `visitor_climbed(visitor)` quando o jogador deixa o visitante subir no estribo, para viajar fora. Abrir põe o visitante dentro (`door_opened`), e cabem `BalanceDef.inside_room` dentro e `step_room` no estribo, contando só quem embarcou desde a última volta ao refúgio (quem volta fica lá até a fogueira escolher quem viaja); quem força a porta entra mesmo sem lugar. Quem segue a corda do gancho é alguém recusado antes desta expedição, e a corda toma o lugar da batida que a estrada sorteou, e ninguém bate, nem pela corda nem pela estrada, enquanto alguém já está à porta. O dia novo começa um encontro novo para quem continua batendo e não traz ninguém de longe. Segurar a porta grava `door_held`, e a cena que vem depois é da personalidade (`VisitorDef.held_reaction`: `forces`, `sad` ou `blames`). Contra quem força, se o jogador perde a disputa, grava ainda `door_forced`, e o visitante entra, humano ou impostor. O lugar do visitante (`VisitorInstance.place`) ganha `on_step`, ao lado de `outside` (batendo), `inside` e `away`.
- Da viagem (card #96): a cada estrada, quem embarcou nesta expedição pode sofrer algo. Quem viaja no estribo pode se perder, todos com a mesma chance (`BalanceDef.step_loss_*`): o humano grava `visitor_fell(visitor)` (caiu e gritou) e o impostor, `visitor_fled(visitor)` (largou calado), e os dois vão para o lugar `lost`. O impostor que viaja dentro pode fazer uma maldade pequena (`BalanceDef.mischief_*`): `oil_taken(visitor)` tira `mischief_oil` do óleo, sem contar para a medida da expedição, e `lantern_snuffed(visitor)` apaga a lanterna até a próxima estrada. Todas as maldades de uma estrada leem a lanterna e o óleo como a estrada os encontrou: um impostor que apaga a lanterna não escurece a chance do seguinte. Se a estrada não encontrou óleo nem lanterna acesa, nada acontece e nenhum fato é gravado. A lanterna apagada não gasta óleo: a busca com ela naquela parada não é cobrada. As duas maldades contam como escuro para a batida sorteada na mesma estrada. Quem volta ao refúgio não viaja de novo até a fogueira (#97) escolher.
- Da fogueira (card #97): no refúgio, quem entrou pela porta e não se perdeu senta em volta do fogo (`RunRules.at_fire`). Antes de cada expedição, o jogador escolhe para cada um entre ir dentro, ir no estribo ou ficar (`ChooseTraveller(visitor, place)`, com `ChooseTraveller.STAYS` para quem fica), e cada escolha grava `traveller_chosen(visitor, place)`. Quem está no fogo e tem corpo aparece sentado num tronco e fala com o jogador (`game/refuge/fire_circle.gd` e `fire_talk.gd`, card #133): o lugar e as falas (`VisitorDef.fire_lines`) são só da tela, sem fato nem save. A escolha de quem vai aparece ao partir pela corda, por cima da cabine (`game/map/who_goes.gd`). O rumor que cada um conta (card #130) é do núcleo, porque depende da natureza de quem fala: `RunRules.fire_rumor` devolve a chave do texto, sem sorteio, fato nem campo no save. Vale a última escolha desde a volta ao refúgio, e a lotação é a da porta (`inside_room` e `step_room`). Quem fica não viaja e não corre o risco da estrada. Não há campo novo no estado: quem viaja sai dos fatos, como antes. A run sai em `BalanceDef.expeditions` expedições (3 no protótipo), contadas pelos `region_entered`; depois da última, `EnterRegion` é recusado e a carruagem fica no refúgio, onde só resta passar a última noite (card #50).
- Da última noite (card #50): `impostor_revealed(visitor)` e, se havia humano no fogo, `visitor_taken(visitor, by)` logo depois; no fim, `run_ended(ending)` (seção 17). É a primeira vez que uma tela pode contar a natureza de alguém, e só de quem dormiu no refúgio (o `visitor_copied` e o `impostor_unaware`, do card #196, ficam no registro e nenhuma tela os mostra). Antes dela, quem não sabe que é impostor pede que o jogador decida (`RunRules.who_asks`), e o comando `DecideNight(visitor, choice)` grava `night_decided(visitor, choice)`; vale o último. Quem foi mandado embora sai antes da noite e não leva ninguém.
- Das batidas (card #94): `visitor_knocked(visitor)` quando alguém que uma estrada trouxe bate. A primeira da run também grava; só um save de antes do card #134 começa com alguém à porta sem ela.
- Da conversa (card #89): cada opção escolhida grava `question_asked(visitor, question, tone)`, com o id da opção em `question` (o nome é do tempo das perguntas, #79, e fica, porque o conteúdo conta esse fato). Uma opção que custa paciência é a investigação do seu efeito (perguntar, ou esperar no "…") e grava antes o `investigated`; a que não custa não grava `investigated` (a abertura ainda grava `opened_up`). Dar óleo grava `oil_given(visitor, choice)`: o óleo da opção (`ChoiceDef.oil`) sai da lanterna, na hora, e se era o último, a lanterna acesa queima até a carruagem partir (`last_drop`), como na última busca; e o visitante vai embora satisfeito. Ele só volta a bater numa expedição seguinte, como quem foi recusado, mas não foi recusado: a corda do gancho não o traz.
- Da janela (card #98): `visitor_at_window(visitor)` quando o visitante ignorado olha pela janela descoberta e vê o jogador. Na janela coberta ele não acha ninguém e nada é gravado. Olhar o rosto do posto da janela grava os `tell_seen` que a fresta mostraria (as manias do humano também), sem custo de paciência e sem `investigated`; o relâmpago com o jogador na janela acende o rosto, e o `lightning_struck` o nomeia em `visitor`, mas não mostra sinal nenhum: a janela não tem fundo onde uma sombra caia, então os sinais de relâmpago ficam na porta. Esses sinais não contam no N/M da porta nem no simulador (decidido pelo Matheus em 18/12), como o silêncio do #96. Com o pano descido, as buscas tiradas pela janela (as sem posto próprio) e o relâmpago pela janela não veem a parada; o periscópio segue vendo.
- Do cerco da Feira (card #49): `siege_began(stop)` na primeira chegada da run à parada do cerco: a que o mapa marca (`MapDef.besieged`, card #176) ou, num mapa que anda nos dois sentidos, a sorteada com o mundo. Daí até a carruagem sair dali, por uma estrada ou de volta ao refúgio, a multidão cerca a carruagem: esperam nela os visitantes com nome que estão no mundo e não foram recusados nesta expedição (`RunRules.crowd`), e nenhuma outra batida chega (nem a da estrada, nem a do ignorado que esperava para bater de novo); a batida que a estrada até ali sorteou é apagada. O jogador chama um deles à porta com o comando `CallFromCrowd`, só da janela descoberta ou do periscópio e com ninguém à porta, e o encontro é o de sempre (grava `visitor_knocked`). A multidão tapa a parada: ela pode ser olhada (`can_watch_stop`), mas não vasculhada, nem pescada, e o relâmpago a ilumina, com a multidão, sem mostrar achado. O tempo gasta a paciência `BalanceDef.siege_wear_factor` vezes mais rápido, de quem está na porta e de quem espera, contado pelo relógio; quem espera segue o piso de N de quem está longe da porta, com os segundos de porta desse piso contados no passo do cerco. Sair dali grava `visitor_abandoned(visitor)` para cada um que esperava na multidão (quem estava na porta grava `visitor_ignored`, como em qualquer partida); o abandonado conta como recusado e só volta a bater numa expedição seguinte.
- Do clima (card #90): `lightning_struck(post, stop, visitor)` a cada relâmpago que cai, com o posto em que o jogador estava, a parada e o visitante que o clarão mostrou (vazios quando não mostrou nenhum). A tela acende só o que o fato diz, para nunca mostrar um clarão que o núcleo não contou. O que ele mostra vira `find_seen` e `tell_seen`, como numa busca ou numa investigação.
- **Vocabulário fechado:** os tipos de fato ficam listados num arquivo só (`core/facts/fact_types.gd`), com uma linha explicando cada um. Tipo novo pode entrar a qualquer momento; renomear um tipo que o conteúdo já usa, não.
- **Regra de consequência** (`ConsequenceRuleDef`, em dado) tem três partes:
  - **quando** é conferida: um ponto fixo (voltar ao refúgio, entrar na região, começar o dia, chegar a uma parada);
  - **condição:** uma árvore pequena de condições em dado (`AllOf`, `AnyOf`, `Not`, `FactCount(tipo, filtro, comparação, n)`, `StateCheck`), editável no inspetor. Não usamos expressões em texto livre, que não são checadas antes de rodar;
  - **efeito:** registrar um fato, agendar um evento (o impostor que se revela dois dias depois), disparar um aviso ou um final.
- O erro com atraso, os avisos antes do fim e os finais são todos regras dessa forma. Final novo = regra nova em `content/`.

## 5. Dados de conteúdo

- Cada tipo de conteúdo é uma classe `Resource` tipada (`class_name ...Def`) em `content/defs/`, com campos `@export`. Os arquivos `.tres` de cada região ficam em `content/regions/<região>/`; os sinais e as ações de investigação da porta, que valem em todas as regiões (as regras das criaturas são fixas), ficam em `content/door/`.
- **Todo `Def` tem um `id` estável** (`StringName`, minúsculo, com prefixo do tipo: `visitor.hat_man`, `find.lamp_oil`, `stop.feira.well`). O id é o que fatos e saves guardam: **depois que um id é usado, ele nunca é renomeado**. O texto que o jogador vê pode mudar à vontade, porque é chave de tradução (ver seção 10). Exceção: o que só existe dentro do arquivo de outro (`StageLayerDef`, as condições de uma regra, `StopFindDef`, o `StopModelDef` de uma parada, o `VoiceDef` ou o `BodyDef` de um visitante) não tem id próprio.
- **Entre definições**, a referência é direta ao recurso (o Godot rastreia pelo `uid://`, então mover arquivo não quebra). **No estado da run**, só ids.
- **Catálogo:** ao iniciar, um `ContentDB` carrega todas as definições, indexa por id e **valida**: id repetido, referência quebrada, chave de tradução ausente, achado sem formato para o porão. A mesma validação roda no gate (`tools/test.sh`).
- **Mecânica de região por composição.** `RegionDef.mechanic` aponta para uma `RoadMechanicDef` (`SiegeDef` na Feira, o cerco numa parada, no código desde o card #49; depois, `SoundNavigation` no Vale Mudo e `GroundReading` no Charco). Mecânica nova = subclasse nova + a cena dela, sem `if região == ...` espalhado pelo núcleo. O núcleo pergunta o tipo da mecânica (`mechanic is SiegeDef`), nunca o id da região.
- Tipos previstos para o protótipo: `RegionDef`, `StageDef` (céu, camadas, chão e névoa das estradas da região, cards #48 e #119; o do refúgio, `stage.refuge`, fica em `content/refuge/` e não é de nenhuma região, card #127; `in_3d` põe a estrada da região em 3D e deixa pintado só o que está além dela, card #184), `MapDef` (pontos e estradas), `MapNodeDef`, `RoadDef`, `StopDef` (camadas da vista, o tom e a altura da terra na ponta dela, que o chão continua (card #119), e o que pode ser achado, card #55; cada achado da parada é um `StopFindDef`, com o lugar na pintura, a chance e as buscas que o mostram; numa região em 3D a parada tem também um `StopModelDef`, com as peças, as luzes, as chamas e o chão livre, e cada achado diz onde fica nele, em `model_at`, card #184. O que fica ao longo da estrada ainda é código da Feira, `game/stage/road_view.gd`: vira dado quando houver outra região em 3D), `FindDef` (a imagem e, para as paradas em 3D, o modelo; depois, o formato no porão e o que vira no refúgio), `VisitorDef`, `TellDef` (sinal), `InvestigationDef` (ação de investigação e custo), `LineDef` e `ChoiceDef` (a conversa na porta, card #89, no lugar da `QuestionDef` do #79: a `VisitorDef.greeting` é a primeira fala, cada fala tem as partes e as opções, e cada opção leva o texto, o tom, o efeito, o custo de paciência, a condição, se é a abertura, o óleo que dá (só no dar óleo) e a fala seguinte, tudo dentro do `.tres` do visitante. Uma conversa precisa perguntar em algum ponto e oferecer o "…" em toda fala com opções, porque com quem conversa perguntar e esperar só existem nas opções; o catálogo confere. A fala não tem id, como o que só existe dentro do arquivo de outro; a opção tem, porque os fatos a nomeiam, com o prefixo `choice.`, e as perguntas de antes mantêm os ids `question.`. A referência à fala seguinte é direta, então a conversa só anda para a frente: um `.tres` não guarda um laço de recursos. Descartado: o `DialogueDef` da Proposta do #100, um invólucro sem campo próprio), `VoiceDef` (a voz de um visitante: o murmúrio que se repete, gerado pela ferramenta de som, e o volume, guardado dentro do `.tres` dele, cards #46 e #111), `BodyDef` (o corpo 3D de um visitante: o modelo com a pose sentada e as pinturas de olhos abertos e fechados, também dentro do `.tres` dele, card #126), `RumorDef`, `ConsequenceRuleDef`, `BalanceDef` (N e M dos sinais, números do gancho, custos de óleo, teto de castigo).

## 6. Sorteio

- Cada run tem uma **seed** sorteada no início e guardada no estado.
- **Um gerador por sistema**, derivado da seed da run: mundo (o que há em cada ponto, quais rumores são verdadeiros), visitantes (natureza), sinais, porta (quando bate), gancho. Assim, uma chamada aleatória nova num sistema não muda o resultado dos outros, e o simulador continua reproduzindo runs antigas.
- **O mundo da região é sorteado inteiro ao entrar nela**, e não ponto a ponto. Assim o conteúdo de um ponto não depende da ordem em que o jogador visitou os outros.
- Desde o card #90 (decidido no #85), um gerador novo, o do clima (`RunRngs.WEATHER`, o último da lista, para não mudar a semente dos outros), sorteia o clima de cada dia e quando cai cada relâmpago. É do núcleo, e não da tela, porque o relâmpago revela sinais e achados. Ninguém mais sorteia nele: nem a natureza do visitante nem as ações do jogador mudam quando cai um relâmpago.
- Desde o card #96, o gerador da viagem (`RunRngs.JOURNEY`, depois do clima) sorteia o que cada estrada faz a quem viaja junto: quem se perde do estribo e as maldades do impostor de dentro. Cada viajante tira os mesmos dois números, qualquer que seja a natureza ou o lugar, para o que acontece a um nunca depender do que os outros são.
- Desde o card #49, o sorteio do mundo de uma região com `SiegeDef` tira por último, depois dos achados e dos rumores, qual das suas paradas a multidão cerca. Por ser o último número, as seeds de antes sorteiam os mesmos achados e rumores. A posição e o balanço das figuras da multidão na tela são enfeite, com gerador próprio da tela.
- Desde o card #98, o gerador do ignorado (`RunRngs.IGNORED`, depois da viagem) sorteia o que faz quem o jogador ignorou na porta: ir embora, esperar e bater de novo, procurar a janela ou voltar outro dia ressentido (pesos `BalanceDef.ignored_*_weight`), e em quantos segundos. Tira sempre os dois números, qualquer que seja o plano. Sair dirigindo de quem bate não sorteia nada: quem fica para trás só vai embora.
- Desde o card #99, o gerador do clandestino (`RunRngs.STOWAWAY`, depois do ignorado) sorteia se quem foi segurado, ou foi ignorado e iria embora, sobe no teto, e em quantos segundos vem o primeiro barulho: sempre os dois números. Cada barulho tira mais dois: qual é, e quando vem o seguinte.
- Desde o card #50, o gerador da noite (`RunRngs.NIGHT`, depois do clandestino) sorteia quem cada impostor leva na última noite, na ordem dos ids deles. Desde o #180, também quem ele leva quando o pano desce com humano e impostor a bordo.
- Desde o card #157, o gerador do Apresentador (`RunRngs.RINGMASTER`, depois da noite) sorteia quanto ele demora a aparecer e quanto dura cada trégua.
- Desde o card #162, o gerador da vigia (`RunRngs.LOOKOUT`, depois do Apresentador) sorteia cada olhada: se sai errada e se sai atrasada, sempre os dois números, e quando vem a seguinte. A natureza só entra na comparação com a chance, então humano e impostor tiram os mesmos números, no mesmo ritmo.
- Desde o card #196, o gerador das cópias (`RunRngs.COPY`, depois da vigia) sorteia se um humano recusado volta copiado numa expedição seguinte, e os sinais da cópia. É a única vez em que a natureza muda numa run, no máximo uma por run, e fica no fato `visitor_copied`, que nenhuma tela mostra. A memória de quem volta (`RunRules.memory_of`) é lida dos fatos, e a cópia não a tem.
- Desde o card #196, o gerador `RunRngs.UNAWARE` (depois das cópias) sorteia se um impostor que bate, da expedição 2 em diante, não sabe que é um, no máximo um por run. Fica no fato `impostor_unaware`, que nenhuma tela mostra. A natureza segue `impostor` e os sinais aparecem iguais; o que muda é o comportamento, e toda regra em que o impostor age de propósito pergunta `RunRules._harmful`, e não a natureza.
- Desde o card #196, o gerador `RunRngs.PAIR` (depois de quem não sabe) sorteia se uma batida traz dois, e quem é o segundo, no máximo uma vez por run e nunca dois impostores. O da fresta segue em `outside` e o outro fica em `beside`, então `visitor_at_door` continua sendo um só, e nenhum comando além de `TurnTo(visitor)` alcança quem está ao lado. A batida grava `pair_knocked(visitor, beside)`. Qualquer resposta a um grava `left_out(visitor)` do outro, que conta como recusado; ignorar um grava `visitor_ignored` dos dois (`RunRules._leave_out`).
- O estado de cada gerador (`RandomNumberGenerator.state`) vai no save.
- Aleatoriedade só de enfeite (variação de tom de um rangido, gotas de chuva) usa um gerador próprio da tela, que **nunca** afeta regra e não é salvo.

## 7. Fluxo do jogo

- **A carruagem é o palco fixo.** A cena do **interior 3D fica carregada o tempo todo**. O que troca é o lado de fora (o "palco" da estrada, a vista da parada, o refúgio) e as sobreposições de interface (mapa, porão, diário). O jogador só sai da carruagem no refúgio (**Decidido**, Leonardo e Matheus, 21/12, card #97; antes, ele nunca saía): o acampamento 3D é montado em volta da carruagem parada, no mesmo mundo, e ele desce pela porta e volta por ela. Na estrada ele nunca sai. Nas paradas, descer foi aceito (**Decidido**, Matheus, 27/12, card #216), mas na run ainda não acontece: só existe na cena de teste `game/trial/trial.tscn`, que abre o jogo por dentro, segura o relógio e não passa pelo controlador de fluxo. Levar a descida para a run pede o contrato dela nesta seção antes do código. Onde ele anda é só da tela e não entra no save. Uma run carregada no refúgio abre com o jogador na cabine.
- **Um controlador de fluxo** (`game/flow/`) é o único que troca de etapa: prólogo → refúgio → mapa → estrada → parada → volta → refúgio → final. Nenhuma cena troca de etapa por conta própria.
- **A tela de começar** (card #227, **Proposta**) fica em `game/flow/start.tscn`, é a cena em que o jogo abre (`run/main_scene`) e vem **antes** da run: não é etapa e não troca nenhuma. Ela entrega ao `Game` a run guardada (`Game.take_run`), ou o deixa sem run (`Game.leave_run`) para o `game/main.tscn` começar uma, e abre essa cena. A pausa e a página do fim voltam a ela. O `game/main.tscn` aberto direto, como fazem os testes e as ferramentas de captura, continua começando uma run sozinho. Não é a tela de título, que segue congelada (`docs/run.md`, seção 9).
- **A porta é um encontro que interrompe** qualquer etapa da expedição (estrada ou parada) e devolve o jogador ao ponto onde estava.
- **Andar pela cabine e os postos** (decidido no card #85, no código desde o #88). Dentro da cabine o jogador anda com colisão e olha livremente, com uma mira no centro da tela (`game/carriage/cabin_walker.gd`). Cada lugar que se usa parado (porta, janela da direita, periscópio, escotilha do gancho) é um **posto**: mirar nele e usar trava a câmera ali e solta o cursor, e `leave_post` volta a andar (`game/carriage/posts.gd`). **Proposta do card #109**, no código e à espera do OK do Matheus: o periscópio é a exceção, porque o cursor continua preso e o mouse mira a lente. A escotilha também o prende desde o card #175: o mouse mira o gancho. Vigiar a estrada pela porta (card #158) também: não há nada a apontar. O posto atual é estado do núcleo (`EnterPost`, `LeavePost`, seção 2), e não da câmera: quando o núcleo levanta o jogador sozinho (um dia novo, uma run nova), a tela acompanha. Um posto só aceita o jogador enquanto tem uso (a porta com alguém nela ou, sem ninguém, com a estrada atrás à vista, a janela numa parada sem batida, a escotilha com o gancho para lançar) e o levanta quando o uso acaba. Quem julga o uso é a tela: o núcleo só guarda onde o jogador está, porque o simulador não anda. A lanterna na mão também é só da tela, que oferece erguê-la só a quem a carrega (decidido pelo Leonardo em 18/12). O mapa continua uma sobreposição aberta pela tecla, de qualquer lugar, e não tira o jogador do posto (até o card #170: seção 17). A batida não teleporta o jogador para a porta: ele precisa ir até ela.
- **Sentar e agachar** (**Proposta do card #125**, no código e à espera do OK do Matheus): o banco **não é um posto**. Sentado ou agachado, o jogador continua andando para o núcleo, porque nenhuma regra pergunta por isso, como com a lanterna na mão. Quem guarda as duas coisas é o corpo do jogador (`game/carriage/cabin_walker.gd`), e elas não entram no save. Do banco, a mão só alcança o que está perto: era o caso da lanterna no gancho e do pano da janela, que ficaram longe quando a cabine cresceu (card #128). Para ir a um posto o jogador se levanta primeiro, como entre dois postos. Um posto põe de pé quem estava agachado. Se uma regra passar a precisar disso (esconder-se de quem olha pela janela, por exemplo), vira comando e estado numa PR própria.
- **Quem viaja dentro** (**Decidido**, Leonardo e Matheus, 22/12, card #126: é um modelo 3D; o resto é **Proposta** até o playtest) aparece sentado no banco (`game/carriage/bench_riders.gd`). A cena só mostra quem o núcleo diz que está dentro (`RunRules.travellers`), a cada mudança de estado, como no estribo. O lugar de cada um é só da tela e não entra no save. Quem entra pela porta, aceito ou à força, atravessa a cabine num escuro rápido da tela (`game/carriage/way_in_dark.gd`, **Decidido**, Matheus, 26/12, card #215; antes, o retrato andava até o meio da porta e se dissolvia, #115): quando a luz volta, a porta está fechada (no refúgio, segue aberta para o acampamento) e a pessoa já está no banco, a menos que o jogador esteja no lugar dela. O corpo é dado do visitante (`VisitorDef.body`, um `BodyDef`), e o que ele faz sentado nunca pergunta a natureza nem os sinais.
- **A paciência por tempo** (decidida no card #85, no código desde o #91). O `PassTime` gasta a paciência de quem está na porta, em frações de ponto, no ritmo do temperamento (`VisitorDef.seconds_per_patience`). Fora do posto da porta, o tempo para num piso: a paciência que ainda paga as ações de N depois das já feitas no encontro, mais os segundos de porta de cada uma e os da resposta (`BalanceDef.door_seconds_per_action`), calculada do catálogo e das ações, nunca da natureza, para a espera não denunciar o impostor. No posto da porta não há piso, e quem o tempo cansa vai embora; quem esgotou a paciência antes volta numa batida de uma expedição seguinte (card #94) e espera a resposta (o fato `waited_out` vem antes do `visitor_left` ou do `door_forced`). A tela mostra o tempo como suspiros (`RunRules.visitor_sighs`) e, longe da porta, em batidas mais rápidas e fortes. No cerco da Feira (card #49), o tempo gasta mais rápido (`BalanceDef.siege_wear_factor`), também de quem espera na multidão, sempre com o piso de N longe da porta.
- **Autoloads no mínimo:** um `Game` (estado da run, catálogo e entrada dos comandos) e o controlador de fluxo. Autoload novo só com mudança neste documento.

## 8. Save

- O protótipo não tem tela de save, mas o `RunState` **salva e volta igual desde o primeiro commit**, com um teste de ida e volta no gate.
- O arquivo tem `save_version`. Quando o formato mudar, uma função de migração converte a versão anterior, e o teste cobre a migração.
- Formato: texto do próprio Godot (`var_to_str` de um dicionário de tipos primitivos) em `user://`. Não usamos JSON porque o JSON do Godot lê todo número como `float`, o que estragaria a seed de 64 bits.
- **Dois arquivos com papéis diferentes:** o save da run (que um final ruim apaga) e o **perfil** (o que sobrevive entre runs, como o brainstorm decidiu: a galeria de finais e o diário de lore).
- **Quando a run é guardada** (card #227, **Proposta**): o `RunKeeper` (`game/flow/run_keeper.gd`), sob o `Main`, escreve o save a cada 5 segundos em que a run não está como foi guardada (o tempo que passa sozinho conta, embora não emita `state_changed`), e na hora quando o jogador sai pela pausa ou fecha a janela. Uma run que acabou, bem ou mal, apaga o arquivo. O que o disco recusa é tentado de novo, e a tela por onde o jogador sai diz antes que não guardou, também ao fechar a janela: o primeiro pedido avisa, o segundo fecha. Há um save só, sem voltar a um ponto anterior. Começar outra run por cima de uma guardada, ou de um arquivo que não se consegue ler, pede confirmação.
- **As opções são um terceiro arquivo** (card #227, **Proposta**): `user://options.json` (`game/ui/options.gd`), com o volume, a música, o tremor e a tela cheia, para a run que apaga o seu save não levar o volume junto. Os valores moram onde agem (os barramentos, `Nerves.trembles`, `GameWindow.fullscreen`), sem segunda cópia. Arquivo ausente, estragado ou de outra versão deixa o jogo no padrão. É JSON porque não tem inteiro de 64 bits e o parser de JSON não cria objeto nenhum.
- **Uma gravação cortada no meio não perde a run** (card #227, **Proposta**): o save e as opções passam pelo `SafeFile` (`core/save/safe_file.gd`), que escreve um temporário, relê, só então troca, e guarda a gravação anterior até a seguinte. Quem lê fica com a cópia mais nova que estiver inteira. A anterior só entra no lugar de um arquivo danificado, nunca por escolha do jogador, e uma run que acabou apaga todas. Um arquivo recusado vai para `.refused` antes de outro ser escrito. O Godot não força o disco: uma queda de energia segundos depois de duas gravações ainda pode levar as duas.
- **Um jogo aberto por vez grava** (card #227, **Proposta**): o `OneGame` (`game/flow/one_game.gd`) segura um arquivo aberto ao lado do save enquanto o processo vive. A segunda janela diz que o jogo já está aberto, não joga e não grava até a primeira fechar. Vale no Windows, para onde o playtest sai; em outros sistemas um arquivo aberto pode ser apagado, e nenhuma janela é recusada. Duas janelas abertas no mesmo instante, entre uma apagar o arquivo e segurar o seu, também podem passar as duas.
- **Só a tela de começar liga a escrita** (`Options.keep`, `RunKeeper.keep`). Sem ela, nada é lido nem escrito em `user://`: um teste ou uma captura nunca mexe na run nem no volume de quem o roda.

## 9. Imagem em camadas

Esta seção refina a "baixa resolução" de `docs/stack-tecnica.md`. O ponto é decidir agora onde cada coisa é desenhada, porque mover a interface de camada depois mexe em todas as telas.

| Camada | Onde | O que tem |
| --- | --- | --- |
| Mundo | Um `SubViewport` de 480×270 | Interior 3D, palco do lado de fora, retratos na porta, névoa, luz. O shader de paleta, dithering, grão e vinheta é aplicado aqui. |
| Interface | A janela, por cima do mundo, em escala inteira | Placas, porão, diário e o que se lê do mapa (os nomes, os rumores). A folha do mapa e as mãos que a seguram são do mundo (`game/map/map_sheet.gd`, card #137), e a tela escreve por cima delas. A arte segue a mesma grade de pixel do mundo (desenhada em 480×270 e ampliada sem filtro). Texto longo usa uma fonte legível nessa escala. |

- O mundo é mostrado ampliado por um fator inteiro, com filtro `Nearest`.
- **Exceção para tela pequena** (card #227, **Proposta**): onde o fator inteiro ocuparia menos de 85% do lado que limita a imagem (1366×768 daria 2 vezes, metade da área da tela; também 1280×720 e 1280×800), a imagem cresce por uma fração até encostar na tela, sempre em 16:9 e sem cortar nada (`game/ui/game_window.gd`). Nesse caso, o shader final mistura os dois tons vizinhos no pixel de tela que cai na emenda, para toda coluna ter a mesma largura e o pontilhado não virar listras. Com fator inteiro (1920×1080, 2560×1440, 3440×1440 e as outras) nada muda, e o que sobra em volta é preto.
- **Vermelho reservado:** só fica vermelho o que estiver marcado como destaque, numa camada visual própria (`accent`). O shader usa essa marca para deixar o vermelho passar. O contrato é a marca: conteúdo marcado hoje continua certo quando o shader mudar.
  - **Como marcar (card #40):** o conteúdo do jogo se marca sempre por `WorldView.mark_accent(no)` (`game/world_view.gd`); só a cena de ajuste do shader mexe na camada direto, porque ela também tira a marca. Ele põe a camada de render 20 (`accent` nas configurações do projeto) no `VisualInstance3D.layers` em 3D e no `CanvasItem.visibility_layer` em 2D. Em 2D, a camada vai também para todos os pais, porque o Godot só desenha um item num viewport quando o item e todos os pais têm a camada. Um pai que desenha alguma coisa fica marcado junto. O viewport `AccentMask` compartilha o canvas principal e o mundo 3D do `World`, desenha só essa camada e copia as câmeras a cada frame.
  - **O que a máscara não vê:** conteúdo 2D dentro de um `CanvasLayer` sob o `World` (o `ParallaxBackground` é um), porque ele desenha num canvas próprio. O `mark_accent` acusa erro nesse caso. Para parallax, use o `Parallax2D`.
  - **Oclusão:** a máscara desenha só o que está marcado, sem o que está na frente. Uma coisa marcada escondida atrás de outra sem marca ainda marca aqueles pixels, e quem decide ali é a cor de quem está na frente. Na frente de cor da paleta, nada muda; na frente avermelhada, o vermelho aparece onde não devia. Uma peça grande e sem marca que fica na frente de coisas marcadas (parede, porta, barraca) tapa o vermelho de trás com `WorldView.cover_accent(malha)` (card #97): uma cópia da malha que só a câmera da máscara desenha.
  - **A marca permite, a cor decide:** um pixel marcado só fica vermelho quando a cor dele está mais perto dos vermelhos (os acesos e os de sombra) que dos tons de base. Assim, algo sem marca sai marrom, sem vazar vermelho, e um tom de base marcado continua do tom de base. Um marrom escuro puxado para o vermelho, marcado, pode virar vermelho de sombra: marque só a parte que deve ficar vermelha (a chama, não a lanterna inteira).
  - **Ajuste escolhido pelos dois no olho, sobre as artes da Feira (15/12):** tom pela luz, pontilhado Bayer 4×4, grão 0,02 trocando 12 vezes por segundo, vinheta 0,35, com os vermelhos de sombra. Ficam nos parâmetros do material e no `grain_interval` em `game/world_view.tscn`, e a cena `game/shaders/shader_tuning.tscn` mostra o resultado ao lado das pranchas.
- **O casco da carruagem tem camada própria (card #128):** a camada de render 6 (`shell`). O periscópio e a corda da escotilha olham de cima do teto e não a veem, senão o beiral taparia a parada. As outras câmeras veem.
- Presets de importação fixos: texturas 2D com `Nearest` e sem mipmaps. A exceção são os desenhos da folha do mapa (`ink`, `sketch` e `places`, em `assets/graphics/map/`, card #137), com filtro linear e mipmaps: eles são reduzidos ao entrar na folha, e com `Nearest` os traços finos da gravura sumiriam aos pedaços.

## 10. Texto e tradução (i18n)

Pedida desde o início, porque é o refactor mais espalhado que existe: texto fixo no código, frases montadas por pedaços e interface de largura fixa aparecem em todo lugar.

**Línguas.** O português do Brasil (`pt_BR`) é a língua de origem. A primeira versão também sai em inglês (`en`) (decidido no card #31). A fundação já fica pronta para qualquer língua de escrita latina. Línguas com outro alfabeto (chinês, japonês, russo) pedem fonte própria em 480×270 e ficam para uma decisão futura, sem refactor: só fonte e arquivo de tradução.

**Chaves, não frases.**
- Todo texto que o jogador vê é uma **chave de tradução**: `ui.door.open`, `visitor.hat_man.greeting`, `rumor.feira.well.true`. A chave nunca muda; o texto em português vive no arquivo `pt_BR`.
- Os **dados guardam chaves**, nunca texto: a fala de um visitante no `.tres` é `visitor.hat_man.greeting`.
- **Língua de reserva `pt_BR`:** se faltar uma linha em inglês, aparece o português, nunca a chave crua.

**Arquivos.**
- Formato **gettext (`.po`)**, um arquivo por língua em `i18n/` (`pt_BR.po`, `en.po`). Um arquivo por língua faz o diff de cada tradução separado e evita conflitos quando os dois editam ao mesmo tempo, o que uma planilha única não faz. O `.po` também tem comentário para quem traduz, contexto e plural.
- O catálogo de conteúdo (seção 5) confere que toda chave usada existe em `pt_BR`. A falta em `en` vira aviso, e só vira erro quando o inglês entrar no lançamento.

**Regras de escrita.**
- **Nada de montar frase por pedaços.** A ordem das palavras muda entre línguas. Use frases inteiras com marcadores nomeados: `tr("rumor.seen_near").format({"place": tr(place_key)})`.
- **Plural** com `tr_n`, nunca `if n == 1`.
- **Concordância de gênero:** quando a frase muda com o gênero de quem fala ou de quem é citado, escreva uma chave por caso, sem colar artigo e substantivo.
- **Nenhum texto em imagem.** O guia de arte já manda isso. Placas, cartas e diário deixam o espaço vazio, e o motor escreve por cima.

**Interface.**
- Contêineres flexíveis e quebra de linha automática: nada de largura fixa pensada para o português. O inglês costuma ser mais curto, mas o alemão e o francês, mais longos.
- **Pseudolocalização** (já vem no Godot) ligável no modo de depuração: ela alonga os textos e troca letras por acentuadas, mostrando o que corta antes de existir tradução de verdade.
- A fonte cobre o latim estendido desde o início: o próprio português precisa de ç, ã e õ. Fontes de reserva para outros alfabetos ficam no tema, sem mexer nas telas.
- Trocar de língua com o jogo aberto funciona: os controles se traduzem sozinhos, e o texto montado em código se refaz quando a língua muda.

**Regras de design que a tradução impõe.**
- **Sinal não pode depender de trocadilho.** "Fala deslocada" tem que funcionar em qualquer língua: nome errado, fato errado, pergunta respondida antes de ser feita. Nunca um jogo de palavras do português.
- **As vozes sintéticas já são neutras de língua** (murmúrio, sem dublagem). Essa decisão do brainstorm é uma vantagem enorme para traduzir, e a fundação a mantém.

## 11. Entrada

- Ações nomeadas pela **intenção** no InputMap: `move`, `look`, `interact`, `leave_post`, `crouch`, `door_open`, `door_hold`, `lantern`, `hook_aim`, `hook_pull`, `hold_toggle`, `pause`.
- **Andar e os postos** (decidido no card #85, no código desde o #88): `move` (andar) fica no W A S D e no analógico esquerdo; `look` e `hook_aim` saem do W A S D e ficam no mouse e no analógico direito. `leave_post` (sair do posto) fica no clique direito, no R, no LB e no B. `interact` usa o que está na mira enquanto o jogador anda, ou o que está sob o cursor dentro de um posto; vigiando a estrada, fecha a porta (card #158). O periscópio não tem ação própria: é um posto. **Proposta do card #109** (pedido do Leonardo em 19/12), à espera do OK do Matheus: no periscópio, `look` e `move` miram a lente, sem tecla nova, `interact` usa o que está no meio da vista (não há cursor), e a borda da tela não a gira mais. A mira do gancho é igual desde o card #175.
- **Proposta do card #125**, no código e à espera do OK do Matheus: `crouch` (Ctrl e o direcional para baixo) agacha e fica de pé, um aperto para cada. `interact` com a mira no banco senta. `leave_post` levanta do banco e de agachado, além de sair do posto: sair do que se está fazendo é sempre a mesma tecla.
- `lantern` acende e apaga a lanterna na mão de quem anda pela cabine (card #92, Proposta do #85). Na porta ela ergue a lanterna para o visitante e, na janela, a pendura na busca (card #88); erguer também acende. A lanterna pendurada na janela volta para a mão com `interact`.
- No Godot, uma intenção de dois eixos (`move`, `look`, `hook_aim`) vira quatro ações (`look_left`, `look_right`, `look_up`, `look_down`), lidas juntas com `Input.get_vector`. O movimento do mouse na câmera é a única leitura direta de dispositivo.
- **O B do controle é "voltar"** (**Decidido** pelo Leonardo em 18/12, card #102, à espera do OK do Matheus na PR): está no `leave_post` e no `ui_cancel` (com o Esc), então sai do posto e fecha o mapa e a pausa. Até o card #89, na porta, ele fechava antes a lista de perguntas aberta; desde a conversa em árvore não há lista a fechar. Antes ele segurava a porta, que no controle passou para o RB (`door_hold`: Espaço e RB). O porão (`hold_toggle`, que ainda não existe) saiu do RB para o clique do analógico direito, até o card do porão escolher o botão dele.
- **Na porta, o foco começa em perguntar, nunca numa decisão** (**Decidido**, mesmo card e mesma ressalva): `interact`, o Enter e o A apertam o botão em foco, e quem chega à porta com `interact` aperta de novo para falar. Sem perguntar, vai para outra investigação; uma decisão só recebe o foco quando nenhuma investigação está oferecida. **Proposta do card #89**, à espera dos dois: perguntar é a conversa, então o foco começa em Falar, depois fica em Continuar enquanto a fala corre ou falta parte, e então vai para a primeira opção que é uma fala a dizer (senão o "…"), nunca para dar óleo nem para encerrar. Por 0,4 s depois que as opções aparecem, um aperto não escolhe nenhuma, para o aperto que pulou a fala não escolher a opção que recebeu o foco. O clique no visitante (o fundo das placas) começa a conversa e passa as partes, como Falar e Continuar; ele nunca escolhe uma opção.
- **Proposta do card #103** (`docs/hud.md`, seção 5), no código desde a PR do card e à espera do OK do Matheus: as decisões da porta têm, cada uma, a própria intenção e o próprio botão. `door_climb` (Deixar subir: C, que já existia, e o RT) e `door_ignore` (Ignorar, nova: G e LT) entram nesta lista. O RT também é `hook_pull`, que só vale na escotilha. Enquanto a corda está presa, `leave_post` solta a corda. A HUD mostra a tecla de cada ação pelo aparelho do último evento, lendo o nome dela no InputMap (`game/ui/input_prompts.gd`).
- Os eventos de controle valem para qualquer controle (`device = -1`), nunca só para o primeiro conectado.
- Ações de depuração ficam fora da lista das intenções e só funcionam no executável do editor, então ficam só no teclado: `debug_facts` (F3) mostra ou esconde a lista de fatos da porta (card #86).
- `fullscreen` (F11 e Alt+Enter, card #227) liga e desliga a tela cheia sem borda, em qualquer tela. É da janela, e não uma intenção do jogador na run, então também fica fora da lista e só no teclado. No controle, a tela cheia se muda pela linha dela na pausa e na tela de começar.
- **Nenhum código checa tecla ou botão**, só ações.
- Teclado e mouse **e controle** mapeados desde o começo. Custa pouco agora e evita reescrever cada cena depois. Remapear nas opções vira só ler e gravar o InputMap.

## 12. Áudio

Barramentos fixos desde o início:

```
Master
├── Music
├── Exterior   (chuva, vento, criaturas; abafado enquanto não há fresta)
├── Interior   (rangidos, chama, porão)
├── Door       (passa-baixa que abre com a fresta)
│   └── Voices (as falas passam pela porta)
└── UI
```

- Todo som toca num desses barramentos, pelo nome definido num arquivo só. Volume por categoria nas opções vira ajustar barramentos.
- O corte do passa-baixa do `Door` segue o giro da porta (card #46): fechada abafa, a fresta deixa a voz passar, aberta não filtra. Quem gira a porta é a carruagem, que devolve o corte de porta fechada quando sai da árvore.
- O `Exterior` tem o próprio passa-baixa, que segue o mesmo giro (card #189). Com a porta fechada ele abafa menos que a voz (1200 Hz contra 800 Hz, **Proposta** até os dois ouvirem), para os passos no teto e o grito continuarem audíveis. Na escotilha o jogador está com a cabeça para fora, e nada abafa. No refúgio a porta fica aberta, e nada abafa a fogueira nem as conversas. A janela ainda não deixa o som entrar.
- **Os sons do que acontece** (card #138) ficam em `game/sound/game_sounds.gd`: uma tabela com as gravações, o barramento e o volume de cada som, tocada pelos fatos do núcleo e pelo que a carruagem mostra. Som novo entra nessa tabela. Ficam fora dela a batida, que é de cada visitante (`VisitorDef.knock`), os loops das rodas e da multidão, no mesmo arquivo, a fogueira, em `game/refuge/camp.gd`, e o piano, em `game/sound/piano.gd`. Os volumes são Proposta até os dois ouvirem no jogo.
- O que tem lugar na cabine (a porta, o teto, as paredes, a escotilha) e a fogueira tocam em 3D (`AudioStreamPlayer3D`), para o jogador se virar para a batida. O céu e a estrada tocam sem lugar.
- **O piano** (card #186, **Proposta**) fica em `game/sound/piano.gd`, no barramento `Music`: frases com silêncios entre elas na estrada, uma música inteira no refúgio, e nada com alguém na porta, no cerco ou com o carrossel girando. Ele segue só o que o jogador já sabe: a batida, o cerco e onde a carruagem está. O volume da música tem controle próprio na pausa.
- **A trilha da perseguição** (card #185, **Proposta**) fica em `game/sound/chase_music.gd`, no mesmo barramento, e toma o lugar do piano com o Apresentador na estrada. Andando, ela conta a mesma proximidade que o aplauso e fica abaixo dele; na reverência, sem aplauso, continua baixa (`ringmaster_nearness`) (a medição está em `som/musica/LEIAME.md`). Sai com alguém na porta, abaixa para o aviso de quem vigia e para o barulho no teto, e para no próprio fato `ringmaster_reached`.
- **A música do carrossel** (card #182, **Proposta**) fica em `game/stop/carousel_music.gd`, no `Exterior`, e quem a move é o giro que se vê, que segue `RunRules.turn_share`. A valsa dura uma volta exata, e a segunda frase começa com a máscara na frente: dá para mirar no escuro pelo compasso. Ela começa de onde o carrossel está, corrige a diferença entre o relógio do som e o do jogo, cai de tom com o giro e morre com ele. O sinal visual é o próprio giro, com as luzes que ele leva. O piano cala enquanto isso.
- **O que dura o quanto a cena quiser** (card #182): os loops de `GameSounds.LOOPS`, que a cena segura com `hold(som, parte, velocidade)` e solta com 0. São do teatro: o pano que desce, a corda que corre e a plateia, primeiro poucas mãos e depois todas. Os do que acontece uma vez ali estão em `SOUNDS`, como os outros.
- **O som nunca conta o que a tela esconde:** o impostor que se solta, o óleo roubado e o clandestino que sobe não têm som. A batida é de cada visitante (`VisitorDef.knock`), a mesma para o humano e o impostor. Quem tem `last_knock` (card #198) troca para ela no limite da paciência, também nos dois casos.
- **O aplauso do Apresentador** (card #154, Proposta) diz a que distância ele está, por três coisas juntas: volume, brilho e ritmo. Com a porta fechada, o ritmo é o que mais conta. Passa pelo `Door`, porque vem da estrada atrás da porta: abrir a porta deixa todas as palmas mais altas e claras, de propósito, e só o ritmo não muda. Soa igual em qualquer lugar da cabine, para o lugar do jogador não parecer distância dele. Quem bate o ritmo é a perseguição, com `GameSounds.clap` e `seconds_between_claps`. Cada palma sai uma vez só, no sinal `GameSounds.clapped`: é dele que vêm o tremor e a poeira da porta e as mãos da figura na estrada (card #159), para o que se vê e o que se ouve nunca se separarem.
- **O nervosismo do personagem** (card #187) fica em `game/sound/nerves.gd`, no barramento `Interior`: a respiração, depois o coração e por fim um tremor pequeno na câmera. Ele segue só o que o jogador já sabe: o aplauso e a reverência do Apresentador (`ringmaster_nearness`), o escuro com ele atrás, a corda do gancho esticando e o cerco. O Apresentador só assusta quem olha para fora, pela janela ou pela porta, e por alguns segundos depois; sem olhar, só quando ele está perto, e mais baixo (Matheus, 25/12: a perseguição inteira cansava). Nunca reage a um impostor, ao clandestino ou a uma batida. É só da tela: não muda regra nem entra no save. Com alguém na porta a respiração baixa, porque ouvir a do visitante é uma pista. O tremor não vale no periscópio, no gancho nem no cerco, onde o jogador mira, e se desliga na pausa. Os números da perseguição foram aprovados pelos dois no trecho de teste; o do cerco e os de quem não olha são **Proposta**.
- **Os sustos** (cards #207 e #199) ficam em `game/scares/`. Um diretor só (`scares.gd`) os espalha pela run: no máximo um por estrada, nunca o mesmo duas vezes seguidas, estradas inteiras sem nada, e um pouco mais vezes conforme a run avança (decisão do Matheus, 24/12; os números são **Proposta**). São só da tela: fora quem entra pela escotilha quando ninguém segura a tampa (card #200) e o braço que entra pela janela, que apagam a lanterna com o mesmo comando do jogador (card #201, quando quem espia é ignorado por 13 s com a lanterna acesa; a última gota de óleo ele não tira, porque não haveria como reacender), não mudam nada na run; nenhuma regra pergunta por eles, não entram no save e não tiram número de nenhum gerador da run. O que cada estrada tem sai da seed e do número da estrada, então a mesma run assusta nos mesmos lugares. Valem igual para humano e impostor, e nunca acontecem com alguém na porta, no cerco ou com o mapa aberto. Quem viaja no banco também entra nisso (card #202): encara, troca de lugar ou fica de pé, só enquanto o jogador não olha, sem som nem legenda. Quem ficou na porta pode chamar na estrada seguinte (card #204), com a voz sem palavras que já tem e com legenda. A carruagem sente o que vem (card #203): 3,4 s antes de um rosto na janela e de uma batida na porta a madeira range, cai poeira e a chama encolhe, sem dizer o que é nem quem. A hora da batida é do núcleo (`RunRules.seconds_to_knock`) e o aviso a segue: para com o tempo da run, some com a batida desmarcada e toca também com o mapa aberto, porque a batida vem do mesmo jeito. Fora o chamado, o rangido e a mão na moldura da janela, o único som do susto é o respiro do próprio personagem, que deixa o nervosismo alto por alguns segundos; as batidas de quem espia na moldura da janela têm legenda.
- A navegação pelo som (Vale Mudo) entra depois. A estrutura não muda: só os sons de dentro de cada barramento.

## 13. Pastas e nomes

**O que o motor lê segue o idioma do código. O que só pessoas leem fica em português.**

```
project.godot
core/                 regras puras (sem Node): run/, commands/, facts/, rules/, rng/, save/
content/
  defs/               classes de dado (...Def)
  regions/feira/      mapa, paradas, visitantes, rumores e regras da Feira
  refuge/             o que se vê das janelas no refúgio (card #127)
  balance/            números de equilíbrio
  finds/              achados, que podem aparecer em mais de uma região (card #55)
  door/               sinais e ações de investigação da porta, iguais em todas as regiões
game/                 cenas e apresentação: flow/, carriage/, door/, map/, stage/, stop/, refuge/, scares/, ui/, shaders/
assets/               o que o jogo usa, já processado: graphics/ (imagens e os modelos .glb), audio/, fonts/
i18n/                 pt_BR.po, en.po
tests/                GUT: project/ (configurações da fundação), core/, content/, save/, game/; render/ (com janela, card #40), helpers/ e fixtures/ (visitantes e regra de teste, fora do catálogo do jogo, card #82)
simulation/           o simulador (roda sem janela, usa o core/)
tools/                scripts fora do jogo: pipeline de arte, LUT, padronização de som, modelos do Blender (.gdignore)
arte/                 originais gerados, pranchas (referencia/), Krita, registro.csv     (.gdignore)
som/                  gravações brutas (as sílabas) e originais de banco (vozes, sons)   (.gdignore)
creditos/             origem e licença de cada recurso de terceiros                      (.gdignore)
docs/                 design e planejamento                                              (.gdignore)
```

- Esta estrutura substitui a de `docs/stack-tecnica.md`.
- Arquivos em `snake_case`; classes em `PascalCase`; cena e script raiz com o mesmo nome; ids como na seção 5.
- Os arquivos `.uid` que o Godot cria ao lado dos scripts **entram no git**: são eles que mantêm as referências quando um arquivo muda de pasta.

## 14. Qualidade

- **GDScript tipado**, com o aviso de declaração sem tipo (`untyped_declaration`) tratado como erro no projeto.
- **Testes no GUT:**
  - `tests/core/`: cada regra, com seed fixa;
  - `tests/content/`: o catálogo inteiro carrega e valida (ids, referências, chaves de tradução, formatos);
  - `tests/save/`: ida e volta do estado e migrações.
- **Simulador** rodando um lote curto de runs a cada PR, e o lote grande sob demanda.
- **Gate local desde o esqueleto:** o `tools/test.sh` importa o projeto sem janela, roda o GUT, a validação do catálogo, o lote curto do simulador, os testes de render do shader final numa janela (`tests/render/`, card #40: sem janela o Godot não renderiza) e os testes Python dos pipelines de arte (`tools/art_pipeline`, card #41) e de som (`tools/audio_pipeline`, card #38). Quem abre a PR roda o gate e cola o resultado na descrição. A CI do GitHub roda o mesmo script, mas só disparada à mão (card #63, minutos do Actions), usa o mesmo patch do Godot que os dois PCs e pula os testes de render (`RENDER_TESTS=0`), porque o runner não tem tela.

## 15. Como um card novo encaixa

Antes de abrir a PR de qualquer card de código, conferir:

- [ ] **É conteúdo?** Então só mexe em `content/`, `i18n/` e `assets/`. Se precisou tocar no `core/`, pare e reveja.
- [ ] **Mecânica nova?** Regra em `core/` com teste, tipos de fato novos no vocabulário, comandos novos, e a cena só mostra.
- [ ] **Estado novo?** Campo no `RunState`, `to_dict`/`from_dict`, `save_version` aumentado, migração e teste de ida e volta.
- [ ] **Sorteio?** Usa o gerador do seu sistema (ou um novo, derivado da seed).
- [ ] **Texto?** Chaves no `pt_BR.po`, frase inteira, plural com `tr_n`.
- [ ] **Entrada?** Ação nova no InputMap.
- [ ] **Som?** Num barramento que já existe.
- [ ] **Autoload novo ou contrato diferente?** Primeiro uma PR neste documento.

## 16. Fora de propósito

- **ECS, injeção de dependência, sistema de plugins, API de mod, multijogador, C#.** O jogo é pequeno e feito a dois; cada uma dessas coisas custa mais do que devolve.
- **Otimizar cedo.** A 480×270 sobra desempenho. Só medimos quando algo ficar lento de verdade.
- **Um "motor de diálogo" genérico.** As falas são chaves em dados, e o visitante segue as regras da porta. Se um dia faltar, entra como mecânica nova pela seção 15.

## 17. O que a reforma da run muda

**Fora do código até os cards entrarem** (já entraram o da estrada, #156, a perseguição, #157, o que a mostra pela porta, #158 e #159, quem ele leva, #160, a derrota no meio da run e quem vigia a estrada, #162). A forma nova da run está em `docs/run.md`. Esta seção fixa os três contratos que ela muda, antes do código, como manda o card #152. Até cada card entrar, valem as seções acima.

**Decidido** (Leonardo, 22/12, card #151): a run pode acabar em derrota no meio, e o mapa deixa de abrir de qualquer lugar. O resto desta seção é **Proposta**.

### A carruagem na estrada (card #156)

**No código desde o card #156.** Antes dele, `TravelRoad` levava a carruagem na hora, e os 8 s da viagem eram só da tela.

- **Estado:** o `RunState` guarda `road` (o id da estrada; vazio, a carruagem está parada), `road_to` (o destino), `road_steps` (quantos passos a estrada leva), `road_left` (quantos faltam) e `road_lit` (se a lanterna queimava na partida). Até a chegada, `map_node` continua sendo o ponto de onde ela saiu. O destino e a duração são campos para que uma estrada que o conteúdo mudou termine como começou.
- **Tempo:** `TravelRoad` só começa a viagem, e quem a termina é o `PassTime`. A duração é dado (`RoadDef.seconds`, 45 s, **Proposta** para o playtest). O `length` continua sendo o custo em óleo e em medida da expedição. A tela segue o progresso do núcleo (`road_progress`, `road_seconds_left`). Só a saída do refúgio, que não é estrada, continua sendo uma viagem de 8 s apenas da tela.
- **Na estrada, o núcleo recusa** outra `TravelRoad`, `ReturnToRefuge`, `StartNextDay` e tudo o que pede uma parada (buscar, pescar, chamar da multidão ou do teto). A porta e a lanterna funcionam como sempre.

| Na partida | Na chegada |
| --- | --- |
| Quem batia fica para trás, e a multidão, o plano do ignorado e a batida que ainda não caiu acabam | `map_node` vira o destino |
| O óleo do comprimento é gasto, e a primeira batida da run é sorteada (card #181) | Grava `road_travelled`, com os argumentos de sempre, antes do resto |
| Grava `road_taken(road, from, lit)` | Quem se perde do estribo e as maldades de quem viaja dentro |
| | A batida é sorteada, se a estrada já não trouxe a dela, e depois vêm o cerco e as regras de `stop_arrive` |

- **A batida é sorteada na chegada, menos a primeira da run** (card #181). Enquanto ninguém chegou à porta, ela é sorteada na partida e cai na própria estrada, onde não há mais nada a fazer; a chegada dessa estrada não sorteia outra, e quem está batendo atravessa a chegada e continua batendo. Quem embarca no meio dela não entra nos sorteios da chegada (cair do estribo, maldades): paga a partir da estrada seguinte. Se a estrada leva ao cerco, ou a uma parada onde alguém traz uma peça do espetáculo, a primeira batida também espera a chegada. Um save feito antes disso no meio da primeira estrada não tem batida a caminho, e a chegada a sorteia como antes.
- **Por que dois fatos:** o mapa lê `road_travelled` como "a carruagem chegou lá", e gravá-lo na partida revelaria o destino antes da hora. O que lê "partiu" (a lanterna que um impostor apagou e volta a queimar) aceita os dois, e assim os saves antigos, que não têm `road_taken`, continuam certos.
- **O escuro da estrada é o da partida** (`road_lit`), em todos os sorteios dela. Senão, bastaria acender a lanterna no último segundo. Uma lanterna que chega sem óleo conta como escura, seja porque a estrada gastou o resto, seja porque alguém o levou.
- **A parada aparece antes de se chegar a ela.** `stop_in_view`, `plain_finds_in_view` e `crowd_in_view` são só para a tela mostrar a aproximação. Toda regra pergunta por `current_stop`, que é vazio na estrada.
- **A chegada é mais um vencimento do `PassTime`,** ao lado da batida e do relâmpago, e a última num empate. Como ela pode apagar a lanterna no meio do comando, o óleo é contado a cada trecho, e não uma vez por comando. Um passo longo continua igual a muitos curtos.
- **Save:** versão 17. Um save anterior abre com a carruagem parada, sem outra chegada. Ela também oficializa `approach_steps` e `watching_steps` (card #174), que entraram sem versão própria: um save da 16 pode tê-los ou não.
- **A rever no playtest:** a estrada gasta óleo e soma medida duas vezes, pelo comprimento e pelo tempo. Com 45 s, são 2,75 de óleo por trecho aceso de comprimento 1 (2 + 0,75; com os 8 s eram 2,13), numa lanterna de 20, e 2,375 de medida (2 + 0,375; eram 2,07). Os números do `BalanceDef` não mudaram.

**Os mapas de ramos (card #167, no código) não pedem estado novo.** A região tem um mapa por expedição (`RegionDef.map_for`), e qual vale sai da contagem de `region_entered`. Num mapa só de ida (`MapDef.forward_only`) as estradas valem de `from` para `to`, e um ponto de onde a carruagem já saiu nesta expedição não solta outra estrada: o que foi andado e o que ficou riscado (`RunRules.roads_left_behind`) saem dos fatos `road_taken` e `road_travelled`. Por isso o save não mudou de versão. Um save do anel continua: a estrada que não existe mais termina na sua hora, e de um ponto fora do mapa atual, ou de onde ela já tinha saído nesta expedição, a carruagem volta ao refúgio. O `ContentDB` recusa um mapa só de ida que prende a carruagem: ponto sem saída, volta que não passa pela entrada, mais de dois lados. Os pontos e as estradas podem estar em vários mapas da mesma região.

**A bifurcação (cards #167 e #168) também não.** Ela é um ponto do mapa sem parada, onde a carruagem espera a próxima `TravelRoad`. O tempo corre, e o núcleo nunca escolhe sozinho. O trecho curto até ela é uma estrada de `length` 0, que não gasta óleo, não sorteia batida e não derruba ninguém. Sem isso, cada escolha cobraria duas estradas. Os lados (`RunRules.crossroads_at`) são a ordem das estradas no `MapDef`: a primeira que sai do ponto é a da janela esquerda. Por isso não vão no save, e trocar a ordem no arquivo troca os lados. A corda manda a `TravelRoad` de `RunRules.way_by`, e a pista que cada janela mostra é dado da estrada (`RoadDef.sign_model` e `sign_sound`). O `ContentDB` recusa uma bifurcação numa parada, que ocuparia a janela, e uma estrada de bifurcação sem pista com luz.

Descartado: guardar a hora da chegada, como o `next_knock` guarda a da batida. Se algo parar a carruagem no meio do caminho, a hora teria de ser refeita; o que falta, não.

### A perseguição do Apresentador (card #157)

**No código desde o card #157.** Todos os números são **Proposta** para o playtest e ficam no grupo `Pursuit` do `BalanceDef`. A máquina mora em `core/run/pursuit.gd`; o `RunRules` decide quando ele vem, sorteia e grava os fatos.

| Fase | O que avança | O aplauso |
| --- | --- | --- |
| `away` | Nada | Não há |
| `awaited` | A espera até ele aparecer | Não há |
| `coming` | A distância cai um passo por passo de tempo | Pela proximidade (`ringmaster_proximity`, de 0 a 1) |
| `bowing` | Só a reverência | Para |
| `taking` | Só a paciência dele (`pursuit_taking_seconds`, 8 s); o resto da run fica parado | Para |
| `resting` | Só a trégua; depois ele volta da distância normal | Para |

- **O cerco congela tudo,** a reverência e a trégua inclusive, e o aplauso para.
- **Por expedição:** na 1, ele aparece na estrada que volta à entrada do mapa, com o dobro da distância, e nunca chega a menos de `pursuit_first_nearest`. Na 2, aparece na primeira estrada, também com o dobro. Nas duas, uma espera sorteada vem antes. Da 3 em diante, já está lá na partida, à distância normal.
- **Olhar é o comando `WatchRoad`; parar, `StopWatchingRoad`.** Só vale do posto da porta, fora do refúgio, sem ninguém batendo e sem cerco. Quem bate, o cerco e sair do posto encerram o olhar, e ele não volta sozinho. A tela é a do posto da porta sem ninguém nela (card #158, `CabinPosts`): a porta abre, e só 0,6 s depois vai o `WatchRoad`, para o jogador ainda vê-lo andando. O mapa por cima para o olhar, e fechá-lo olha de novo. Quem bate fecha a porta no mesmo quadro, sem mostrar nada do visitante: o rosto é da fresta, que custa paciência.
- **O começo do olhar é que provoca a reverência,** de 14, 10, 6 e 2 s, e a de 2 s se repete. Desviar não a corta, e continuar olhando não a renova. Um olhar que já estava na estrada quando ele aparece, ou volta da trégua, conta.
- **Partir** encerra a reverência, zera a conta e dá uma dianteira, até a distância normal.
- **A figura na estrada** (card #159, `game/carriage/ringmaster_figure.gd`) lê do núcleo a cada quadro a distância em segundos (`ringmaster_seconds`, negativa quando ele não está na estrada) e se ele está curvado. Não guarda nada que o save precise. Curvado com a carruagem andando, ele fica um pouco para trás, no máximo 4 m, e recupera depois: é só da tela.
- **Alcançar** grava `ringmaster_reached` uma vez e abre a escolha de quem vai (abaixo). Num empate com a chegada da carruagem, ele alcança antes, e ela só chega depois da escolha.
- **Na roda-gigante**, esperar custa a distância dele, como em qualquer lugar. A chance do gancho é só a da parada. O ajuste provisório (`StopDef.approach_seconds`), que deixava o gancho mais difícil e o chamava ali já na primeira expedição, saiu com o #160.
- **Save:** versão 18. Quem estava parado na roda fica com os segundos que faltavam, com 10 s no mínimo, menos quem salvou no instante da chegada, que passa aquela visita sem ele. Os outros abrem sem ninguém atrás; da segunda expedição em diante, ele vem na próxima estrada.

### O teatro e os finais (cards #179 e #180)

**No código desde o card #179.** Os números e a ordem das peças são **Proposta** para o playtest.

- **Onde:** a parada com `StopDef.ends_the_show`. Com as três peças (`show_complete`), a carruagem não segue dali (`show_holds_the_carriage`). Sem alguma, o que só acontece num save antigo, a estrada continua valendo e a run acaba pela última noite. Um cerco salvo no teatro, do mapa em anel, também deixa seguir.
- **`SetPiece(piece)`** leva uma peça do cartaz ao palco, na ordem de `RunRules.STAGE_ORDER`: a máscara, a página, a corda. Grava `piece_set(stop, piece)` e não apaga o `find_collected`: o que está no palco sai dos fatos. Só com a porta livre e nada na corda do gancho. Da primeira peça em diante ninguém mais bate, nem o clandestino pode ser chamado do teto.
- **`LowerCurtain(teeth)`** desce o pano pelos dentes da catraca. A tela mede a manivela, como no gancho, e o núcleo guarda quanto desceu em `RunState.curtain` (de 0 a `BalanceDef.curtain_teeth`). Soltar não perde nada; o puxão de volta (`YankRope`) devolve `curtain_yank_teeth` e chama o Apresentador. `RattleWinch` vale como no gancho. Os três só valem no posto do alçapão: olhar a estrada é largar a corda. O pano não repinta as telas a cada dente.
- **O empate:** o último dente acaba a run no próprio comando. O Apresentador só chega por um `PassTime`, que é outro comando. Então vence quem foi aceito primeiro, e, com ele já esperando na carruagem, o pano é recusado até o jogador apontar alguém.
- **Como acaba:** `_end_run` segue sendo o único lugar que acaba a run, e o `run_ended`, o último fato. O pano que cai grava `curtain_fell` e olha quem viaja na carruagem, dentro e no estribo:

| A bordo | Final | O que é gravado antes |
| --- | --- | --- |
| Ninguém, ou só humanos | `curtain` | Nada |
| Humanos e impostores | `curtain` | Cada impostor se revela e leva um humano, sorteado, como na última noite |
| Só impostores | `replaced` | Os impostores se revelam |

- **Quem ficou no refúgio não conta** para o final. A página depois do pano diz que ficou, sem dizer o que é.
- **A plateia** (`RunRules.audience`) é quem embarcou e se perdeu: na estrada, com o Apresentador ou na fome. A tela não diz a natureza de ninguém.
- **Na tela:** `ShowStage` é o palco (peças, pano e plateia), sempre lido do núcleo; `CurtainView` é a corda na manivela do alçapão; `CurtainCall` toca o que se vê depois do pano, e a página do fim (`MorningScreen`) espera por ela. A cena começa no fato, então uma run carregada depois do fim abre direto na página.
- **O som** (Proposta): cada peça posta, a corda e o pano enquanto a manivela anda, o tranco do puxão, e uma plateia que não se vê e aplaude mais quanto mais o pano desce, e cala no último dente.
- **O equilíbrio** do pano contra a perseguição sai de `CurtainSimulator`, e as pontas dele estão no gate.
- **Save:** versão 26. Um save anterior abre com o pano em cima. O `RunSave` recusa peça fora da ordem, pano descido sem a corda no lugar, e pano caído numa run que não acabou por ele. Se o número de dentes mudar entre o save e a abertura, o `RunRules` deixa sempre um por ganhar, ou a run não teria como acabar. Quem vigiava a estrada e vai embora com o pano deixa a vigia no mesmo comando.

### Quem vigia a estrada (card #162)

**No código desde o card #162.** Tudo aqui é **Proposta**; os números ficam no grupo `Lookout` do `BalanceDef`. A contagem mora em `core/run/lookout.gd`, e o `RunRules` decide o que a pessoa vê e erra.

- **`AskLookout(visitor)`** põe na vigia quem viaja dentro e tem as quatro falas dela (`VisitorDef.can_keep_watch`), no lugar de quem estava; `DismissLookout` dispensa. Só se pede com a estrada livre (`road_behind_clear`).
- **Cada olhada** vence no `PassTime` e grava `lookout_told(visitor, sight)`, com `nobody`, `someone` ou `near`. O fato não diz se saiu errada nem atrasada, e o estado também não guarda: nenhuma tela poderia mostrar. Ela não é um `WatchRoad`, então não provoca a reverência.
- **Atrasada** conta depois o que viu antes. Quem ainda não apareceu (`awaited`) é ninguém.
- **Alguém na porta e o cerco tapam a estrada:** o que foi visto se perde, e a próxima olhada recomeça depois. O mesmo vale quando ele leva outra pessoa. Se ele alcança no mesmo passo de uma olhada, ele vem antes.
- **A espera até a próxima olhada continua sem ninguém na vigia,** para que pedir de novo não traga outra mais cedo.
- **A vigia acaba** quando a pessoa é levada, na volta ao refúgio e ao dispensar.
- **Na tela,** quem vigia fica com o rosto na porta (`BenchRiders`), e o aviso é da legenda da jornada: toma o lugar da conversa do banco, espera outra legenda acabar, e some de vez com uma batida, a captura e os outros perigos.
- **Save:** versão 21. Um save anterior abre sem ninguém na vigia.
- **O simulador** (`simulation/lookout_simulator.gd`) confere que a conta de erros de uma expedição inteira não separa impostor de humano. O lote curto está no gate.

Descartado: sortear a natureza do erro quando a pessoa entra (alguém que sempre mente), porque dois avisos conferidos já a entregariam.

### Porão e troca pela página (#177 e #173)

`RunRules._collect_find` entrega a recompensa do gancho, da disputa ou da porta. Cada objeto em `RunState.cargo` guarda o identificador do achado, a parada de origem e o dono, vazio quando desconhecido. A versão 22 do save também guarda `incoming`. Saves anteriores começam sem carga.

Enquanto há um achado pendente, só `DropCargo` avança a partida. O índice -1 deixa o novo achado para trás. Outro índice válido substitui o objeto naquele espaço. A tela reaparece quando a partida é carregada.

Na fresta, `FindDef.page_trade` define a fala para cada tipo de pagamento. A troca remove uma unidade, registra `ITEM_GIVEN` e entrega a página. A fome consulta a carga atual, pois `FIND_COLLECTED` também registra objetos já gastos ou abandonados.

### Fome na volta (#163)

O número de eventos `REGION_ENTERED` identifica a expedição, inclusive quando o jogador volta logo no portão. A região precisa estar ativa antes do retorno. O catálogo da Feira ativa a cobrança com `BalanceDef.first_keepsake`. Uma partida antiga no refúgio não recebe uma cobrança retroativa.

`HUNGER_DUE` guarda expedição, pertence, dono e lugar. `RunRules.hunger` recupera a cobrança aberta no histórico do save 22. `meals()` oferece o pertence reservado, objetos com `feeds_carriage` e quem ainda está em `at_fire()`. A primeira volta oferece só a fita. `meal_order` define a prioridade automática, seguida da ordem dos espaços ou do identificador do visitante.

`FeedCarriage` valida expedição e oferta. Na escolha delegada, o resultado precisa coincidir com o aviso. `CARRIAGE_ATE` registra o objeto ou a pessoa, a origem e o dono. Quem desaparece passa para `LOST` e fica no histórico para o teatro. Sem oferta, confirmar a derrota gera `RUN_ENDED` com `STARVED`. A partida não sai do refúgio nem chega à última noite enquanto houver cobrança.

- **Na tela (#218):** `game/carriage/hungry_mouth.gd` só traduz a cobrança. A boca só fica aberta enquanto a tela da fome está aberta: se o jogador deixa para depois, ela fecha e reabre quando a tela volta. Ela se abre no piso livre em frente à porta, maior a partir da segunda expedição, e morde ao ser alimentada. Enquanto a tela da fome segura a câmera, a cabeça do jogador baixa até ela.

### Enxertos (#164 e #165)

Depois da primeira refeição, ao pedir a segunda saída pela corda, `ChooseGraft` registra `GRAFT_CHOSEN` com `lamp`, `glove` ou `none`. A escolha vale até o fim da partida. Os dois pertences estão na soleira e não ocupam espaço de carga. A oferta é uma etapa da partida, portanto simuladores e partidas antigas podem continuar sem enxerto.

- **Na tela (#165):** `game/carriage/cabin_grafts.gd` só traduz o estado. O olho fica fechado, olha a estrada ou olha o jogador. O gesto do braço ao reter óleo espera o jogador voltar do gancho e olhar para ele.
- O olho usa `_be_seen` na partida pela estrada ou quando o Apresentador aparece enquanto a carruagem ainda viaja. A fresta e o olho compartilham a mesma reverência. `EYE_WATCHED` guarda a ordem de `ROAD_TAKEN` e a direção do olhar. Repetir a mesma estrada gera outra travessia. A direção depende da semente e da travessia, sem consumir sorteios da perseguição.
- A luva libera reservas extras na roda-gigante e no carrossel. `find.reserve` tem quatro medidas e `arm_keeps` igual a uma. A reserva é fixa e não altera os sorteios da Feira. `_finds_at` filtra os alvos antes de mostrar ou aceitar o lançamento. `_collect_find` aplica a retenção e registra `ARM_KEPT` apenas no sucesso. O catálogo rejeita retenção em peças e valores sem saldo para a lanterna.
- O save continua na versão 22. Os fatos reconstituem a escolha e o uso do olho. A carga, o óleo e o registro do achado impedem uma segunda recompensa.

### Quem o Apresentador leva (card #160)

**No código desde o card #160.** Que o jogador escolhe é **Decidido** (#191). O resto é **Proposta**.

- **Enquanto ele espera (`ringmaster_waits`), a run para:** relógio, estrada, óleo, paciência, batida, relâmpago. O núcleo só aceita `PassTime`, que gasta a paciência dele, `PointOut`, e os dois que largam o que o jogador fazia (`LeavePost`, `StopWatchingRoad`). Quem batia continua na porta e o que prendia a corda continua nela: tudo segue de onde parou. A exceção é a disputa de quem força a porta: ela é da tela, os apertos feitos se perdem e ela recomeça do zero.
- **Quem pode ir** é quem viaja no banco ou no estribo (`within_his_reach`). Quem ficou no fogo ou só está na porta, não.
- **`PointOut(visitor)`** põe a pessoa em `lost`, grava `ringmaster_took(visitor, place)` e abre a trégua. O fato é o único registro de quem ele tem, para a plateia do teatro; a expedição é a do `region_entered` anterior.
- **Sem ninguém a bordo, ou se a paciência acaba, ele leva o jogador:** `run_ended(player_taken)`. O último passo ainda é do jogador: a escolha vale enquanto falta um passo, e o `PassTime` que gasta esse passo termina a run.
- **A tela** (`game/ui/point_out.gd`) abre pelo estado, então um save no meio da escolha abre nela. A cena da captura dispara pelo fato, então não toca de novo ao carregar. Só a primeira captura da run toma a câmera, as outras são um apagão breve. O relógio espera nos dois casos, e a legenda diz quem foi quando a luz volta.
- **Um quadro longo não escolhe pelo jogador** (`game/clock.gd`): o quadro em que ele chega acaba ali, e cada quadro durante a espera gasta no máximo 0,25 s da paciência. O núcleo segue sem saber de quadros.
- **Quem batia e acusava alguém do banco** continua falando da mesma pessoa, mesmo que ele a leve no meio da conversa (`accused_by`).
- **Save:** versão 19. Um `run_ended` antigo, sem o argumento, vira `last_night`.

Descartado: uma lista de perdidos no `RunState`, que repetiria o que o fato já diz.

### A derrota no meio da run (card #180)

**No código desde o card #160.** Os finais de uma run nova são quatro: `player_taken`, `starved` (a fome), `curtain` e `replaced` (o teatro, acima). O quinto, `last_night`, só fecha uma run salva antes de o teatro prender a carruagem. As regras de consequência entram com os cards delas. A derrota pelo Apresentador e pela fome é uma página curta no lugar da manhã.

- **Um lugar só acaba a run** no núcleo. A última noite, o Apresentador, a fome e o efeito "final" de uma regra de consequência (seção 4) passam por ele.
- **O fato diz qual final foi:** `run_ended(ending)`, com o id do final. Continua sendo sempre o último fato, e o núcleo continua recusando todo comando depois dele. Não há campo novo no estado. O save da versão 18, sem o argumento, é lido como a última noite.
- **A derrota pode cair dentro de um `PassTime`.** O comando para ali, o resto dos passos é descartado, e a tela é avisada (`state_changed`).
- **A tela pergunta** `RunRules.ending()` e escolhe a cena. `RunRules.morning()`, que diz o que foi de cada um, vale para a última noite e para o final `curtain`.
- **Nenhuma cena acaba a run.** A cena toca depois do fato. Quem fecha o jogo no meio dela volta com a run já acabada.

Quais são os finais está em `docs/run.md`, seção 7. Desde o #179 a run nova acaba no teatro, e a última noite só resta para uma run salva antes disso.

### O mapa que não abre de qualquer lugar (card #170)

- **O mapa só mostra.** Ele deixa de mandar comandos ao núcleo: quem manda `TravelRoad` é a corda da bifurcação. O núcleo não sabe de onde o comando veio, então nada muda nele. É o que deixa barato voltar atrás, se o mapa como item não passar no teste.
- **Ícones de estrada (#169, Proposta).** O `ContentDB` valida `RoadDef.kind`. Vazio deixa o trecho sem ícone. Para cada estrada de `known_roads`, a tela escolhe a textura e soma `icon_offset` ao meio da curva. O `MapPaper` desenha o ícone na própria folha. As máscaras só aparecem na estrada em curso com `siege_ahead()` ou quando essa estrada já consta em `roads_taken`.
- **Ter o mapa na mão é só da tela,** como a lanterna na mão e o banco (seção 7), e não entra no save. A tela pergunta ao núcleo se há luz para ler. Se uma regra passar a depender disso, vira comando e estado numa PR própria.
- **O que falha pela história é do núcleo.** A estrada falsa que um impostor risca e o mapa que a carruagem come são fatos, definidos no #170.
- **Entrada:** `map_toggle` saiu da lista da seção 11, e o mapa é pego com `interact`. Devolver é `leave_post`, `interact` ou `ui_cancel`.

**Escolhido no #170 (Proposta): a corda move a carruagem em tudo.** No refúgio, puxar qualquer uma das duas pede para partir (`EnterRegion`) ou, depois da última expedição, para passar a última noite (`SpendLastNight`). Na região, a corda segue (`TravelRoad`) e, no portão do fim, volta ao refúgio (`ReturnToRefuge`). O que precisa de resposta antes de partir (a fome, o enxerto, quem vai) é da tela `game/map/departure.gd`. Alternativa descartada: um gesto diferente para cada comando, que seriam quatro coisas a ensinar.

**No código desde o #170:** o mapa só mostra, e `RunRules.light_to_read()` responde se há luz. **Falta** o que falha pela história: a estrada falsa e o mapa comido.

## Glossário PT → EN

O código é em inglês (decidido no card #31). Termo novo do jogo ganha linha aqui antes de virar nome no código.

| Português | No código |
| --- | --- |
| carruagem | `carriage` |
| refúgio | `refuge` |
| expedição | `expedition` |
| fogueira / ficar (no refúgio) / viajante | `fire` / `stays` / `traveller` |
| região | `region` |
| mapa / ponto do mapa | `map` / `map_node` |
| estrada | `road` |
| palco / camada / céu / chão / névoa | `stage` / `layer` / `sky` / `ground` / `fog` |
| viagem (a carruagem andando na tela) | `ride` |
| cena de quem é levado (do banco, pela porta) | `taken_scene` |
| Apresentador / perseguição / reverência | `ringmaster` / `pursuit` / `bow` |
| trégua (do Apresentador) / alcançar / vigiar a estrada | `rest` / `reach` / `watch_road` |
| vigia (quem viaja no banco) / o que ele viu | `lookout` / `sight` |
| aplauso do Apresentador / uma palma | `applause` / `clap` |
| espetáculo / peça (do espetáculo) / cartaz | `show` / `show_piece` / `playbill` |
| ajuda para quem travou / objetivo da ajuda | `stuck_help` / `goal` |
| a luz do começo da run | `first_light` |
| bifurcação / ramo (do mapa) | `fork` / `branch` |
| na estrada / quanto falta para chegar | `on_road` / `road_left` |
| fome (da carruagem) / alimentar | `hunger` / `feed` |
| parada | `stop` |
| procurar (na parada) / relâmpago | `search` / `lightning` |
| clima / seco / chuva / tempestade | `weather` / `dry` / `rain` / `storm` |
| esperar (na porta) | `wait` |
| pintura (da parada) / à vista | `painting` / `in_plain_sight` |
| achado | `find` |
| suprimento / pista | `supply` / `clue` |
| porão | `hold` |
| gancho / escotilha | `hook` / `hatch` |
| lançar / recolher / soltar (a corda) | `throw` / `wind` / `release` |
| manivela, sarilho / catraca / puxada de volta | `winch` / `ratchet` / `yank` |
| entulho / algo vivo (o que há na corda) | `snag` / `alive` |
| óleo / lanterna / chama | `oil` / `lantern` / `flame` |
| periscópio / ocular | `periscope` / `eyepiece` |
| porta / fresta | `door` / `door_gap` |
| abrir / deixar subir / segurar / ignorar | `open` / `let_climb` / `hold_door` / `ignore` |
| no estribo (viaja fora) | `on_step` |
| quem viaja dentro, no banco / lugar do banco / corpo (o modelo 3D) | `bench_rider` / `seat` / `body` |
| quem está sentado em volta do fogo / fala da fogueira | `fire_circle` / `fire_lines` |
| rumor sobre um visitante, contado no fogo | `fire_rumor` |
| visitante / sobrevivente | `visitor` / `survivor` |
| natureza (humano ou impostor) | `nature` (`human` / `impostor`) |
| sinal | `tell` |
| retrato / olhos fechados / relevo | `portrait` / `eyes_closed` / `normal_map` |
| investigar / ação de investigação | `investigate` / `investigation` |
| mania / ponto sensível | `quirk` / `sore_point` |
| pergunta / resposta | `question` / `answer` |
| conversa / fala (do visitante) / parte da fala / opção (do jogador) | `dialogue` / `line` / `page` / `choice` |
| falar / continuar / não dizer nada ("…") / encerrar a conversa / dar óleo | `talk` / `go_on` / `wait` (`say_nothing` na tela) / `end` / `give_oil` |
| tom: acolher / confrontar / neutro | `tone`: `welcome` / `confront` / `neutral` |
| abertura (a pergunta destravada e o "abrir-se" do visitante) | `opening` / `opened_up` |
| paciência / insistência | `patience` / `insistence` |
| equilíbrio (os números do jogo) | `balance` |
| rumor | `rumor` |
| anotação (de um rumor, no mapa) / entrada (do mapa) | `note` / `entry` |
| enxerto / rejeição | `graft` / `rejection` |
| sanidade | `sanity` |
| fato / regra de consequência | `fact` / `consequence_rule` |
| aviso / final | `warning` / `ending` |
| diário / galeria de finais | `journal` / `endings_gallery` |
| seed da run | `run_seed` |
| tela de começar / opções | `start_screen` / `options` |
| relógio / passo (do relógio) / hora do dia | `clock` / `step` / `time_of_day` |
| posto / andando (fora de um posto) | `post` / `walking` |
| clandestino / teto / barulho | `stowaway` / `roof` / `noise` |
| pano / dente (da catraca) / plateia / pôr a peça no palco | `curtain` / `tooth` / `audience` / `set_piece` |
| tomaram o lugar do jogador (final) / a cena do fim | `replaced` / `curtain_call` |
| última noite / manhã (a tela que fecha a run) / levado / revelado | `last_night` / `morning` / `taken` / `revealed` |
