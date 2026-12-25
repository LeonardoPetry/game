# A Carruagem — parecer de design e produção

25 de dezembro de 2026 · main em `50cd535` · trecho experimental em `ff24c85`

Li o projeto como uma obra em desenvolvimento. Cruzei os documentos, a implementação, prévias de arte, textos em português e o [quadro de desenvolvimento](https://trello.com/b/CJk8VNtw/). A leitura do quadro abrangeu o inventário e uma seleção de descrições. Não acompanhei cada comentário, anexo ou checklist. Este é um parecer de design e análise técnica. Ainda falta observar pessoas jogando e ouvir o resultado da mixagem durante uma partida.

## Veredito

Eu continuaria fazendo A Carruagem. Apostaria o futuro do projeto numa pergunta bem específica. **Depois de ouvir alguém contar a própria história, você ainda consegue decidir se entrega essa pessoa para sobreviver?**

A primeira metade dessa pergunta já está bem escrita. A segunda está espalhada entre o fim da última noite, um experimento de perseguição e propostas para a fome. Esse é o maior problema da versão atual. Vocês produziram muito mais maneiras de ficar em dúvida do que maneiras de descobrir o que aquela dúvida custou.

Minha apresentação do jogo seria “Numa feira onde o espetáculo nunca termina, você conduz uma carruagem viva. Quem bate pode estar roubando a identidade de outra pessoa. Para baixar o pano, você vai precisar de passageiros. E a carruagem tem fome.”

## O que existe hoje

| Parte | O que encontrei | Meu julgamento |
|---|---|---|
| Versão principal | Cabine em primeira pessoa, postos, porta, investigação, passageiros dentro e fora, janela, clandestino, cerco, viagem, mapa, gancho, refúgio, rumores e última noite | Já permite testar decisões locais. O motivo para se arriscar na próxima estrada ainda é fraco. |
| Trecho experimental | Perseguição, reverência, música, nervosismo, manivela e estrada 3D com carrossel | Bom laboratório. Mudar todos esses elementos juntos dificulta descobrir qual deles fez efeito. |
| Reforma da partida | Três peças, três expedições, ramos, alimentação, enxertos, teatro e finais | A direção é melhor que a do circuito atual. O custo de produzir tudo antes de testar a ligação entre duas decisões é alto demais. |

O [teste de medo](https://trello.com/c/J5Ja3Gg1) ainda diz que bloqueia as etapas seguintes. A [decisão de 25/12](https://trello.com/c/wPyDxOpG) e a seção 9 de [run.md](run.md) liberam as etapas. Eu seguiria a decisão mais recente e corrigiria a descrição antiga. O mesmo cuidado vale para a lista de visitantes. Há sete recursos de visitantes na Feira, inclusive a Coveira, o Bilheteiro e o personagem que carrega cartas. A documentação reúne elencos de momentos diferentes.

## A porta e o problema da justiça

O melhor acerto é deixar uma pessoa inocente parecer errada. A Mãe pode não respirar como esperamos. Quem ouviu um rumor tem um motivo concreto para rever o julgamento. Manter a personalidade e sortear a natureza preserva a leitura de personagem entre partidas.

Há dois problemas diferentes.

1. **O jogo pode cobrar uma pista que não apresentou.** O [cartão de apresentação dos sinais](https://trello.com/c/mIZFVhYv) identifica três sinais de voz e a chuva que não molha. O retrato já trata respiração, piscar, brilho e sombra. A voz usa um murmúrio contínuo e ainda não encena os três desvios. Existe também a contradição na conversa. Ela depende de chegar à fala certa.
2. **Depois que tudo aparecer, o jogador pode aprender uma sequência fixa.** Com pelo menos dois sinais por impostor e no máximo uma mania por humano, dois sinais distintos bastam para ter certeza. As duas primeiras ações não têm o adicional de insistência, embora possam ter custo próprio. A pergunta importante é quantas vezes basta começar do mesmo jeito. O [parecer anterior](https://trello.com/c/Sdo9YYon) foi feito sobre outra versão. Eu não reutilizaria a taxa de acerto de lá.

### Quanto do problema dá para medir agora

O [catálogo](../content/balance/balance_door.tres) tem nove sinais. O [sorteio](../core/run/run_rules.gd) separa os dois de clima. Entre os sete restantes, escolhe uma quantidade equiprovável de dois a sete e depois um subconjunto uniforme desse tamanho. Contando as três manifestações visuais e a contradição como disponíveis, há quatro pistas potencialmente perceptíveis e três de voz pendentes.

| Quantidade sorteada | Subconjuntos com menos de duas pistas disponíveis |
|---|---|
| 2 | 15 de 21 |
| 3 | 13 de 35 |
| 4 | 4 de 35 |
| 5, 6 ou 7 | Nenhum |

A média das seis probabilidades dá **20%**. Isso descreve o sorteio de um impostor antes do clima, sob a hipótese favorável de que a contradição pode ser encontrada. Não mede quantas pessoas errarão. O clima pode ajudar. Diálogo, enquadramento, tempo e falta de referência para identificar o piscar podem piorar a descoberta.

Executei o simulador da porta com as sementes 1 a 10.000. Ele registrou 35.023 impostores, com no mínimo dois sinais, e 34.977 humanos, com no máximo uma mania. Houve zero violações da regra interna. Os dois resultados são compatíveis porque o simulador contabiliza também sinais de voz que a apresentação ainda não reproduz. O lote não simula a campanha completa.

Eu tiraria os três sinais de voz da garantia mínima até que funcionem. Deixaria o clima como bônus. Em seguida testaria a porta com uma estratégia fixa, uma guiada por rumores e outra que prioriza velocidade. O [simulador](../simulation/door_simulator.gd) escolhe a melhor combinação para cada impostor. Essa é uma boa prova de possibilidade, mas um novato não sabe qual combinação escolher. Também conferiria se a pergunta feita realmente exibiu a página com a contradição.

Eu aceitaria que um jogador atento chegue à certeza em alguns encontros. É gratificante aprender. A incerteza pode sobreviver na decisão de gastar mais tempo para confirmar e no que fazer com a resposta. Evitaria resolver a contagem fazendo uma pista válida falhar aleatoriamente.

## Os personagens e a história

“Hoje é o dia. Ontem também era.” A Noiva explica o mundo inteiro numa fala de fogueira. “Separo por rua. As ruas acabaram, mas ajuda.” A pessoa que carrega cartas faz o mesmo por outro caminho. São as melhores evidências de que a premissa de [lore.md](lore.md) funciona fora do documento.

Existe um vício na escrita. Muitas falas têm duas frases curtas, com a segunda revelando a ironia macabra da primeira. Se todo mundo fala assim, o jogador começa a ouvir o autor. Daria à Mãe interrupções práticas, ao Bilheteiro histórias exageradas que alguém contesta e à Noiva silêncios. Alguém precisa falar de um desconforto banal e até fazer rir. Isso cria uma vida que vale a pena preservar.

| Personagem ou encontro | O que eu exploraria |
|---|---|
| Mãe | O pedido para falar baixo deve mudar o comportamento do jogador. Deixe o passageiro do lado baixar a voz. Evitaria depender de uma revelação óbvia sobre o bebê. |
| Acendedor | Faça o jogador conhecer o ritmo com que ele cuida da luz. Se faltar, deixe a tarefa para quem ficou. |
| Noiva | O lugar que ela pede para deixar vazio vale mais que outra página de passado. Um dia alguém ocupa aquele lugar. |
| Menino da máscara | O desenho já o condena à primeira vista. Dê a ele uma ação útil e generosa cedo. Observe quantos o rejeitam pela aparência. |
| Coveira | A ideia de reconhecer alguém que já enterrou é excelente porque envolve outra pessoa presente. Preserve uma explicação humana plausível dentro deste mundo de memórias trocadas. |
| Bilheteiro e entregador de cartas | São boas pontes para o teatro e para a memória dos ausentes. Aproveitaria esses dois antes de ampliar o elenco. |
| Homem de chapéu, encapuzado e médico da peste | Só entrariam quando exigissem decisões novas. Uma máscara que esconde olhos também exige rever quais pistas aquele personagem consegue mostrar. |

Dos três encontros especiais, faria primeiro **o recusado que volta sem mágoa**. A lembrança do jogador se torna uma ferramenta. Evitaria que gentileza sozinha prove a troca. Depois faria **o impostor que não sabe o que é**. Ele põe em dúvida a ideia de que identificar corretamente resolve a questão moral. Dois visitantes juntos ficariam por último, pelo custo de leitura, interação e arte.

### O protagonista e o ciclo

Minha proposta é que o condutor tenha prometido devolver alguém pelo nome. Ele ainda sabe o trajeto, mas já não sabe reconhecer essa pessoa. Isso dá um motivo para acolher estranhos e voltar ao mesmo lugar. Eu revelaria a promessa por um hábito, como conferir uma lista ao embarcar. Evitaria uma biografia longa.

O mundo que preserva funções e perde pessoas é a ideia mais própria do jogo. O teatro é o lugar certo para demonstrá-la. Decidiria primeiro o que termina quando o pano desce. Minha escolha seria deixar os artistas finalmente abandonar seus postos, com o risco de ninguém lembrar quem eram. Uma cadeira vazia e o primeiro silêncio completo da Feira poderiam carregar a vitória.

O ciclo em que a próxima partida acompanha o impostor funciona se existir algo observável entre partidas. Depois desse final, faria o condutor repetir uma frase peculiar que o jogador ouviu da pessoa absorvida. Em outra derrota, não repetiria. Uma pista estável permite dedução sem texto explicativo. A causa cósmica do pulso pode esperar. A relação entre memória, alimentação e cópia precisa de uma regra interna antes de escrever os finais.

## Como eu montaria a partida

### Primeira saída

O cartaz precisa mostrar que falta algo e onde isso será usado. O melhor jeito de ensinar é fazer a primeira pessoa erguer a última página pela fresta. O jogador reconhece a borda rasgada, o papel ou uma palavra que faltava no cartaz. Assim a primeira batida já cria um conflito entre confiança e necessidade.

Deixaria aceitar, trocar ou recuperar a página com o gancho. O risco é a terceira saída ser sempre a mais barata. A troca custa óleo. A recuperação exige tempo na estrada. Aceitar permite ouvir uma informação útil que as outras opções não dão. Ensinar uma alternativa por vez também evita uma primeira tela cheia de explicações.

No retorno, a carruagem come um objeto que alguém acabou de mencionar. Mostre o dono procurando por ele. Se for uma peça indistinta de inventário, a fome será apenas manutenção.

### Segunda saída

O relâmpago que revela a corda na roda-gigante funciona porque transforma uma lembrança visual em habilidade. Garantiria uma forma de rever a posição gastando óleo. A disputa com o gancho precisa distinguir erro de mira, excesso de tração e falha do equipamento pela resposta da corda, do som e da mão.

É aqui que testaria o cerco. O jogador já sabe o que uma batida normal significa. Durante a multidão, reconhecer a batida de alguém que ficou para trás dá um objetivo ao caos. Suspender o Apresentador faz sentido. Se o silêncio também anuncia a batida especial dele, a multidão precisa explicar imediatamente por que o aplauso sumiu.

O mapa deve ter duas saídas por bifurcação. Transformaria a terceira opção do mapa 2 numa decisão posterior. Manteria as janelas confiáveis e experimentaria o mapa enganoso só depois que alguém tiver aprendido a usá-lo. Se o mapa pode mentir e as janelas sempre oferecem a mesma informação de graça, carregar o mapa com duas mãos perde valor. Ele precisa mostrar algo além da curva seguinte.

### Terceira saída

A máscara que só passa no escuro é a melhor inversão da Feira. Mostraria o carrossel desacelerando quando o facho atravessa os cavalos e voltando a girar quando a luz sai. Se o jogador não enxergar a relação, vai perder óleo procurando um ponto de interação.

No teatro, manteria o jogador de costas para a porta, puxando a corda que já aprendeu a usar. Evitaria introduzir qualquer comando novo. O aplauso chegando é suficiente. O último segundo antes do pano cair deveria ser audível mesmo sem música.

Dos quatro finais, o mais fraco seria uma vitória visualmente idêntica depois de um impostor levar um humano. Deixaria o pano descer nos dois casos, mas faria a ausência mudar a última ação. Por exemplo, o condutor estende a mão para devolver as flores a quem já não está ali. Também definiria explicitamente o resultado de chegar sozinho, sem humanos nem impostores, e o que acontece se uma peça obrigatória ficar inacessível.

## Perseguição, fome e equilíbrio

Na branch `teste/trecho153-estrada-3d`, os valores padrão de `game/trial/pursuit_tuning.gd` dão quatro reverências de 14, 10, 6 e 2 segundos. Em `pursuer.gd`, o olhar inicia a reverência, sair dela cancela o restante e a tentativa já foi gasta. Isso cria um problema sutil. O jogador que espia por curiosidade quatro vezes pode consumir toda a defesa sem entender que fez isso.

Mais importante, se observar só paralisa o perseguidor enquanto o jogador também fica ocupado, ambos ficam parados. O ganho é tempo para pensar ou esperar outro acontecimento. Se nada útil acontecer durante a pausa, a estratégia eficiente pode ser nunca olhar. Eu testaria uma reverência que completa o gesto depois que o jogador vira as costas. Mesmo dois segundos para alcançar a manivela já transformam o olhar em uma decisão. O gesto precisa encurtar visivelmente a cada uso.

**A maior ameaça ao equilíbrio é o valor de um corpo extra.** Um passageiro pode vigiar, trabalhar, render uma troca, satisfazer a fome ou ser entregue ao perseguidor. Se o custo do impostor chega só no fim, uma boa estratégia pode ser aceitar todos e gastar primeiro quem parece suspeito. Se o objeto sempre resolve a fome por pouco, a escolha oposta também fica vazia.

Eu compararia quatro maneiras de jogar nas mesmas sementes. Aceitar todos, recusar todos, aceitar só quando a evidência é favorável e aceitar o máximo para sacrificar suspeitos. Mediria chegada ao teatro, humanos vivos, óleo, sacrifícios e quem foi perdido. Separaria vencer de salvar gente. Se a estratégia cruel for viável, isso pode ser interessante. Se for também a mais segura e salvar mais gente, a porta perde a função.

Na fome, daria valor ao objeto pelo vínculo. O lampião do Acendedor pode alimentar a carruagem ou virar o olho. O dono precisa reagir quando o perde. O olho olhando para o condutor é uma ótima semente para a ideia de a carruagem adquirir vontade. O braço que retém parte da coleta deve mostrar o que tomou. Nunca deixaria uma peça obrigatória sumir sem alternativa.

O Apresentador cobra uma decisão imediata. A fome permite antecipação e negociação no acampamento. Preservaria essa diferença evitando duas cobranças consecutivas sem chance de recuperação. Ao apontar uma vítima, manteria a câmera com o condutor e o banco vazio em quadro. Um corte para preto já foi interpretado como morte de quem joga.

## Os outros sistemas

| Sistema | Decisão que eu tomaria |
|---|---|
| Abrir, deixar subir, segurar e ignorar | Antes de confirmar, a pessoa deve conseguir prever onde o visitante vai ficar. Segurar precisa comunicar o esforço de resistir. Ignorar ganha peso se alguém voltar. |
| Banco, estribo, janela e clandestino | Manteria um custo visível para quem viaja fora e uma oportunidade de perceber a entrada clandestina. A janela coberta protege e tira informação. Uma batida que bloqueia todos os outros postos apaga essa escolha. |
| Óleo, tempo e paciência | O óleo compra visão, a paciência limita a conversa e o aplauso pressiona a viagem. Testaria primeiro dois juntos. Se errar uma pergunta também custa a luz e um passageiro, fica difícil aprender. |
| Porão | Poucos espaços sem grade. A escolha interessante é qual lembrança abandonar. Só investiria em encaixar formas se a organização física trouxesse uma decisão nova. |
| Fogueira e ofícios | Manteria o acampamento explorável e curto. Um rumor que altera a próxima conversa, uma troca e a escolha de quem viaja bastam. Daria um motivo para levar a pessoa que seria mais útil deixar em segurança. |
| Enxertos, móveis e equipamentos | Primeiro o olho. O braço depois que o gancho funcionar bem. Móveis decorativos podem continuar decorativos. Uma cabine onde tudo exige operação perde a sensação de abrigo. |
| Sanidade | Adiaria. Mapa adulterado, impostores, memórias falsas e rumores já põem a percepção em dúvida. Uma regra adicional que invalida os sentidos ameaça a confiança nas pistas. |
| Regiões futuras | Faria o Vale Mudo em seguida, pelo contraste entre escutar e produzir som. O Charco pode repetir a atual decisão de saquear sob pressão. Exigiria que o chão mudasse a rota de saída para diferenciá-lo. Guardaria Catedral e Estação até a Feira provar o ciclo. |

## Medo, arte e som

As prévias do [teatro](../arte/cenarios/feira/previa_270px/_composicao_parada_teatro_mascaras_v2.png) e da [roda-gigante](../arte/cenarios/feira/previa_270px/_composicao_parada_roda_gigante_ceu_rasgo.png) mostram o que vale proteger na passagem para 3D. O vazio preto entre as cortinas e a vela isolada guiam o olho imediatamente. Na roda, nuvens, aros, chão e estruturas competem pela mesma faixa de luminosidade. A corda precisa de uma silhueta clara na hora do clarão. O vermelho da bilheteria já chama mais atenção que boa parte da roda.

Na [folha de retratos](../arte/retratos/previa_160px/_folha_lote80.png), a boneca, o bastão e o véu identificam pessoas mesmo pequenas. Já as órbitas escuras dificultam ler pálpebras. Testaria a fresta na resolução final, em tela pequena, com a lanterna oscilando. Se os observadores reconhecem a Noiva e erram repetidamente quando ela pisca, preservem o retrato e mudem a luz local ou a duração do gesto. Uma prévia antiga da cabine contém interface de depuração e não serve para julgar a interface atual.

Eu manteria o murmúrio e a fala escrita. Daria ao jogador como acelerar o texto sem apagar uma pista sonora. Testaria fones, alto-falantes e som desligado. A voz vindo do lado errado precisa de equivalente para quem não usa estéreo. O aplauso merece espaço próprio na mixagem. Música, batimento e respiração crescendo juntos podem esconder justamente a distância que o jogador precisa ouvir. Ofereceria controle de tremor, clarões e velocidade do texto.

### O que aproveitar dos cartões em andamento

1. [Conversa no banco](https://trello.com/c/2TCkD9gH) e [madeira que se contrai](https://trello.com/c/OBC3da2z) entram primeiro. Uma cria afeto e a outra ensina a ler a carruagem.
2. [O recusado na janela](https://trello.com/c/W9FzUED7) ou [a voz na estrada](https://trello.com/c/uUeiKm9P) funcionam como consequência. Usaria um deles por recusa. Às vezes deixaria apenas silêncio.
3. [O passageiro que muda de pose](https://trello.com/c/wg9zwWSe) é bom se o movimento puder ser humano. Teletransportá-lo entre bancos pode parecer erro de continuidade ou uma prova falsa de impostura.
4. [O braço na janela](https://trello.com/c/7LnrrMBl) e [a escotilha](https://trello.com/c/6SZOnBWm) esperariam. A cabine já disputa a atenção do jogador em várias direções. Cuidado para não transformar cada viagem numa ronda obrigatória por todas as aberturas.

## Engenharia e produção

A separação entre comandos, regras, fatos, conteúdo e apresentação permite repetir uma partida e investigar uma consequência. A fraqueza apareceu justamente na fronteira entre regra e cena. O registro pode dizer que uma pista foi vista enquanto nada mudou na tela ou no áudio. Criaria testes que acompanham cada pista do sorteio até a manifestação correspondente. Salvar e restaurar o estado também precisa de um teste pela entrada real do jogo. [RunSave](../core/save/run_save.gd) existe e [Game](../game/game.gd) ainda aponta a integração como pendente.

Executei o GUT no Godot 4.7.2 sem janela. Foram 1.498 testes em 79 scripts, 1.496 aprovados, um pendente por falta de captura do mouse e um sem nenhuma verificação executada. A execução saiu com código 1. No [teste do punho](../tests/game/test_lantern_fist.gd), as verificações ficam dentro de um laço sobre cortes da geometria. Conferiria primeiro se algum ponto foi obtido ou se o punho já passa inteiramente além da parede. Não aceitaria o teste vazio como confirmação de enquadramento.

O log também mostrou 56 erros de chamada adiada de `pose_arms`, quatro nós órfãos e recursos ainda em uso na saída. Reproduziria a criação e remoção da multidão no mesmo quadro e verificaria o tempo de vida de `body` em [crowd.gd](../game/stop/crowd.gd). O log sozinho não prova um vazamento ao longo de uma partida normal. Não executei a suíte gráfica com renderizador.

No quadro, a consulta retornou 54 cartões no Backlog, 18 em A fazer, 9 em andamento e 118 em Pronto. Vários em andamento são experimentos da mesma cena. Para duas pessoas, eu manteria uma tarefa de integração da partida e uma de validação de conteúdo ativas. Cada ideia experimental precisa de uma decisão de incorporar, modificar ou guardar. A contagem de cartões concluídos não mede a proximidade do lançamento.

## Próximo teste

Manteria a decisão de construir a partida inteira. Durante a implementação, testaria uma sequência curta com desfecho próprio. O jogador encontra a página, ouve uma história no banco, precisa decidir entre investigar e vigiar a estrada, volta e descobre o custo de alimentar a carruagem. Na segunda saída, alguém se lembra do que aconteceu. Essa sequência mostra se as partes se sustentam juntas.

| Grupo sugerido entre os 10 a 12 convidados | O que observar sem ensinar |
|---|---|
| 3 pessoas na porta | Qual foi a primeira pista descrita espontaneamente? Após três encontros, repetem a mesma sequência? Conseguem explicar uma suspeita equivocada? |
| 3 na estrada | Depois de ver a reverência, o que fazem com o tempo ganho? Identificam quem foi levado? Percebem o efeito da lanterna no carrossel? |
| 4 a 6 na partida completa | Em que momento sabem por que sair de novo? Quem fazem questão de salvar? Qual decisão atribuem ao desfecho? Quanto tempo passam sem tomar decisão? |

Guardaria quem já jogou para uma segunda sessão com outra semente. É nessa volta que se descobre se o mistério virou rotina. Os 35 a 45 minutos previstos são uma hipótese. Se a história fecha em 25, não acrescentaria dez minutos de estrada para atingir a meta.

Ao final, pediria “Me conta o que aconteceu com quem viajou com você”. Se a pessoa lembrar de alguém pelo nome ou por um gesto e disser o que faria diferente, há material para expandir. Se descrever apenas os comandos e os sustos, eu investiria nos vínculos e nas consequências antes de produzir outra região.
