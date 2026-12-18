# A Carruagem — brainstorm de mecânica, arte e ferramentas

Dec 14, 2026 · Matheus, em brainstorm com o Claude

## Status deste documento

Este documento junta o primeiro brainstorm sobre como **A Carruagem** seria construída: parte gráfica, mecânicas, som e ferramentas. Ele parte do esboço do Leonardo e das duas pranchas de concept art geradas por IA.

**Nada foi construído ainda.** O brainstorm foi pausado de propósito para o Leonardo ler e opinar. As próximas decisões só serão tomadas depois dessa leitura.

Como ler:

- **Decidido:** escolhido pelo Matheus durante o brainstorm. Ainda pode ser revisto pelo Leonardo.
- **Proposta:** sugestão do Claude que ainda não foi discutida a fundo. Pode ser trocada sem custo.

O jeito mais fácil de opinar é comentar no PR, direto na linha do trecho.

## Direção gráfica

**Decidido: o jogo segue um caminho híbrido.** O interior da carruagem é 3D, o mundo lá fora é 2D pintado e quem bate na porta é um retrato 2D. O alvo é ficar fiel às pranchas.

**Por que não seguir o "low poly PS1" do esboço:** as pranchas não são PS1. São ilustrações densas em pixel art pintada, e boa parte desse detalhe vem da pintura, não da geometria. Em 3D com câmera livre o clima fica certo, mas a fidelidade fica por volta de 70%. Como o jogador vive confinado na carruagem e só vê o mundo por janela, periscópio e fresta, o 2D pintado entra exatamente onde ele olha de perto.

| Caminho | Como funciona | Fidelidade às pranchas | Situação |
| --- | --- | --- | --- |
| A. 3D completo com filtro | Tudo 3D low poly, com shader de paleta | Média | Descartado |
| **B. Híbrido** | Interior 3D; exterior e retratos 2D | Alta | **Escolhido** |
| C. 2D em telas fixas | Vistas paradas, estilo apontar e clicar | Altíssima | Descartado: perde a sensação de estar dentro e cada ângulo vira uma pintura |

### Como a imagem final é montada (proposta)

1. **Interior da carruagem em 3D:** uma cabine pequena e detalhada. É o único lugar onde a câmera se mexe livremente, e é onde vai o orçamento de modelagem.
2. **Exterior como "palco de teatro":** cada região é pintada em camadas recortadas (céu, montanhas, moinho, árvores, cerca). Cada camada vira um painel plano posicionado a uma distância no espaço 3D. A carruagem anda por entre os painéis, que ficam dos dois lados da estrada. **Decidido (16/12, Leonardo, card #48):** a porta fica no fundo da carruagem, que anda para longe dela. As janelas das laterais mostram o parallax, e a fresta da porta mostra a estrada ficando para trás. Não há janela da frente, então o caminho que vem não se vê. A névoa esconde onde os painéis surgem e somem.
3. **Retratos 2D na porta,** com animação leve (ver a próxima seção).
4. **Um shader por cima de tudo**, que costura o 3D e o 2D: render em baixa resolução (por volta de 480×270), paleta sépia e preto de cerca de 12 tons com dithering, um canal reservado para o vermelho de destaque (lanterna, janelas, lua), grão de papel e vinheta.
5. **A paleta é extraída das próprias pranchas** por script, para não ser escolhida no olho.
6. **Interface 2D pura,** no estilo xilogravura das pranchas: diário, mapa, placas Abrir / Segurar / Ignorar, grade de equipamento, grade do porão, cartas de enxerto. É a parte mais fácil de deixar idêntica à referência.

Fica para depois: criaturas animadas fora da carruagem. No começo, bastam silhuetas 2D atravessando a névoa.

## Arte por IA e animação dos retratos

**Decidido:** a arte será gerada por IA, padronizada ao máximo. O Claude integra e dá movimento. Quem aparece na porta tem uma animação idle (respiração) e, se estiver chovendo, a chuva se move junto.

### Movimento a partir de uma imagem só (proposta)

Nada é desenhado quadro a quadro. Cada pose extra gerada na IA é mais uma chance de o personagem sair diferente, então o movimento vem de efeitos sobre uma única imagem.

| Efeito | Como funciona | O que precisa ser gerado |
| --- | --- | --- |
| Respiração | Shader deforma só peito e ombros, guiado por uma máscara | Nada; a máscara sai do contorno e pode ser ajustada à mão |
| Piscar / olho que brilha | Troca por uma variante do rosto por alguns quadros | Uma variante por inpainting |
| Casaco e cabelo ao vento | Ondulação com máscara | Nada |
| Lanterna tremeluzindo | Luz 2D sobre o retrato, com relevo falso gerado (ex.: Laigter) | Nada |
| Chuva | Camadas atrás e na frente da pessoa, gotas no vidro, respingos no chapéu | Nada |
| Relâmpago | A paleta clareia por 2 a 3 quadros | Nada |

O relâmpago também vira mecânica: por um instante ele revela o que a fresta escondia.

**Decidido (16/12, Matheus, card #44):**
- O relevo para a lanterna sai do pipeline de arte, calculado pelo brilho da imagem, como o Laigter faz por padrão. Ele tem teste e não pede passo manual por retrato (`tools/art_pipeline/LEIAME.md`).
- O olho que reflete a lanterna brilha num tom claro da paleta, sem a marca de vermelho.
- O sinal do ritmo do piscar é piscar demais, igual à mania "piscar muito" dos humanos.
- O retrato mostra um sinal só depois que o núcleo o registra como visto. A sombra no relâmpago é uma silhueta tirada do contorno, não uma luz de verdade: uma luz vinda do lado da carruagem seria bloqueada pela própria carruagem.

Fica para depois: cabeça virando e boca falando. Isso exige separar partes e montar esqueleto 2D, o que com arte de IA obriga a completar por inpainting o que fica escondido atrás dos braços.

### Padronização (proposta)

O maior padronizador é o pipeline do jogo, não o gerador. Toda imagem passa por um script que:

1. remove o fundo (ferramenta local e gratuita, como rembg);
2. encaixa num molde fixo de tamanho e enquadramento;
3. reduz para a resolução do jogo, no máximo aproximando o tom da paleta. A baixa resolução esconde erros típicos de IA (mãos, texturas). **Decidido em 14/12:** a conversão para a paleta com dithering acontece só no shader final, para a luz do jogo (lanterna, relâmpago) não ser pontilhada duas vezes (ver `docs/stack-tecnica.md`).

No lado de quem gera:

- prompt-base fixo e as duas pranchas como referência de estilo em toda geração;
- cada camada de cenário gerada separada, sobre fundo liso, em vez de recortar uma cena pronta;
- retratos sempre no mesmo enquadramento: da cintura para cima, de frente, fundo liso.

**Limitação:** o mesmo personagem em estados diferentes (o sobrevivente recusado que reaparece hostil ou morto) é o ponto mais fraco da IA. Uma saída de design é mostrar esses reencontros de longe, em silhueta ou de costas.

## Escopo da primeira versão

**Decidido:** a primeira versão é curta, cerca de 2 horas numa run boa. Ela seria lançada com créditos completos, como um beta, antes de expandir o mundo.

### Estrutura (proposta)

| Parte | Duração | Conteúdo |
| --- | --- | --- |
| Prólogo | ~10 min | Encontrar a carruagem; a primeira batida na porta funciona como tutorial |
| Refúgio, entre regiões | ~5 min cada | Rumores, escolha da próxima região, enxertos, alimentar ou não a carruagem |
| O Vale Mudo | ~30 min | Navegação pelo som |
| A Feira dos Sorridentes | ~30 min | Batidas em sequência, confiança sob pressão |
| O Charco de Ossos | ~30 min | Ler o terreno e decidir quanto saquear |
| Final | ~15 min | A Catedral Afogada e a revelação do que a carruagem é |

- As três regiões são as do esboço, porque já têm mecânica pensada. A Estação das Últimas Horas fica para a expansão.
- O jogador escolhe a ordem das três pelos rumores, o que dá peso a em quem acreditar sem custar conteúdo extra.
- O refúgio fica mínimo: conversas, sobreviventes e pistas da dedução, sem construção nem gerenciamento.

**Volume de arte estimado:** ~70 camadas de cenário para as estradas, mais ~45 para os pontos de parada da exploração (ver "Exploração das regiões"), ~12 visitantes na porta (~40 imagens contando variantes), 1 interior 3D com ~6 enxertos visíveis, ~8 cartas de enxerto e a interface.

**Pensado para expandir:** cada região e cada sobrevivente é um arquivo de dados com uma pasta de arte. Uma região nova exige arte e roteiro, não reescrever código.

### Lançamento e créditos (proposta)

- **itch.io** para um beta gratuito; ou **Steam Playtest**, um beta gratuito ligado à página da loja, que depois vira a do jogo completo.
- A Steam exige declarar o uso de IA na arte.
- Sons, fontes e demais recursos de terceiros só com licença CC0, CC BY ou OFL. Licenças não comerciais (NC) bloqueariam vender a versão completa.
- Uma pasta de créditos registra origem e licença de cada item no momento em que entra no projeto.

## Exploração das regiões

**Decidido:** cada região ganha uma camada de exploração para achar recursos, itens e pistas, no espírito do Dredge, mas do tamanho do nosso escopo. Do Dredge vem a tensão de "pego mais uma coisa ou volto agora?". Como lá, o jogador nunca sai do veículo: tudo o que ele coleta vem de dentro da carruagem.

O desenho tem cinco peças, todas decididas na forma, com os detalhes propostos:

1. **Mapa da região** no diário, em xilogravura, com pontos ligados por estradas.
2. **Estradas:** o trajeto entre dois pontos, em primeira pessoa.
3. **Paradas:** um ponto de interesse, onde se procura e se coleta.
4. **Pressão:** quanto mais longe e por mais tempo, pior.
5. **Porão:** espaço limitado para tudo o que se leva de volta.

### Por que mapa com pontos e não andar livre (decidido)

| Caminho | Como funciona | Situação |
| --- | --- | --- |
| A. Andar livre | A carruagem anda em qualquer direção pelo exterior | Descartado: os painéis do "palco de teatro" só funcionam vistos de frente. Andar livre exigiria cenário visto de todos os lados, navegação e colisão, e a arte por IA não segura isso no nosso escopo. |
| **B. Mapa com pontos e estradas** | O jogador escolhe no mapa para onde ir; cada estrada é um trecho de palco | **Escolhido:** reaproveita o palco e mantém a decisão de rota |
| C. Travessia em linha, coletando no caminho | A região continua um trajeto único, com coisas para pegar pela janela | Descartado: sem escolher rota nem quando voltar, some justamente o que queríamos do Dredge |

### Mapa (proposta)

- **8 pontos por região** na primeira versão, ligados por estradas. O desenho do mapa é fixo; o que existe em cada ponto e quais rumores são verdadeiros são sorteados a cada run.
- **Névoa sobre o que não foi visto:** o protagonista desenha o mapa no diário conforme avança. Um ponto só aparece quando alguém fala dele ou quando a carruagem passa perto.
- **Rumores marcam pontos:** o que os sobreviventes contam no refúgio vira uma anotação no mapa ("o comboio parou perto do moinho"). Como os rumores podem mentir, a anotação também pode.

### Estradas (proposta)

- Escolher uma estrada no mapa leva a um trecho curto em primeira pessoa (de 30 segundos a 2 minutos), feito com os painéis do palco da região.
- **A mecânica de habilidade da região mora nas estradas:** navegar pelo som no Vale Mudo, ler o chão no Charco de Ossos. Algumas estradas são mais perigosas e mais curtas, outras mais seguras e mais longas.
- A porta pode bater no meio de uma estrada, como já previsto.

### Paradas (proposta)

- Chegar a um ponto para a carruagem diante de uma **vista fixa**: um painel de 3 ou 4 camadas visto pela janela, pelo periscópio e pela fresta. A câmera continua dentro da cabine.
- **Procurar:** o periscópio aproxima, a lanterna revela, o relâmpago mostra por um instante o que a escuridão escondia. Coisas que dá para pegar aparecem como detalhes na pintura, não como ícones brilhando. O relâmpago deixa de ser busca e vira clima (card #85, ver "O relâmpago vira clima").
- **Coletar sem sair, pela escotilha:** a ferramenta base é um gancho preso a uma corda, num minijogo curto (de 5 a 15 segundos) de mirar e puxar. O risco: algo segura do outro lado. Soltar perde o item; insistir pode trazer o item, um ferimento, perda de sanidade ou algo pior.
- **Enxertos mudam a coleta:** por exemplo, um braço da própria carruagem alcança mais longe, mas ela fica com parte do que pega. É o que o brainstorm já pede dos equipamentos: abrir mecânicas, não só somar números.
- O Charco de Ossos já tinha "decidir quanto saquear antes de o chão fechar". Nele, essa mecânica vira as paradas.

Como as paradas entraram no jogo (card #55, tudo **Proposta**):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Onde a vista fica | Atrás da carruagem e à direita, virada para o banco. Assim a mesma pintura aparece na janela da direita, na fresta e no periscópio | Ao lado da estrada, como as outras camadas: a fresta nunca a mostraria |
| Que busca mostra cada achado | Cada achado diz quais buscas o mostram. O que está **à vista** já está pintado desde a chegada, pequeno demais para ler da janela, e o periscópio aproxima. O da lanterna aparece enquanto ela está erguida na janela. O do relâmpago, só no clarão | Qualquer busca mostra tudo: aí basta a mais barata, e as três viram uma só |
| O que há em cada parada | Sorteado uma vez por run, junto com o mundo da região. O achado de que um rumor fala existe exatamente quando o rumor é verdadeiro | Sortear na chegada: a ordem das visitas mudaria o que há nos pontos |
| Quanto custa procurar | A busca com a lanterna gasta óleo; o periscópio e o relâmpago, nada (#57, ver "Pressão") | Inventar um custo agora e trocar depois |
| Se alguém bate à porta | A busca para e o periscópio baixa, até a porta ser respondida | Deixar procurar com alguém batendo: a porta perderia a urgência |
| Lanterna | Fica na janela até a carruagem partir, ou até ser erguida para quem está na porta | Erguer e baixar à mão: mais um botão sem decisão nenhuma |

O card #85 revê esta tabela: a janela vira um posto da cabine, o relâmpago cai sozinho e a lanterna é levada à mão (ver "A cabine em primeira pessoa, o clima e o relógio").

Como o gancho entrou no jogo (card #56, tudo **Proposta**, menos a última linha):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que dá para fisgar | Depois de procurar na visita: o que a busca mostrou e o que já estava à vista. O achado do relâmpago é fisgado depois do clarão, no escuro e de memória | Fisgar qualquer ponto da pintura: procurar deixaria de importar |
| Errar | O achado continua lá, mas cada lançamento na parada, certo ou errado, aumenta a chance de algo segurar a corda | Errar perde o achado: pune a mira e não cria o "lanço mais uma vez?" |
| Algo segura | A corda conta o que é, sem texto: parada é entulho, puxando num ritmo é algo vivo. O jogador observa quanto quiser antes de puxar | Sortear às cegas: insistir viraria cara ou coroa |
| Insistir | Puxar quando a corda cede e aliviar quando ela puxa, por uns 4 segundos. Soltar perde o achado e mais nada | Apertar um botão e ver o resultado |
| Quanto custa perder | Entulho: só o achado. Algo vivo: o achado e mais um castigo. Vencer algo vivo também pode ferir a mão. Com a mão já ferida, perder para algo vivo leva o gancho no lugar dela, para insistir contra ele nunca sair de graça | Um castigo só para tudo; com a mão já ferida, perder custar só o achado, como soltar |
| Quanto dura | Mão ferida (a mira treme) e gancho perdido (nada de coletar) duram até o refúgio | Curar com o tempo: ninguém voltaria por causa disso |
| Os três castigos (**Decidido** pelo Leonardo em 17/12) | Mão ferida, gancho perdido e, bem mais raro, alguém deixado de fora segue a corda e bate à porta. Os números ficam em `content/defs/balance_def.gd` | Só um deles |

### O que se encontra (proposta)

| Achado | Para quê |
| --- | --- |
| Suprimentos (comida, óleo, remédio) | Manter o refúgio e a lanterna |
| Enxertos | Equipar a carruagem |
| Pistas (páginas, objetos, marcas) | O mistério do mundo e da carruagem, e a dedução do traidor |
| Sobreviventes | Ninguém entra direto: quem é achado numa parada vem bater na porta, e a decisão de confiança acontece como em qualquer visita |

### Pressão (proposta)

- **O óleo da lanterna** é o relógio. Cada estrada gasta um pouco. Ele aparece na própria chama dentro da cabine, que diminui, nunca numa barra na tela.
- **Quanto mais longe e por mais tempo, pior:** a sanidade cai mais rápido e a porta bate mais. Sem óleo, o periscópio fica cego e a lanterna não revela mais nada nas paradas.
- **O jogador decide quando voltar.** Voltar também gasta óleo, estrada por estrada, pelo caminho conhecido. Ir longe demais pode deixar a carruagem sem luz na volta. É o equivalente ao pânico da noite no Dredge.

Como o óleo entrou no jogo (card #57; as quatro primeiras linhas são **Decidido** pelo Leonardo em 17/12, o resto é **Proposta**):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que gasta óleo | Cada estrada, na ida e na volta, e cada busca com a lanterna numa parada. O periscópio e o relâmpago não gastam | Só as estradas: o tempo parado não pesaria |
| O que muda sem óleo | Só nas paradas: o periscópio fica cego e a lanterna não revela nada. O relâmpago segue mostrando, e o que está à vista vem com ele. Na porta, a lanterna e o periscópio seguem revelando sinais | Apagar também a porta: mexeria no N/M dos sinais e pediria o simulador de novo |
| A porta bate mais | Fica para a sequência da Feira (#49). O núcleo já mede quão longe e há quanto tempo a carruagem está fora (`expedition_strain`), e essa medida segue contando com a lanterna vazia | Criar agora o sistema que decide quando alguém bate |
| Onde a lanterna se enche | Cheia a cada volta ao refúgio. Quando o porão (#58) existir, o óleo achado nas paradas passa a decidir quanto o refúgio tem | O óleo pescado encher a lanterna na hora |
| Comprimento da estrada | Cada estrada tem um comprimento (de 1 a 10), e cada unidade queima o mesmo tanto. As cinco da Feira têm 1 | Um custo só por estrada: "mais longe" seria só contar estradas |
| A última gota | A busca com a lanterna que gasta a última gota acende a parada até a carruagem partir, e o periscópio enxerga por essa luz. Até lá, a chama fica morrendo | A lanterna apagar no meio da busca: a última gota se perderia |
| A chama | Quatro estados: cheia, baixa (metade gasta), morrendo (80% gasta) e apagada. Ela diminui e escurece a cabine; apagada, a cabine fica no escuro | Uma chama que diminui sem degraus: a tela leria o número exato, contra "nunca uma barra" |
| Números iniciais | A lanterna leva 12; cada unidade de estrada gasta 2; a busca com a lanterna gasta 1. Dá a volta inteira da Feira (5 estradas) com duas buscas de lanterna, e não as quatro paradas com lanterna. Os números ficam em `content/defs/balance_def.gd` e no `.tres` da lanterna, para o playtest (#53) ajustar | — |

O card #85 revê esta tabela: a estrada continua gastando, a lanterna acesa passa a gastar também por tempo, e o escuro faz a porta bater mais cedo (ver "O relógio, a lanterna e a luz").

### Porão (proposta)

- Uma grade dentro da cabine, como a de equipamento: cada achado ocupa um formato.
- **Sobrevivente ocupa espaço de carga.** Resgatar alguém significa deixar suprimento para trás, e isso vira decisão.
- O porão esvazia no refúgio, onde os suprimentos viram estado escondido (refúgio alimentado, óleo, remédio).

### Custo de arte (proposta)

- **Mapa:** um desenho de interface por região (3 no total), mais as anotações de rumor como carimbos reaproveitados.
- **Paradas:** pontos da mesma região dividem céu e fundo. Cada ponto pede 1 ou 2 camadas próprias de primeiro plano, cerca de 15 por região, ou ~45 nas três.
- **Achados:** ícones pequenos para o porão, em xilogravura (cerca de 25).
- **Estradas:** reaproveitam as ~70 camadas que já estavam previstas para as regiões.
- Se o volume apertar, o primeiro corte é ter 6 pontos por região em vez de 8.

### No primeiro protótipo (proposta)

Uma região com 4 pontos, o gancho sem enxertos, o óleo e o porão. Isso basta para testar se "volto ou arrisco mais um ponto" gera tensão antes de produzir arte para as outras regiões.

## Consequências e finais

**Decidido:** as consequências têm peso real e alto, porque são uma das mecânicas principais. Quando elas se acumulam, eventos disparam **finais ruins que encerram a jornada**, e um final ruim **reinicia a run inteira**.

### Como funciona por dentro (proposta)

- **Estado escondido, nunca uma barra:** o jogo registra o destino de cada sobrevivente, o quanto a carruagem foi alimentada e com quem, os infiltrados no refúgio e a sanidade. O jogador sente esse estado pelo mundo, sem ver números.
- **Finais como regras de dados:** cada final tem uma condição, conferida em pontos fixos (voltar ao refúgio, entrar numa região). Um final novo é uma regra nova, não código novo.
- **Avisos antes do fim:** barulhos no refúgio à noite, a carruagem rejeitando enxertos, sobreviventes cochichando. Quem presta atenção sente o fim chegando.
- **Sem desfazer escolhas:** decisões de confiança ficam gravadas no instante em que acontecem. Morrer num desafio de habilidade só devolve ao começo do trecho, com as escolhas mantidas. Sem isso, daria para abrir a porta, ver o resultado e morrer de propósito para tentar de novo.
- **Cada final fecha com uma página do diário** em xilogravura, contando o que levou até ali.

### Exemplos de finais ruins (proposta)

| Final | Gatilho |
| --- | --- |
| O refúgio caiu | Infiltrados demais vivendo entre os sobreviventes |
| Ela te escolheu | Alimentar demais a carruagem; ela não precisa mais de você |
| Fome | Nunca alimentá-la; ela para no meio de uma região |
| Sozinho | Recusar ou perder todo mundo |
| A porta aberta | Sanidade no fundo; você abre para tudo o que bate |

### Para o reinício não cansar (proposta)

- **Os finais ruins revelam o mistério:** cada um mostra um pedaço da verdade sobre a carruagem e o mundo que a run boa não mostra. O jogador volta sabendo algo novo.
- **Só sobrevivem entre runs** a galeria de finais e o diário de lore descoberto.
- Diálogos já vistos podem ser pulados e o prólogo encurta a partir da segunda run.
- Uma run que termina mal tende a durar de 40 a 90 minutos.

## A porta: sinais e investigação

**Decidido:** a natureza de cada pessoa (humano ou impostor) é **sorteada a cada run**, inclusive a dos personagens principais. Só a observação dos sinais separa um do outro. O jogador leva de uma run para a outra o saber ler, não o saber quem é quem.

### A regra que segura o sorteio (proposta)

As **pessoas** mudam a cada run; as **regras das criaturas** são fixas. Se o impostor não respira numa run, isso vale para todas. É o mesmo princípio de Papers, Please e No, I'm Not a Human.

### Sinais (proposta)

Boa parte dos sinais sai dos mesmos sistemas de animação do retrato, então não exige arte nova por impostor.

| Sinal | Como aparece |
| --- | --- |
| Não respira, ou respira fora de ritmo | Shader de respiração desligado ou alterado |
| A chuva não molha | As gotas atravessam a figura |
| Sem sombra no relâmpago | O flash revela o fundo, mas não a silhueta |
| Olho reflete a lanterna | Brilho na camada dos olhos |
| Pisca demais, ou nunca | Ritmo da troca dos olhos |
| Batida errada | Ritmo regular demais, ou na altura errada da porta |
| Fala distorcida | Repete frases, responde ao que não foi perguntado, sabe o seu nome |
| Voz no lugar errado | A figura está na fresta, o som vem de cima ou de trás |
| Tom que escorrega | O timbre imitado desafina no meio da frase |

### O lado individual de cada visitante (decidido, detalhes propostos)

A **personalidade é fixa**, escrita no roteiro do personagem; só a natureza é sorteada.

- **Temperamento:** quanta paciência a pessoa tem.
- **Ponto sensível:** uma ação que custa o dobro com ela, como a pergunta que ofende o orgulhoso ou a lanterna no rosto do ferido.
- **Abertura:** o que a faz revelar mais, como dizer o nome de um conhecido ou ficar em silêncio.
- **Manias:** gaguejar, piscar muito, respirar pesado por um ferimento. São os sinais falsos dos humanos.

**Decidido (17/12, Matheus e Leonardo, card #47; implementado no card #79): a abertura não tem botão.** Ela vem da postura do jogador naquele encontro: acolher quem está fragilizado, mostrar firmeza a quem é firme, esperar calado com quem espera.

- "Perguntar" abre uma lista curta de perguntas do roteiro do visitante. Cada pergunta tem um tom escondido nos dados: acolher, confrontar ou neutro.
- Cada visitante tem uma condição de abertura nos dados: os tons escolhidos e as ações feitas ou evitadas no encontro. Por exemplo, a mãe de `docs/visitantes.md` se abre com quem pergunta se o filho está bem e não ergue a lanterna.
- Cumprida a condição, uma pergunta nova entra na lista como qualquer outra, sem nenhum indicativo.
- Se o jogador a escolher, a abertura acontece: a pergunta custa menos paciência, e a resposta é a fala mais longa do roteiro. Na impostora, ela é uma pergunta como as outras: mostra os sinais da fala que perguntar já mostra (tom que escorrega, frases repetidas), e nenhum sinal novo.
- A dica para achar a abertura vem dos rumores do refúgio ("não aponta luz pra ela"), nunca de um texto na tela.

Como a personalidade é fixa, os sobreviventes do refúgio podem contar sobre ela ("o ferreiro gagueja desde criança"). Os rumores viram ferramenta de investigação, e o impostor que imita o ferreiro talvez não copie a gagueira. A escrita fica viável: cada personagem tem um roteiro só, e o impostor o imita com distorções por regra. A escrita dupla fica no que acontece depois que ele entra no refúgio.

### Rumores do refúgio (decidido)

**Decidido (16/12, os dois, card #70):**

- **Todos os sobreviventes do refúgio dão rumores** sobre os personagens que ainda vão aparecer.
- **Os humanos dão rumores corretos. Só o impostor mente**, e de forma sutil: fica ambíguo, ou mente sobre uma mania (diz que alguém gagueja quando não gagueja). Assim ele leva o jogador a recusar um sobrevivente de verdade. É a resposta do card #70 à pergunta "que custo cobra o impostor que entrou no refúgio?".
- **Vale para os rumores sobre personagens.** Os rumores sobre lugares, que viram anotações no mapa (ver "Mapa"), seguem como proposta.
- **O rumor é uma dica, não uma certeza.** Saber que a costureira pisca muito só descarta essa suspeita. Na porta, o impostor ainda pode errar outras manias e comportamentos, ou até conhecer a mania e imitá-la, deixando escapar algo em outro ponto.

### Investigar custa caro (decidido)

Cada visitante tem paciência para umas 3 ou 4 ações antes de desistir, forçar a porta ou ir embora: perguntar, abrir a fresta, olhar pelo periscópio, erguer a lanterna, esperar (um relâmpago, até o card #90). Investigar mais deixa a decisão mais fácil, mas cobra. Todos os custos abaixo entram, equilibrados (o card #85 troca "esperar um relâmpago" por "esperar" calado na porta, que pode trazer um relâmpago, e faz a paciência cair também com o tempo):

| Quem paga | Custo |
| --- | --- |
| O visitante | Paciência: a batida acelera e a voz sobe; um humano interrogado demais entra no refúgio desconfiado de você |
| A região | Vale Mudo: falar faz barulho. Feira: outros esperam na fila. Charco: parado, o chão fecha sobre as rodas |
| Você | Encarar demais pela fresta desgasta a sanidade; abrir a fresta ou erguer a lanterna expõe você |
| O impostor | Percebe a investigação e corrige a falha, ou parte para a força antes |
| Os enxertos | Periscópio mais nítido custa mais sanidade; trancas dão segurança mas atrasam abrir; lanterna santa revela sinais mas atrai outras coisas |

### Equilíbrio para não punir demais (proposta)

- As primeiras 1 ou 2 ações são quase de graça; o custo sobe com a insistência.
- Teto de castigo por encontro: região, visitante e sanidade nunca pesam todos ao máximo na mesma porta.
- **Decidido (15/12, Matheus, card #45):** o preço da ação nunca aparece. O jogador o deduz pela reação de quem está lá fora: um suspiro, as batidas que apressam, a voz que sobe, os murros na porta, e um recuo mais forte quando a ação acerta o ponto sensível. Ler a paciência vira mais um elemento da investigação. Substitui a proposta anterior, "o preço é visível antes da ação".
- A correção do impostor deixa rastro: a mudança repentina ("não respirava, agora respira") é ela mesma um sinal.
- A sanidade se recupera por escolhas (uma conversa com alguém de confiança, uma noite tranquila), não por rotina.
- Todo impostor mostra pelo menos N sinais, e humanos mostram no máximo M sinais falsos. A sanidade baixa injeta sinais falsos nos dois.
- Todos os números ficam num arquivo de dados, ajustável sem mexer em código. Um simulador joga milhares de runs sorteadas e confere que toda run é resolvível por observação, que todo final é alcançável e que nenhuma combinação trava o jogo.

## A cabine em primeira pessoa, o clima e o relógio

Card #85, brainstorm do Leonardo com o Claude em 17/12, revisto no mesmo dia pelo parecer frio do `/critico`. **Decidido** marca o que o Leonardo escolheu, também quando ele pediu as saídas recomendadas do parecer; **Proposta**, o que o Claude sugeriu e ninguém decidiu. Esta seção muda trechos Decididos (a câmera sentada do #42, a lista de ações de "Investigar custa caro", o relâmpago como busca do #55, o óleo do #57, o ponto sensível do acendedor e a abertura da noiva do #47 e a seção 11 da arquitetura): ela só vale quando o Matheus aprovar a PR.

**Por quê:** no primeiro teste jogado (17/12, com a `main` em `f0f40b5`), a câmera sentada que gira com o cursor na borda da tela não funcionou. Alguns comandos clicados não responderam, e o diálogo na porta ficou confuso, com saudação, reação, perguntas e investigações amontoadas numa placa só. O relâmpago, um botão de busca, dava a impressão de que o protagonista o invocava.

### Ordem de construção (**Decidido**)

Tudo entra antes do playtest #53, numa ordem que segue as dependências:

1. **A causa dos comandos clicados que não responderam no teste.** Se for um defeito, ele voltaria no posto da porta.
2. **O tempo no núcleo:** `PassTime` em passos inteiros e o posto atual como estado (`docs/arquitetura.md`, seções 2 e 3). Tudo o que vem depois lê os dois.
3. **A cabine:** andar, a mira, os postos e o diálogo na porta, junto com o #83.
4. **O clima:** o relâmpago caindo sozinho e o "esperar" na porta.
5. **A paciência por tempo**, com o simulador conferindo a regra N/M.
6. **A lanterna por tempo e o custo do escuro**, que pede a porta que bate mais conforme a medida da expedição (o #49).

Descartado: construir em duas etapas, com o relógio, a lanterna por tempo e a luz depois do #53. O núcleo seria refeito duas vezes (a paciência por tempo já precisa do relógio), e o playtest gastaria os 10 a 12 amigos, que só descobrem os sinais uma vez, numa versão que já se sabe que vai mudar.

### Andar pela cabine e os postos

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Onde se anda (**Decidido**) | Só dentro da cabine, com colisão. Ela pode crescer numa versão futura | Descer da carruagem nas paradas: contraria "o jogador nunca sai dela" e pede outro jogo de arte |
| Como se anda (**Decidido**) | W A S D andam, o mouse olha, e uma mira no centro da tela aponta o que dá para usar | A câmera sentada que gira pela borda (#42), que não funcionou no teste |
| A porta (**Decidido**) | Mirar na porta e clicar leva a câmera a um ângulo fixo, escolhido para ficar bonito, e solta o cursor, como em No, I'm Not a Human. Dali se responde, pergunta, espera, ergue a lanterna, segura e abre. Uma tecla volta a andar | Mirar em cada placa com a mira: lento para uma conversa |
| Os outros postos (**Decidido**) | O mesmo padrão vale para tudo que se usa parado: a janela da parada, o periscópio e a escotilha do gancho. O posto em que o jogador está é estado do núcleo, porque as regras precisam saber se ele estava olhando quando o relâmpago caiu | Uma placa 2D por posto, como a da parada hoje |
| O mapa (**Decidido**) | Uma tecla (**M**), de qualquer lugar, e não um posto. Ele não para o relógio: só a pausa para | Mapa como posto e como tecla ao mesmo tempo: ninguém iria ao posto, e o M pararia a porta para o jogador pensar |
| Investigar exige ir até o objeto (**Decidido**) | A lanterna se pega e se carrega; o periscópio fica no lugar dele. Enquanto o jogador vai, o visitante espera e se irrita | Escolher tudo no posto da porta: andar não teria sentido |
| A lanterna na porta (**Decidido**) | Erguê-la para o visitante continua sendo uma ação do posto da porta. Chegar com ela acesa na mão ilumina a cabine, mas não conta como erguê-la | Contar a luz da mão como erguer: a mãe se ofenderia e o olho brilharia sem o jogador escolher nada |
| O diálogo na porta (**Decidido**) | À la No, I'm Not a Human: as perguntas como falas escritas e a resposta em legenda perto da fresta. As placas Abrir / Segurar / Ignorar podem usar a arte de madeira do #83 | A placa única de hoje |
| A batida longe da porta (**Decidido**) | Além do som, a porta treme e solta poeira, para quem está no fundo da cabine ou joga sem som | Só o som: exclui quem não ouve |

O #83 levou a câmera do banco à porta, com a mão e as placas, e o #88 (18/12) trocou o banco pelo andar livre: a porta virou o posto da porta, a placa 2D da parada saiu, e as buscas ficaram nos postos da janela e do periscópio. Escolhas do Leonardo no #88:

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Sair do posto (**Decidido**) | Clique direito, R e LB | Esc: já fecha o mapa e vai abrir a pausa |
| A mira do gancho (**Decidido**) | Sai do W A S D e vai para o mouse e o analógico direito, como o olhar | Mirar no W A S D: as mesmas teclas andariam e mirariam |
| O periscópio durante uma batida (**Proposta**, provisória até o playtest) | Olha o visitante de cima, por uma câmera no teto com o anel da ocular. É a investigação do periscópio, paga uma vez por encontro | Periscópio só nas paradas: a investigação do periscópio sumiria da porta |

### O relâmpago vira clima

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que é (**Decidido**) | Um acontecimento do mundo, nunca uma busca. Cada dia sorteia um clima (seco, chuva, tempestade), e os relâmpagos caem sozinhos, mais na chuva e na tempestade | O botão "relâmpago", que parece um poder |
| Na parada (**Decidido**) | O clarão mostra o achado do relâmpago quando cai, se o jogador estiver no posto da janela ou do periscópio. Em dia de tempestade, a lanterna faz menos falta | — |
| "Esperar" na porta (**Decidido**) | Vira uma ação do posto da porta: ficar calado enquanto o tempo corre. A espera custa paciência e pode trazer um relâmpago, mais depressa na tempestade. Ela herda o papel do relâmpago nos visitantes: o ponto sensível do acendedor passa a ser esperar ("Não me deixa no escuro esperando"), e a abertura da noiva, esperar calado antes de qualquer pergunta | Manter `investigation.lightning`: a noiva nunca se abriria, porque o fato que a condição dela conta deixaria de existir |
| Os sinais do clima e a regra N/M (**Decidido**) | A sombra no relâmpago e a chuva que não molha deixam de contar para N: todo impostor mostra N sinais só com pergunta, fresta, periscópio e lanterna. Os dois sinais do clima viram bônus de sorte | O relâmpago cair antes com um impostor (decidido antes nesta mesma conversa): a pressa ou a demora do relâmpago virariam um sinal da natureza, e ninguém precisaria olhar a sombra |
| A espera (**Decidido**) | Sorteada do mesmo jeito para humano e impostor, sem relâmpago forçado | — |

Escolhas do Leonardo no #90 (18/12):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Como se espera (**Decidido**) | Uma placa do posto da porta que custa paciência como as outras investigações e deixa o jogador calado por uns 4 s, com as placas apagadas. O relâmpago que cair nesse tempo aparece. Depois do silêncio, ela é oferecida de novo: cada espera é outra chance | Uma ação instantânea, que só cobra e registra; ou esperar sortear na hora se cai um relâmpago, à parte dos que caem sozinhos |
| Quem vê a sombra que falta (**Decidido**) | O relâmpago a mostra a quem vê o visitante quando ele cai: no posto da porta com a fresta aberta neste encontro, ou no posto do periscópio. Com a porta fechada não se vê ninguém | Bastar estar no posto da porta; ou só a fresta, sem o periscópio |
| O dia seco (**Decidido**) | Existe na Feira, com relâmpagos raros. Números provisórios no `BalanceDef`, para o playtest #53: 35% seco, 40% chuva, 25% tempestade; um relâmpago a cada ~2 min no seco, ~40 s na chuva e ~15 s na tempestade, cada intervalo sorteado entre a metade e uma vez e meia | A Feira sem dia seco; ou o dia seco sem relâmpago |
| A chuva que não molha (**Decidido**) | Só aparece em dia de chuva ou tempestade, pela fresta ou pelo periscópio, como antes | — |

### A paciência por tempo

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Paciência (**Decidido**) | Cai também com o tempo, e cada visitante tem a sua, maior ou menor, pelo temperamento. As ações continuam cobrando a sua parte, e o ponto sensível continua dobrando o preço | Só por ação: andar até o periscópio sairia de graça |
| Quanto o tempo pesa (**Decidido**) | Bem menos que uma ação: um suspiro de tempos em tempos, nunca um recuo. Assim o jogador ainda liga o recuo forte ao ponto sensível | O tempo pesar como uma ação: o recuo do ponto sensível se misturaria à impaciência |
| Antes de o jogador chegar à porta (**Decidido**) | O tempo só mexe no humor (a batida mais forte, a voz subindo) e nunca leva a paciência abaixo do que ainda deixa as ações de N. Assim N vale de qualquer ponto da cabine, e o simulador não precisa modelar a caminhada | A caminhada gastar paciência sem piso: um impostor poderia mostrar menos de N sinais porque o jogador estava na escotilha |

Escolhas do Matheus no #91 (18/12), provisórias até o playtest #53:

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Quanto se gasta (**Proposta**) | O tempo gasta frações de ponto, contadas em passos de 0,1 s. Cada visitante tem os segundos que levam para gastar 1 ponto, e um suspiro aparece a cada quarto de ponto | Um ponto inteiro por suspiro: toda ação custa 1, e o menino (paciência 3) iria embora com um só suspiro na porta, antes do segundo sinal |
| Onde vale o piso (**Proposta**) | Sempre fora do posto da porta, também quando o jogador sai no meio do encontro para o periscópio ou para pegar a lanterna | Só até a primeira chegada à porta: andar até o periscópio gastaria sem piso, e o simulador teria de modelar a caminhada |
| Quanto o piso guarda (**Proposta**) | O preço do jeito mais caro de mostrar N sinais (entre todos os N sinais que um impostor pode sortear, o conjunto de ações mais barato que os mostra), com o ponto sensível em dobro e a insistência das ações já feitas no encontro, mais 6 s de porta por ação e 6 s para responder. Sai do catálogo e das ações do jogador, igual para humano e impostor | Guardar pelos sinais sorteados: a espera mudaria com a natureza e denunciaria o impostor. Cobrar as ações de N como as primeiras do encontro: quem pergunta, sai e volta paga insistência que o piso não guardou (achado da revisão do #91) |
| Quem já esgotou (**Proposta**) | Quem saiu sem paciência volta no dia seguinte e espera a resposta: o tempo só manda embora quem ele mesmo cansa | O tempo mandar embora no primeiro passo: o jogador nunca mais responderia a quem voltou |
| O humor pelo tempo (**Proposta**) | O visitante continua calmo até o primeiro suspiro | Inquieto no primeiro décimo de segundo: o tempo pesaria no humor como uma ação |
| O ritmo de cada um (**Proposta**) | Segundos para gastar 1 ponto: noiva 60, mãe 45, acendedor 45, menino 30 | — |
| O que o simulador confere (**Proposta**) | O pior caso: o jogador longe da porta até o piso, depois 6 s na porta antes de cada ação e 6 s para responder, com o impostor ainda na porta | Não passar tempo: a regra nova ficaria sem conferência |
| Como a tela mostra (**Proposta**) | Na porta, uma linha curta de suspiro por uns 3 s, mais leve que qualquer reação a uma ação. Longe dela, as batidas vêm mais cedo e tremem mais a porta conforme o humor | Mostrar só a troca de humor: o jogador não perceberia o tempo entre dois humores |

### O relógio, a lanterna e a luz

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Quando o relógio corre (**Decidido**) | O tempo todo, também andando pela cabine sem ninguém na porta. Só a pausa para o relógio | Só nos encontros e nas paradas |
| A estrada (**Decidido**) | Continua gastando óleo sempre, como no #57. "Volto ou arrisco mais um ponto?" não pode depender de o jogador lembrar de apagar a lanterna | A estrada só gastar com a lanterna acesa: apagar viraria a estratégia dominante, e o óleo pararia de acabar |
| A lanterna (**Decidido**) | Acesa, gasta óleo por tempo, além da estrada. O jogador acende e apaga quando quiser | Gastar só ao usar: deixá-la acesa não custaria nada |
| O custo do escuro (**Decidido**) | Viajar ou ficar parado no escuro faz a porta bater mais cedo, na mesma expedição: a medida da expedição (`expedition_strain`) cresce mais rápido no escuro. Cada região pode pesar isso diferente (em umas o escuro é mais seguro, em outras a luz). Um recrutado que seja impostor também age mais no escuro (com o refúgio, #50) | Deixar o custo do escuro para depois: sem ele, a lanterna por tempo é a "barra de combustível" que o esboço proíbe |
| A medida da expedição (**Decidido**) | Deixa de ser o óleo queimado e vira uma medida própria: as estradas, o tempo fora e o escuro | Seguir sendo o óleo: viajar no escuro baixaria a medida que faz a porta bater mais |
| O óleo (**Decidido**) | Vira um campo do estado da run, porque não sai mais só das estradas e buscas registradas. A chama da cabine segue sendo o único lugar onde ele aparece | Um fato com hora para cada acender e apagar |

### Em aberto

- Quanto dura um dia e quando a noite acaba, já que o relógio corre sempre. A lore ("o mundo esqueceu como terminar as coisas") pode responder.
- O que um impostor recrutado faz no escuro (fica para o refúgio e o erro com atraso, #50).
- O peso do escuro em cada região.
- O que acontece com um visitante irritado ou frustrado, além de ir embora.
- A lanterna vazia na porta: pelo #57, ela ainda revela o brilho no olho, para proteger N. Com a lanterna na mão do jogador, isso deixa de ter sentido físico.
- Os números do óleo do #57 (lanterna 12, estrada 2, busca 1) quando ele passar a queimar também por tempo.
- Campo de visão ajustável, para quem enjoa andando a 480×270 ampliado.

## Som e vozes

**Decidido:** não há vozes de verdade. As falas usam um som sintético, no estilo de Undertale, No, I'm Not a Human ou Papers, Please. Os sons de ambiente vêm de bancos gratuitos que permitam uso no jogo.

### Vozes (proposta)

- Cada personagem tem um timbre de fala (sílabas ou blips, faixa de tom, velocidade), sincronizado com o texto aparecendo letra a letra. Para horror, puxa mais para o murmúrio de Papers, Please do que para o blip de Undertale.
- **A porta abafa a voz:** com a porta fechada, tudo passa por um filtro abafado, que abre com a fresta. Ouvir melhor tem o custo de se expor, e o abafamento disfarça a falta de voz real.
- **Sugestão barata e única:** Matheus e Leonardo gravam umas 30 sílabas cada no celular. Com tom e velocidade alterados, isso rende uma dúzia de vozes, sem licença para checar.
- Com sanidade baixa: sussurros no mesmo formato e batidas que não existem.

### Ambiente (proposta)

| Fonte | Uso | Cuidado |
| --- | --- | --- |
| Sonniss GDC Bundle | Pacotes gratuitos, uso comercial liberado | Bom para madeira, chuva, cascos |
| Freesound | Banco enorme | Filtrar só CC0 e CC BY; CC BY exige crédito |
| Pixabay (sons) | Licença própria que permite uso comercial | Conferir a licença no download |
| BBC Sound Effects | Não usar | Licença não comercial |

- Camadas por espaço: dentro da carruagem (rangido, vela) e fora (chuva, vento, criaturas), com o lado de fora abafado até abrir a fresta ou a janela.
- Chuva no teto com intensidade variável e variação automática de tom e volume nos rangidos, para nada soar repetido.
- Eco e reverb próprios de cada região.
- Navegação pelo som no Vale Mudo: fontes posicionadas no caminho (água, sinos, ponte). O Godot não tem som 3D binaural nativo; o protótipo testa primeiro com estéreo e só parte para uma integração externa (Steam Audio ou FMOD, compatibilidade com Godot 4.7 a confirmar) se não bastar.
- Um script padroniza todo som que entra: mesmo volume percebido, corte de silêncio, conversão de formato.

## Ferramentas, papel do Claude e limitações

### Ferramentas (proposta)

| Área | Ferramenta | Observação |
| --- | --- | --- |
| Motor | Godot 4.7, GDScript | Já instalado e usado em outros projetos do Matheus |
| Testes das regras | GUT | Cobre o motor de sinais, consequências e finais |
| 3D | Blender 5.3 | Interior da carruagem e props; exportação para .glb |
| Arte 2D | Gerador de IA, depois Aseprite ou Krita | Limpeza, máscaras e variantes |
| Relevo de luz 2D | Laigter (gratuito) | Relevo falso para a lanterna bater nos retratos |
| Áudio | Audacity ou Reaper, bancos gratuitos | Ver a seção de som |
| Trabalho a dois | Git, GitHub e Git LFS | LFS mantém a arte pesada fora do histórico normal |

### O que o Claude faz

- Todo o código: sistemas, shaders, dados, ferramentas e testes.
- O shader de visual, ajustado numa cena que compara o render com as pranchas lado a lado.
- Pipelines por script: padronizar imagens (fundo, molde, redução), separar camadas e padronizar sons.
- Animação por shader dos retratos e da chuva.
- Bloqueio e props simples no Blender por script.
- O simulador que prova que as runs sorteadas são justas e que os finais são alcançáveis.
- Rodar o jogo e tirar capturas para comparar.

### Limitações

- **Não pinta arte final.** Trata e integra o que for gerado, mas não cria aquele nível de ilustração.
- **Modelos orgânicos complexos** (a carruagem com raízes) saem toscos por script; precisam de alguém no Blender ou de modelos prontos.
- **Não produz nem escuta som.** Mede volume e duração, mas se um som dá medo é julgamento de vocês.
- **Não sente o medo:** vê capturas, mas o ritmo do susto precisa de teste humano.
- **Consistência da IA** entre muitas peças é o maior risco de arte; a paleta e a baixa resolução ajudam, mas não resolvem tudo.
- **Direito autoral:** imagem gerada pura tem proteção fraca, e a Steam exige declarar o uso de IA.

## Próximos passos

O brainstorm continua depois da leitura do Leonardo. As decisões acima podem ser revistas por ele, e os temas abaixo ainda não foram discutidos.

### Perguntas para o Leonardo

- [ ] O caminho híbrido (interior 3D, exterior e retratos 2D) substitui bem o "low poly PS1" do esboço?
- [ ] A natureza sorteada a cada run, inclusive dos personagens principais, combina com a história que você imagina para eles?
- [ ] O reinício completo da run após um final ruim está no peso certo?
- [ ] Os cinco finais ruins de exemplo fazem sentido? Algum outro?
- [ ] Topa gravar sílabas para as vozes?

### Ainda não discutido

- **A carruagem viva:** alimentar, enxertos, tolerância e rejeição, e o que ela é.
- **As mecânicas de habilidade de cada região** em detalhe.
- **O refúgio e a dedução** do traidor atrasado. Os rumores já estão decididos (ver "Rumores do refúgio"); falta o resto.
- **As perguntas de história do esboço:** o que aconteceu com o mundo, o que é a carruagem, quem é o protagonista. A fundação está em `docs/lore.md`; o que segue em aberto está na última seção dela.
