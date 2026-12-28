# A Carruagem • roteiro de implementação depois da roda-gigante

Progresso conferido em 28/12/2026 • main `c1bdcd0` • Godot 4.7.2 • Windows

## Instrução para o Claude

O código das 15 etapas está na `main`: a run vai da primeira saída ao pano descer. O próximo passo é **jogar com gente de fora** (#183), com o roteiro de `docs/playtest.md` e o executável de `tools/exportar.sh`. Use os respectivos critérios de aceite para verificar regressões. Leia este roteiro até o fim uma vez. Em cada sessão seguinte, confira o HEAD, o cartão ativo e a seção da próxima entrega. Faça uma entrega verificável por vez. Se o repositório avançou, preserve a implementação mais recente e ajuste o roteiro. O número da PR aqui indica ordem sugerida, não o número futuro no GitHub.

O primeiro marco jogável é sair do refúgio, ver o cartaz, escolher um caminho, conhecer alguém, conseguir a página, voltar sob aplausos distantes, alimentar a carruagem e sair de novo com uma consequência visível. O objetivo do protótipo completo continua sendo baixar o pano no teatro. O marco intermediário serve para detectar erros antes de multiplicar as rotas.

### Progresso • 15 de 15 etapas com código na `main`, e o playtest por fazer

| Etapa | Entrega e pendências | PR integrada |
|---|---|---|
| 01 | Tempo real na estrada | [#135](https://github.com/LeonardoPetry/game/pull/135) |
| 02 | Perseguição, reverência e trégua | [#136](https://github.com/LeonardoPetry/game/pull/136) |
| 03 | Fresta, figura e aplausos. Arte final em #161 | [#137](https://github.com/LeonardoPetry/game/pull/137) |
| 04 | Escolha de quem é levado e derrota do jogador | [#138](https://github.com/LeonardoPetry/game/pull/138) |
| 05 | Vigia e trilha. Falta validar o áudio de #185 | [#143](https://github.com/LeonardoPetry/game/pull/143) |
| 06 | Porão e troca pela página. Pendentes a decisão de #177 e o playtest de #173 | [#144](https://github.com/LeonardoPetry/game/pull/144) |
| 07 | Fome e derrota sem oferta. A boca no chão é a do #218. Os sons dela são do #182, Proposta até alguém ouvir | [#145](https://github.com/LeonardoPetry/game/pull/145) |
| 08 | Olho e braço. Falta testar a leitura sem legenda em #164 | [#146](https://github.com/LeonardoPetry/game/pull/146) |
| 09 | Três mapas só de ida, cerco no ramo perigoso e recuperação de peças. O ícone que mente ficou com o #169 | [#160](https://github.com/LeonardoPetry/game/pull/160) |
| 10 | Escolha pelas cordas das janelas, mapa no prego e ícones das estradas. Faltam o mapa que falha pela história (#170) e as vistas próprias por estrada (#169) | [#161](https://github.com/LeonardoPetry/game/pull/161), [#162](https://github.com/LeonardoPetry/game/pull/162), [#174](https://github.com/LeonardoPetry/game/pull/174) |
| 11 | Primeira expedição que ensina. Falta alguém de fora jogar (#181, #173, #205) | [#163](https://github.com/LeonardoPetry/game/pull/163) |
| 12 | Roda e carrossel no mapa definitivo, conferidos por teste e pelo simulador da jornada. O resto do #176 segue aberto | [#179](https://github.com/LeonardoPetry/game/pull/179) |
| 13 | Teatro: máscara, última fala e pano na manivela. As palmas de dentro seguem desligadas | [#176](https://github.com/LeonardoPetry/game/pull/176) |
| 14 | Quatro finais. A última noite só existe em run salva antes do save 26 | [#176](https://github.com/LeonardoPetry/game/pull/176) |
| 15 | Simulador da jornada, executável e roteiro do playtest. **Falta o playtest** | [#177](https://github.com/LeonardoPetry/game/pull/177), [#179](https://github.com/LeonardoPetry/game/pull/179) |

**O que falta.** O playtest com 10 a 12 convidados (#183). Antes de mandar o executável para fora, resolver as licenças do Tripo (`creditos/LEIAME.md`). Descer nas paradas durante a run (#225) foi aceito em 27/12 e **não está em nenhuma etapa daqui**: a Proposta é decidir depois do playtest, com o que os convidados disserem das paradas.

**Em aberto para os autores.** No simulador, quem recusa todos na porta não venceu nenhuma run (`docs/run.md`, seção 9).

### Como decidir sem reabrir toda a discussão

- Leia [CLAUDE.md](../CLAUDE.md) para o fluxo do projeto, [arquitetura](arquitetura.md) para contratos técnicos e [run](run.md) para design. Confira os cartões [#191](https://trello.com/c/FBTMYbZa) e [#210](https://trello.com/c/wPyDxOpG). O aviso antigo de que nada entrou em jogo está desatualizado.
- **Decidido** pela equipe — três expedições, mapa de ramos, escolha na bifurcação, Apresentador com aplausos, jogador escolhe quem ele leva, fome com possibilidade de entregar alguém, dois enxertos e possibilidade de derrota antes do teatro. As etapas 2 e 3 estão liberadas. O teste #155 continua útil e não bloqueia o trabalho.
- **Proposta deste roteiro** — divisões de PR, nomes novos, números, regras de desempate e soluções para lacunas. Implemente padrões reversíveis em dados e diga na PR o que precisa de playtest. Preserve como perguntas as decisões narrativas em aberto. Não marque uma hipótese como aprovada.
- Até #183 ficam congelados o trabalho nas cenas da manhã, o uso dos móveis e a tela de título. A estrada 3D segue liberada. Use a cena de captura já existente. Deixe novas cutscenes para depois.
- Antes de editar, confira `git status -sb`, `git log -6 --oneline` e o Trello. Preserve mudanças locais. O parecer que deu origem a este roteiro está em [parecer.md](parecer.md). Confira se alguém assumiu o cartão. Siga as autorizações da sessão para publicar, comentar e integrar.

## O que já existe e onde procurar

| Entrega integrada | Aproveitar | Lacuna |
|---|---|---|
| [#130](https://github.com/LeonardoPetry/game/pull/130) | Sorteio de pistas, voz e legenda | Chuva atravessando o rosto ainda em texto. Vigiar a estrada não pode dar pistas grátis. |
| [#131](https://github.com/LeonardoPetry/game/pull/131) | Cartaz, página, corda, máscara, `has_show_piece` e `show_complete` | #171 continua parcial até recuperar peças nos ramos e abrir o teatro. |
| [#132](https://github.com/LeonardoPetry/game/pull/132) | Página por embarque, duas medidas de óleo ou gancho | A etapa 06 acrescenta a troca por objeto. Falta o teste de reconhecimento visual. |
| [#133](https://github.com/LeonardoPetry/game/pull/133) | Conversas de sete passageiros durante a viagem | Recalibrar pausas quando a estrada durar mais. Uma pessoa removida não pode continuar falando. |
| [#134](https://github.com/LeonardoPetry/game/pull/134) | Clarão em até 6 s de observação, lanterna por um óleo e pesca de memória | A perseguição real já substituiu a aproximação local. Verificar a recuperação no mapa definitivo. |

### Contrato técnico para todas as PRs

1. `game/clock.gd` entrega `PassTime` em passos de 0,1 s. Use `PassTime.STEPS_PER_SECOND`. `game/game.gd` recebe comandos por `Game.submit`. Regras vivem em `core/run/run_rules.gd`, estado em `core/run/run_state.gd`. Cenas apresentam e pedem ações. Evite um segundo relógio de gameplay em animações.
2. Consulte `core/commands/`, `core/facts/fact_types.gd`, `core/rng/run_rngs.gd` e `core/content_db.gd`. Registre transições observáveis, sem um fato por frame. Use IDs estáveis, ordem estável e sorteios separados para que a trilha nunca altere o visitante. Preserve o estado das sequências ao salvar.
3. `core/save/run_save.gd` está na versão 26 nesta base. A cada mudança incompatível, incremente a versão vigente, migre em cadeia, valide antes de desserializar e teste um save anterior real ou fixture. A v16 pode conter ou omitir `approach_steps` e `watching_steps`. Valide também referências, limites e combinações impossíveis. Save antigo em uma parada começa parado, sem simular uma chegada extra.
4. Garanta que `PassTime(100)` produza o mesmo estado, fatos em ordem e próximos sorteios que cem passos unitários. Dentro de `_pass_time` avance até o evento mais próximo, resolva vencimentos e consuma o restante na fase correta. Toda iteração precisa consumir tempo ou sair de um estado vencido. Revise `_fall_due` e `_burn_time`, especialmente quando uma chegada, captura ou volta muda o gasto no meio do comando.
5. Em `game/` observe `fact_recorded` para eventos únicos e `state_changed` para reconstruir a cena. Atualize movimentos contínuos consultando o progresso do núcleo. Recarregar não deve reproduzir falas, capturas e cobranças já resolvidas. Código em inglês, textos por chaves de `i18n/`. Teste teclado, controle, som desligado e pausa.

## Bloco A • fazer a ameaça funcionar

### PR 01 · ✅ Integrada · #156 · Tempo na estrada

**Primeira branch sugerida** `feat/156-tempo-na-estrada`. Faça primeiro um teste que falhe mostrando a parada de destino acessível logo após a partida.

1. Localize consumidores antes de mudar o contrato.

```powershell
rg -n 'TravelRoad.new|ROAD_TRAVELLED|RIDE_SECONDS|ride_left\(' core game simulation tests
rg -n '_travel\(|_journey\(|_draw_knock|_check_stop_arrival|_burn_time|_starts_a_visit' core/run/run_rules.gd
```

2. Hoje `_travel` aceita os dois sentidos, muda `map_node`, gasta óleo, registra `ROAD_TRAVELLED`, resolve `_journey`, sorteia a batida e verifica a chegada no mesmo comando. Em `game/stage/stage.gd` a ilusão dura 8 s. Escreva testes de caracterização do custo, da ordem e da sorte antes de separar.
3. Acrescente duração positiva em `content/defs/road_def.gd`. Experimente 45 s em dados, com trechos curtos em fixtures. Separe duração e `length`. Guarde ID da estrada, origem, destino, duração total, passos restantes e condição de luz na partida. Exponha consultas de viagem, progresso e tempo restante.
4. Partida valida conexão, direção e impedimentos. Resolva uma vez o que ficou para trás, estribo, multidão, visita ignorada e lanterna. Registre saída. Mantenha a cobrança por distância uma vez e meça a soma com a queima por tempo. Não aplique duas vezes o mesmo consumo. Durante a viagem, impeça nova partida, retorno livre, saque da origem ou destino e cerco prematuro. Audite `current_stop` e `_stop_here`.
5. No último passo atualize o nó, encerre o trânsito e registre `ROAD_TRAVELLED` como chegada. Resolva consequências da jornada, batida de chegada e parada uma vez. Revise quem usava esse fato para começar a viagem, inclusive `game/ui/journey_caption.gd`. A batida da primeira estrada da PR 11 será agendada à parte e não pode duplicar a de chegada.
6. Faça `game/stage/stage.gd` e `game/stage/road_view.gd` seguirem o progresso salvo. Preserve aceleração, desaceleração, terreno e conversas. `game/map/map.gd` deve distinguir comando aceito de destino alcançado. Ao recarregar na metade, reconstruir a paisagem correspondente sem repetir a partida.
7. Migre os testes que pressupõem teletransporte. Crie um auxiliar de teste que envie a viagem e avance o tempo restante quando o objetivo for testar outra coisa. Para cenários com batidas ou óleo, fixe dados e sementes. Não introduza um caminho instantâneo em produção para fazer a suíte passar.

**Aceite** — teste os passos 0, N−1, N e N+1, estrada inválida, partida repetida, pausa, save a meio caminho, travessia no sentido inverso do mapa antigo e um salto que cruza a chegada. Compare custos e fatos. Rode `tests/core/test_map_rules.gd`, `test_time_rules.gd`, `test_show_pieces.gd` e `tests/game/test_road_in_3d.gd`. Feche esta PR com o mapa atual ainda jogável.

### PR 02 · ✅ Integrada · #157 · Distância, reverência e trégua

Depende da 01. Separe em funções pequenas ou componente de regras conforme a arquitetura vigente. Use `content/defs/balance_def.gd` e `content/balance/balance_door.tres` para números ajustáveis. Não deduza expedição pelo nome da parada. Conte saídas efetivas do refúgio e trate a volta como parte da mesma expedição.

| Situação | Avança | Saída observável |
|---|---|---|
| Ausente | Nada | Sem aplausos |
| Aproximação | Distância restante cai um passo por passo | Ritmo e volume pela proximidade normalizada |
| Reverência | Só a duração da reverência diminui | Para de andar e aplaudir |
| Cerco | Congele perseguição e reverência | Silêncio até sair do cerco |
| Alcance | Trave nova aproximação | Uma única escolha da PR 04 |
| Trégua | Só o descanso diminui | Ao terminar, retome com distância positiva |

- Na primeira expedição, apareça longe apenas na volta e nunca alcance o jogador. Na segunda, use o dobro da distância inicial normal. Na terceira, comece já na saída. Calibre pela duração efetiva das estradas. Até existir volta percorrível, teste essa fase em fixture e mantenha uma forma de experimentar a roda no mapa antigo.
- Proposta inicial para #157 — 14, 10, 6 e 2 s por parada, repetindo 2 nas seguintes. Um olhar válido inicia a reverência, desviar não cancela, continuar olhando não renova. Exija sair e olhar de novo após terminar. Compare no playtest com a variante do trecho #153, em que só congela sob o olhar. Partir reinicia a contagem e dá distância conforme dados. Depois de um pico, experimente 30 a 45 s de trégua. Não empilhe interrupções.
- Migração de #174 — conserve `watching_steps`, `flash_after_seconds`, o clarão natural e a pesca no escuro. Passe `presenter_proximity()` a consultar o estado geral. Retire `approach_seconds` e o aumento artificial de `hold_chance()` quando houver consequência real na PR 04. Até lá, não deixe o alcance travar uma partida. Converta saves da roda pela fração decorrida ou documente o reinício seguro. Nunca toque dois aplausos.
- Testes — olhar no último passo, manter o olhar por 40 s, sair e voltar, cerco no meio, trégua, chegada simultânea, save em cada estado, primeira expedição sem captura e nenhuma disputa garantida só pelo tempo após a migração.

### PR 03 · ✅ Integrada · #158, #159, #161 · Fresta, figura e aplausos

- Em `game/door/door.gd` e `game/carriage/cabin_walker.gd` localize a interação da porta e a prioridade da mira. Sem visitante, mostre o verbo de espiar. Envie entrada e saída do olhar por comando próprio. Trate perda de foco, mudança de posto, mapa, pausa e troca de cena. O núcleo valida que existe visão. A câmera sozinha não concede tempo.
- Se baterem, encerre o olhar livre e tape a vista. Exija a investigação normal para sinais da visita. Espiar antes da batida não deve registrar conversa, gastar paciência, liberar troca da página nem revelar uma pista. Uma reverência já iniciada segue a regra configurada na PR 02.
- Reaproveite `game/sound/game_sounds.gd`, `clap`, `seconds_between_claps` e `game/sound/applause_preview.tscn`. Um pulso dirige som e poeira na porta. Evite sons acumulados após pausa. Posicione o vulto atrás da carruagem conforme a distância, verifique oclusão e reverência. Use silhueta provisória se a arte #161 estiver pendente. Sem barra de distância.
- **Aceite** — sem áudio é possível distinguir longe, perto e parado. Teste batida enquanto olha, reverência terminando sob olhar, porta ocupada, cerco e aproximação após reload. Grave uma sequência curta com som e outra muda para comparação.

### PR 04 · ✅ Integrada · #157, #160, #191, #180 · Escolher quem é levado

1. Quando a distância zerar, registre o alcance uma vez, pare as palmas e guarde o contexto a retomar. Interrompa ações incompatíveis e impeça sair pelo mapa. Defina no núcleo o que acontece com uma visita ou disputa pendente. Proposta — suspenda a interação durante a escolha e revalide alvo e recursos ao retomar.
2. Liste apenas viajantes reais do banco e estribo. Exclua quem ficou no fogo, já saiu ou está só na porta. Mesmo com candidato único, deixe o jogador apontar. Teclado e controle devem permitir mudar e confirmar sem aceitar pelo botão que abriu a interface. Sem candidato, derrota do jogador. Tempo esgotado também leva o jogador, conforme proposta #191. Ponha o prazo em dados e faça pausa real congelá-lo.
3. Resolva uma vez no núcleo. Grave identificação da vítima, lugar de origem e expedição. Atualize `core/run/visitor_instance.gd` conforme o padrão de perda. Remova de conversa, vigia, banco, estribo, fogueira e lista de próxima saída. Guarde a identidade para a plateia. Uma eventual volta mais cedo após entregar impostor é hipótese de balanceamento. Evite revelar natureza em legenda ou interface.
4. Em `game/carriage/taken_scene.gd` consulte `play`, `began` e `ended`. Use `game/carriage/taken_preview.tscn` como referência. Segure o modelo via `BenchRiders.hold` antes do refresh do banco. Restaure câmera, cursor, comandos e foco também se `play` devolver falso. Para estribo, termine na porta. Sem modelo ou nas próximas capturas, use apagão breve e lugar vazio. Só a primeira captura de passageiro da run toma a câmera. Não repita após carregar.
5. Implemente já um estado terminal mínimo reconhecido por `run_ended()`. Encerre comandos e relógio após derrota. A apresentação dos finais vem depois. Remova agora o modificador provisório do gancho e atualize o teste da roda para provar perda de distância com chance-base intacta.

**Casos obrigatórios** — sem ninguém, banco, estribo, dois alvos, alvo inválido, timeout, botão repetido, save durante escolha, duas capturas, jogador com a página em mãos, pessoa falando e disputa no gancho. Teste vitória da escolha no último passo aceito. Especifique a ordem entre expiração e confirmação. Sem duplicar perdas nem ressuscitar por reload.

### PR 05 · ✅ Integrada · #162, #185 · Vigia e leitura da ameaça

Ofereça vigia a um ocupante do banco. O aviso sugere olhar, sem conceder reverência. Sorteie a qualidade uma vez por oportunidade, com erros possíveis para humanos e impostores. Limite frequência e retire a função quando o vigia sair. Reuse as prioridades da conversa #205. Captura e batida vencem fala de ambiente. Verifique aviso atrasado, mentiroso, ausência de vigia e partida sem áudio. Para #185 misture trilha à distância sem mascarar as palmas nem as pistas vocais. Registre a escuta humana ainda necessária. A falsa batida da segunda volta de #191 é uma experiência separada, no máximo uma vez por run, depois que a volta existir.

## Bloco B • dar consequência à volta

### PR 06 · ✅ Integrada · #177, #173 · Objetos e trocas

Antecipe só a parte do inventário necessária à fome. A divergência entre grade #58 e poucos espaços #177 continua aberta. Modele os objetos sem depender da apresentação. Sugestão de teste — três espaços simples, configuráveis. Evite construir duas interfaces.

- Em `content/defs/` e `content/finds/` identifique quais achados podem curar, ser trocados, alimentar ou virar enxerto. Separe peça de espetáculo, recurso imediato e objeto carregável. Registre origem e dono quando conhecido. Não cobre espaço de página, corda ou máscara.
- Audite todos os caminhos de `FIND_COLLECTED`, incluindo `_wind_in` e `_collect_prop`. Conceda a recompensa uma vez. Com porão cheio, mantenha uma escolha pendente entre largar o novo ou substituir um antigo. Salve essa escolha. Não duplique item ao cancelar ou recarregar.
- Complete #173 com oferta por objeto elegível na fresta. Verifique posse, visitante e oferta antes de consumir. Mantenha embarque, óleo e gancho. Um item usado para pagar não pode alimentar a carruagem em seguida.
- **Aceite** — faça trajetos com porão vazio e cheio, troca repetida, perda no gancho, recuperação de peça e recarga após troca. Teste uma partida em que o jogador usa o único objeto antes da volta.

### PR 07 · ✅ Integrada · #163, #165, #182 · Fome

Implementada a cobrança em `RunRules`, com histórico no save e tela em `game/ui/hunger_screen.gd`. A abertura do piso é a boca do #218 (`game/carriage/hungry_mouth.gd`). Os sons são do #182, Proposta até alguém ouvir.

1. Inspecione `_return_to_refuge`. Hoje é possível chamar o retorno já no refúgio. Arme a cobrança apenas em transição real de uma saída válida. Dê à expedição um identificador persistente. Registre cobrança e resolução associadas a ele. Visitar o mapa, abrir a fogueira e recarregar nunca cobram de novo.
2. Na primeira volta, garanta um objeto pessoal secundário por conteúdo, inclusive quando a página foi fisgada e ninguém entrou. Mostre sua origem antes de a madeira consumi-lo. Proposta — um pertence deixado junto da página, independente da peça e com destino definido se o porão estiver cheio. Não sacrifique um passageiro nessa lição.
3. Da segunda em diante, ofereça objeto ou pessoa elegível. Mostre quem vai faltar pelo nome ou pelo lugar. Ao tentar partir sem resolver, avise que a carruagem escolherá e aplique um desempate determinístico após confirmação. É uma proposta para dar tempo de pensar, sem cronômetro escondido. Defina em dados a ordem de preferência e teste todas as listas vazias.
4. Se o Apresentador levou alguém na saída, garanta um objeto aceitável ao alcance mesmo com porão vazio. Sugestão — um pertence caído no banco ou estribo. Garanta a opção também quando o porão está cheio. Se ninguém foi levado e não existir oferta após a primeira saída, encaminhe ao final da fome de #180, com aviso perceptível e teste específico.
5. `game/refuge/camp.gd`, `game/refuge/fire_circle.gd`, `game/map/who_goes.gd` e a cabine precisam concordar sobre quem resta. Porta emperrada, madeira abrindo e fala de um sobrevivente explicam a cobrança. Ofereça alternativa visual sem sobrevivente. Nunca anuncie se a vítima era humana. Registre a ausência para a próxima conversa e para o teatro.

**Aceite** — uma cobrança por retorno real, escolha válida após save, ninguém perdido duas vezes, saída bloqueada só enquanto há resolução pendente. Teste explicitamente retorno cedo, primeira saída sem coleta adicional, gancho perdido e segundo retorno com a vítima já ausente.

### PR 08 · ✅ Integrada · #164, #165 · Olho e braço

Implementada a escolha ao partir, a reverência por travessia e o alcance extra com retenção de óleo. Compare a semente 4 em `tests/core/test_grafts.gd`. Os modelos de `CabinGrafts` são os do #165 desde 26/12. Falta observar em playtest se a virada do olho e a retenção são percebidas sem legenda. A entrega seguinte foi a PR 09.

- **Olho** — associe um lampião pessoal ao enxerto traseiro. Uma vez por travessia elegível, acione a mesma reverência usada na fresta. Não empilhe com a manual. Salve a ativação pela travessia, pois o mesmo caminho pode ser repetido. Às vezes vira o olhar para dentro. Comece pelo efeito visual e meça se o jogador o percebe.
- **Braço** — uma luva ou ferramenta altera o alcance na escotilha. Marque em dados os alvos extras. A regra valida o alcance e `game/stop/hook_view.gd` o apresenta. Defina uma parcela do ganho como preço, com retorno legível. Nunca retenha peça necessária, único recurso de recuperação ou quantidade maior que a recompensa.
- **Aceite** — compare três saídas na mesma semente, sem enxerto, com olho e com braço. Mostre um resultado específico que muda em cada caso. Verifique recarga, ativação dupla, estoque cheio e conflito com cerco. Deixe ouvido e enxerto humano para depois do protótipo.

## Bloco C • fechar a primeira expedição

### PR 09 · ✅ Integrada · #167, #171, #176 · Rotas dirigidas e recuperação

Parta de `content/regions/feira/`, `road_to`, `known_roads`, `_draw_world` e `_travel`. Veja [teste de papel](teste-de-papel.md) e [versão interativa](teste-de-papel-folhas.html). Registre quais rotas foram apenas propostas. Preserve IDs de peças e fatos. Separe progresso da expedição de persistência da Feira para não sortear de novo quem já se perdeu.

| Saída | Percurso proposto | Garantia |
|---|---|---|
| 1 | Refúgio → Achados ou Gente → Acampamento → Refúgio | Ambos os lados ensinam a porta e dão acesso à página. Volta jogável, sem captura. |
| 2 | Refúgio → Achados ou Gente → voltar cedo ou seguir → calma ou cerco → Roda → Refúgio | Duas bifurcações binárias resolvem as três opções. Voltar cedo precisa deixar recuperação possível. |
| 3 | Refúgio → estrada calma ou escura → Carrossel → Teatro | Acesso às peças pendentes antes de fechar o último ramo. |

- Implemente primeiro o mapa 1 de ponta a ponta. Consuma arestas só para frente e valide no núcleo mesmo quando o comando vier de um mapa antigo. O caminho riscado não aceita clique. A volta passa pelo relógio da estrada antes de `ReturnToRefuge`. Feche atalhos que permitam pular fome ou ir direto ao teatro.
- Depois adicione os mapas 2 e 3. Atribua o cerco ao ramo perigoso da segunda saída. Retire o sorteio antigo apenas para os mapas novos. Recupere peça perdida em um ponto ainda alcançável. Exemplo proposto — a corda deixada na volta cedo reaparece numa carroça quebrada antes do carrossel, nos dois ramos. Garanta um meio alternativo se o gancho puder ser perdido.
- Para cada nó de saída irreversível, calcule quais peças faltam e quais ainda são alcançáveis. Se a ação fechar a última oportunidade, crie uma recuperação explícita antes de prosseguir. Recusar uma coleta opcional não pode deixar o jogador vivo num teatro impossível. Teste zero óleo, cerco, nenhum visitante, captura e todos os itens já coletados.
- Migre saves do anel com mapa legado até o retorno ou conversão documentada dos nós. Nunca carregue um ID antigo em uma aresta arbitrária. Teste que cartaz e participantes atravessam a mudança.

### PR 10 · ✅ Integrada, sem o mapa que falha pela história (#170) · #168, #169 · Escolher pelas janelas

Adicione uma fase de bifurcação. A carruagem desacelera e espera indefinidamente, com o Apresentador ativo. Cada janela mostra um caminho. Uma corda por lado envia a escolha da aresta correspondente. Valide a fase e consuma apenas a primeira escolha. Em save, preserve os lados. A pista da janela é verdadeira e tem equivalente visual para cada som.

Em `game/map/map.gd`, `map_sheet.gd` e `map_paper.gd` desacople consulta de navegação. Remova o atalho de escolher destino à distância só quando as duas cordas forem usáveis. O mapa físico no prego, com duas mãos, luz e tempo correndo, é uma experiência separável. Caso uma informação do mapa seja falsa, limite a uma por mapa e preserve as janelas. Teste sem mapa, sem óleo, controle, derrubar mapa durante captura e recarregar com bifurcação aberta.

### PR 11 · ✅ Código integrado, falta jogar · #181, #173, #205 · Primeira expedição completa

Use esta sequência como teste de integração e como roteiro de observação.

| Momento | O que o jogador percebe | Prova no jogo |
|---|---|---|
| Partida | Cabine escura, lanterna e primeiro foco no cartaz | Identifica os três espaços sem instrução externa. |
| Primeira estrada | Batida, verbos e teclas correspondentes ao dispositivo | Aprende a abrir a fresta. A chegada não apaga a visita nem gera outra sobre ela. |
| Bifurcação | Dois caminhos compreensíveis | Ambos chegam ao acampamento. Nenhum pune a primeira escolha. |
| Acampamento | Alguém oferece a página reconhecível | Embarcar, negociar ou recuperar com gancho preenche só um espaço. |
| Volta | Uma conversa se houver passageiro, depois palmas distantes | É possível observar o vulto. Ele nunca captura nesta saída. |
| Refúgio | A madeira consome algo de alguém | O jogador nota o custo e a página continua no cartaz. |
| Segunda saída | Um lugar, fala ou enxerto remete à anterior | A memória vem de um fato salvo e permanece após recarregar. |

Se a primeira batida atravessar a chegada, preserve o visitante e só arme a oferta quando a porta estiver livre. Se todo o elenco já foi usado, garanta a recuperação da página. Para ajuda contextual, meça tempo sem progresso por objetivo. Primeiro som, depois fala ou rangido, só então texto. Cancele as dicas no sucesso. Cada mecânica deve ser vista sem risco, usada com calma e mais tarde sob pressão.

**Critério para fechar o marco** — termine os dois ramos pelo controle e pelo teclado. Cubra uma viagem sem recrutar e outra com passageiro. Salve no caminho, com a oferta aberta e após a fome. Repita a segunda saída. Registre o que um convidado entendeu sem orientação. Só o teste humano valida reconhecimento, medo e ritmo.

## Bloco D • da segunda saída até os créditos

### PR 12 · ✅ Integrada, com o resto do #176 aberto · #174, #176, #175 · Roda e carrossel no mapa definitivo

Repita os testes da roda em rota calma e com cerco. A espera precisa reduzir distância real. Meça distância na chegada e após 6 s, compare com a lanterna, confirme que um clarão natural evita duplicação. No carrossel, derive a fase da rotação de tempo salvo. A máscara entra no alcance apenas no escuro. Luz na janela interrompe o movimento longe dela. Dê uma pista sonora e visual da passagem. Teste apagar, reacender, errar o gancho, salvar em movimento e conseguir nova volta. Confira que a máscara existente não é duplicada no teatro.

### PR 13 · ✅ Integrada · #179, #191 · Teatro

Abra quando `show_complete()` e o percurso permitirem. Transfira as três peças visualmente do cartaz ao palco sem apagar o histórico da coleta. Modele fases persistentes de vestir máscara, ler fala e puxar pano. Reaproveite a manivela do gancho (card #214). Guarde progresso ao soltar para olhar atrás. A aproximação continua durante a puxada. Se alguém for levado, retome o pano após a escolha. Sem ninguém, termine a partida. Use as identidades perdidas ou entregues na primeira fila. Teste chegada e último puxão no mesmo passo com precedência documentada. Sugestão — se o comando final já foi aceito antes do próximo avanço do relógio, preserve a vitória.

Deixe as palmas de dentro desligadas até testar se mantêm a dedução. Elas podem sugerir presença de impostor, sem identificar origem pelo estéreo ou modelo. Remova a experiência se tornar investigação dispensável.

### PR 14 · ✅ Integrada · #180 · Finais e regressão da última noite

Centralize uma resolução terminal idempotente. Primeiro resolva derrotas já consumadas por fome ou captura. Ao baixar o pano, diferencie vitória, somente impostores e grupo misto. Proposta de #191 — somente impostores levam à substituição do jogador. Com humano e impostor, retire um humano e conclua a reverência. Sem passageiros e sem captura, o pano ainda pode encerrar o espetáculo. Cruze com `_spend_last_night` e `can_spend_last_night`. Preserve o fluxo legado até decidir a substituição. Impeça dois finais no mesmo save. Teste os quatro resultados, reload terminal, reinício e nenhuma fala após o final.

### PR 15 · ◐ Simulador e executável integrados, playtest por fazer · #183 · Simulação, balanceamento e playtest

- Use `simulation/door_simulator.gd` como referência. Crie um simulador de jornada separado usando os mesmos comandos do jogo. Para rotas, enumere as escolhas possíveis. Para riscos, compare as mesmas sementes com políticas de aceitar todos, recusar todos, investigar e priorizar óleo. Registre semente, versão, caminho e comandos do primeiro erro reproduzível.
- Meça peças obtidas, óleo gasto, tempo parado, reverências, perdas, cobranças, mortes por fase e finais. Procure estratégia dominante, impossibilidade de recuperação e derrota antes de qualquer aviso. Separe o que uma política ruim perdeu do que ficou impossível por bug.
- Reserve os 10 a 12 convidados conforme a seção 9 de `docs/run.md`. Sem ensinar, pergunte “O que você queria conseguir?”, “Por que as palmas pararam?”, “Quem sumiu?” e “O que faria diferente?”. Registre tempo real. Os 35 a 45 minutos são hipótese. Prepare exportação mínima com iniciar e volume se ainda não existir. Não expanda a tela de título.

## Verificação e passagem de sessão

Na raiz do projeto, para esta máquina, confira os caminhos antes de executar. O GitHub Actions em `.github/workflows/ci.yml` é manual na base consultada.

```powershell
$env:GODOT = (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source.Replace('\','/')
$env:PYTHON = (Get-Command python).Source.Replace('\','/')  # 3.12 ou mais novo
& $env:GODOT --headless --path . -s addons/gut/gut_cmdln.gd -gconfig= -gtest=res://tests/core/test_show_pieces.gd -gexit
& 'C:/Program Files/Git/bin/bash.exe' tools/test.sh
git diff --check
git status -sb
```

Troque o arquivo do teste direcionado conforme a entrega. Em cada comando confira o resultado antes de prosseguir. O script completo inclui GUT, renderização com janela e pipelines Python. Se faltar display, use `RENDER_TESTS=0` só para a rodada parcial e registre o que faltou. Procure erros de parsing e scripts pulados. Com arquivos novos, confira os `.uid` do Godot.

**Referência da PR #134** — a rodada geral viu 1.518 testes, 1.516 aprovados, um pendente por captura de mouse e um sem asserção. Os três últimos testes adicionais da roda passaram na rodada direcionada de dez. Também passaram 51 de render, 121 de arte e 78 de áudio. Havia quatro nós órfãos e recursos em uso na saída. Compare com uma execução limpa da main antes de atribuir regressões. Não use esses números como meta fixa.

### Modelo para deixar no cartão ou na PR

- **Base, branch, commit e link** — preencher.
- **O que mudou para quem joga** — incluir uma sequência curta reproduzível.
- **Decisão em teste** — valor, local de configuração e evidência que faria mudar.
- **Compatibilidade** — versão de save anterior e nova, fixture usada, resultado da recarga.
- **Validação** — comandos, contagens, ressalvas e o que precisa de ouvido ou playtest.
- **Próximo passo** — primeiro teste a escrever e cartão correspondente.

## Atalhos para o quadro

- [#153](https://trello.com/c/yoL6qogo) trecho de teste de 10 minutos com o Apresentador
- [#154](https://trello.com/c/ukh7ZGEB) o aplauso lento do Apresentador
- [#155](https://trello.com/c/J5Ja3Gg1) o trecho de teste deu medo?
- [#156](https://trello.com/c/ltrj6eyX) a carruagem fica na estrada, com tempo de verdade
- [#157](https://trello.com/c/bavXpZNv) o Apresentador persegue a carruagem (núcleo)
- [#158](https://trello.com/c/cjNbSzza) a fresta abre sem visita, para vigiar a estrada
- [#159](https://trello.com/c/dHrUFk6i) o Apresentador aparece na estrada e o aplauso diz a distância
- [#160](https://trello.com/c/VJ7qB0YW) a cena de quem é levado toca no jogo
- [#161](https://trello.com/c/cvcat3fi) o Apresentador: figura, reverência e o braço comprido
- [#162](https://trello.com/c/4wC9JKH2) quem viaja dentro vigia a estrada, e pode mentir
- [#163](https://trello.com/c/yXIwlVVz) a carruagem cobra comida a cada volta ao refúgio
- [#164](https://trello.com/c/bUvEcoCi) dois enxertos: o olho e o braço
- [#165](https://trello.com/c/maj3oRfr) a boca no chão, o olho e o braço da carruagem
- [#167](https://trello.com/c/Pd2swZnI) um mapa de ramos por expedição (núcleo)
- [#168](https://trello.com/c/9BtsJgGq) a bifurcação se escolhe pelas janelas
- [#169](https://trello.com/c/QExLrZcB) as vistas das bifurcações e os ícones do mapa
- [#170](https://trello.com/c/2mjCRQVB) o mapa vira um item da cabine
- [#171](https://trello.com/c/M7Tw7lo8) o cartaz na cabine e as três peças do espetáculo
- [#172](https://trello.com/c/QOMBkIUy) o cartaz, a última página, a corda do pano e a máscara
- [#173](https://trello.com/c/C9B77SJ5) acampamento: a última página está com quem bate
- [#174](https://trello.com/c/8MyXb1RS) roda-gigante: a corda do pano, no escuro
- [#175](https://trello.com/c/T1eR8idA) carrossel: a máscara só passa no escuro
- [#176](https://trello.com/c/g8Gu8qGq) o cerco e a estrada bloqueada moram em ramos do mapa
- [#177](https://trello.com/c/n2q2inAj) cada achado serve para algo, num porão de poucos espaços
- [#178](https://trello.com/c/vFPSHnLh) os sinais do impostor se espalham entre as ações da porta
- [#179](https://trello.com/c/KTvEapHl) o teatro abre e o jogador faz o pano descer
- [#180](https://trello.com/c/fiKrVmcR) quatro finais, e a run pode acabar no meio
- [#181](https://trello.com/c/R6phgHMN) a primeira expedição ensina sem tutorial
- [#182](https://trello.com/c/7hnhjmHS) a fome da carruagem, a música do carrossel e o pano
- [#183](https://trello.com/c/CwbZj1JO) Playtest da run inteira
- [#185](https://trello.com/c/9rpfmzU2) Trilha e surpresas
