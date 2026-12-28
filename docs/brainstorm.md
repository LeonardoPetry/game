# A Carruagem — brainstorm de mecânica, arte e ferramentas

Dec 14, 2026 · Matheus, em brainstorm com o Claude

## Status deste documento

Este documento junta o primeiro brainstorm sobre como **A Carruagem** seria construída: parte gráfica, mecânicas, som e ferramentas. Ele parte do esboço do Leonardo e das duas pranchas de concept art geradas por IA.

**Nada foi construído ainda.** O brainstorm foi pausado de propósito para o Leonardo ler e opinar. As próximas decisões só serão tomadas depois dessa leitura.

**A run do protótipo mudou em 22/12** (card #151): o objetivo, o mapa, o cerco, a fome da carruagem e os finais do protótipo estão em `docs/run.md`, que vale sobre este documento onde os dois divergem. Os trechos que mudaram apontam para lá.

Como ler:

- **Decidido:** escolhido pelo Matheus durante o brainstorm. Ainda pode ser revisto pelo Leonardo.
- **Proposta:** sugestão do Claude que ainda não foi discutida a fundo. Pode ser trocada sem custo.

O jeito mais fácil de opinar é comentar no PR, direto na linha do trecho.

## Direção gráfica

**Decidido: o jogo segue um caminho híbrido.** O interior da carruagem é 3D, o mundo lá fora é 2D pintado (na Feira, 3D desde o card #184: ver "A estrada em 3D") e quem bate na porta é um retrato 2D. O alvo é ficar fiel às pranchas.

**Por que não seguir o "low poly PS1" do esboço:** as pranchas não são PS1. São ilustrações densas em pixel art pintada, e boa parte desse detalhe vem da pintura, não da geometria. Em 3D com câmera livre o clima fica certo, mas a fidelidade fica por volta de 70%. Como o jogador vive confinado na carruagem e só vê o mundo por janela, periscópio e fresta, o 2D pintado entra exatamente onde ele olha de perto.

| Caminho | Como funciona | Fidelidade às pranchas | Situação |
| --- | --- | --- | --- |
| A. 3D completo com filtro | Tudo 3D low poly, com shader de paleta | Média | Descartado |
| **B. Híbrido** | Interior 3D; exterior e retratos 2D | Alta | **Escolhido** |
| C. 2D em telas fixas | Vistas paradas, estilo apontar e clicar | Altíssima | Descartado: perde a sensação de estar dentro e cada ângulo vira uma pintura |

### Como a imagem final é montada (proposta)

1. **Interior da carruagem em 3D:** uma cabine pequena e detalhada. É o único lugar onde a câmera se mexe livremente, e é onde vai o orçamento de modelagem.
2. **Exterior como "palco de teatro"** (na Feira, trocado pela estrada em 3D: ver "A estrada em 3D"): cada região é pintada em camadas recortadas (céu, montanhas, moinho, árvores, cerca). Cada camada vira um painel plano posicionado a uma distância no espaço 3D. A carruagem anda por entre os painéis, que ficam dos dois lados da estrada. **Decidido (16/12, Leonardo, card #48):** a porta fica no fundo da carruagem, que anda para longe dela. As janelas das laterais mostram o parallax, e a fresta da porta mostra a estrada ficando para trás. Não há janela da frente, então o caminho que vem não se vê. A névoa esconde onde os painéis surgem e somem. **Proposta (22/12, cards #131, #141 e #188):** o céu não é um painel, e sim uma cúpula em volta de tudo, com a pintura uma vez e espelhada no que sobra da volta; no alto, as mesmas nuvens entram como um teto plano. O acampamento do refúgio usa a mesma cúpula. Assim há céu para onde quer que se olhe (regra pedida pelo Matheus), e a lua é uma só: na estrada, do lado direito, o das paradas; no acampamento, sobre a Feira. Alternativas descartadas: gerar uma imagem mais larga (arte nova para cada região) e mais painéis retos (a emenda aparece no canto).
3. **Retratos 2D na porta,** com animação leve (ver a próxima seção).
4. **Um shader por cima de tudo**, que costura o 3D e o 2D: render em baixa resolução (por volta de 480×270), paleta sépia e preto de cerca de 12 tons com dithering, um canal reservado para o vermelho de destaque (lanterna, janelas, lua), grão de papel e vinheta.
5. **A paleta é extraída das próprias pranchas** por script, para não ser escolhida no olho.
6. **Interface 2D pura,** no estilo xilogravura das pranchas: diário, mapa, placas Abrir / Deixar subir / Segurar / Ignorar, grade de equipamento, grade do porão, cartas de enxerto. É a parte mais fácil de deixar idêntica à referência.

Fica para depois: criaturas animadas fora da carruagem. No começo, bastam silhuetas 2D atravessando a névoa.

### A estrada em 3D (card #184)

**Decidido (Matheus e Leonardo, 22/12, depois de jogar o protótipo):** na Feira, a estrada, as quatro paradas, os achados e a multidão do cerco são 3D, com os modelos do acampamento. Os painéis pintados pareciam papel visto pela janela.

- **O que continua pintado:** o céu e o horizonte (a camada além de 30 m), escuros contra um clarão baixo, e quem bate na porta, que é retrato.
- **O que a estrada ganhou:** a luz da lanterna sai pelas janelas e cai no que passa, há sombra, névoa baixa, e vultos ao longe.
- **As regras não mudaram:** o que o gancho e o periscópio miram continua no mesmo plano, a 8 m.
- **É escolha de cada região** (`StageDef.in_3d`). Uma região nova pode ser pintada, como estava previsto em "Custo de arte", ou em 3D.

Alternativa descartada: manter as pinturas com a noite mais escura e a névoa mais perto. Melhorava, mas o papel continuava aparecendo.

**Ainda em 2D:** o visitante na porta e o vulto no teto. Quem vai no estribo é o corpo 3D desde o card #229.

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
| Refúgio, entre regiões | ~5 min cada | A fogueira: rumores, troca com os ofícios de quem entrou, escolha da próxima região, enxertos, alimentar ou não a carruagem |
| O Vale Mudo | ~30 min | Navegação pelo som |
| A Feira dos Sorridentes | ~30 min | O cerco: confiança sob pressão |
| O Charco de Ossos | ~30 min | Ler o terreno e decidir quanto saquear |
| Final | ~15 min | A Catedral Afogada e a revelação do que a carruagem é |

- As três regiões são as do esboço, porque já têm mecânica pensada. A Estação das Últimas Horas fica para a expansão.
- O jogador escolhe a ordem das três pelos rumores, o que dá peso a em quem acreditar sem custar conteúdo extra.
- O refúgio é uma fase entre as expedições, na fogueira, sem construção nem gerenciamento (ver "A jornada da porta, dos visitantes e do refúgio", que substitui o refúgio mínimo).

**Volume de arte estimado:** ~70 camadas de cenário para as estradas, mais ~45 para os pontos de parada da exploração (ver "Exploração das regiões"), ~12 visitantes na porta (~40 imagens contando variantes), 1 interior 3D com ~6 enxertos visíveis, ~8 cartas de enxerto e a interface.

**Pensado para expandir:** cada região e cada sobrevivente é um arquivo de dados com uma pasta de arte. Uma região nova exige arte e roteiro, não reescrever código.

### Lançamento e créditos (proposta)

- **itch.io** para um beta gratuito; ou **Steam Playtest**, um beta gratuito ligado à página da loja, que depois vira a do jogo completo.
- A Steam exige declarar o uso de IA na arte.
- Sons, fontes e demais recursos de terceiros só com licença CC0, CC BY ou OFL. Licenças não comerciais (NC) bloqueariam vender a versão completa.
- Uma pasta de créditos registra origem e licença de cada item no momento em que entra no projeto.

## Exploração das regiões

**Decidido:** cada região ganha uma camada de exploração para achar recursos, itens e pistas, no espírito do Dredge, mas do tamanho do nosso escopo. Do Dredge vem a tensão de "pego mais uma coisa ou volto agora?". O jogador **pode descer nas paradas** (**Decidido**, Matheus, 27/12, card #216; antes, ele nunca saía do veículo): vai a pé, amarrado à corda, alguém fica dentro cuidando da porta, e na volta é ele quem bate. As paradas eram curtas demais, e no teste ele voltou antes de vasculhar tudo nas três partidas. Por enquanto a descida só existe na cena de teste da Carroça quebrada (`game/trial/`). Na run, a coleta ainda é toda de dentro, e os detalhes do teste (corda, buscas, vela na janela, traição) seguem **Proposta**.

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

**No protótipo, um mapa de ramos por expedição substitui este** (**Decidido**, Leonardo, 22/12, card #151; ver `docs/run.md`, seção 3). O texto abaixo é o que está no código e a ideia para o jogo completo.

- **8 pontos por região** na primeira versão, ligados por estradas. O desenho do mapa é fixo; o que existe em cada ponto e quais rumores são verdadeiros são sorteados a cada run.
- **Névoa sobre o que não foi visto:** o protagonista desenha o mapa no diário conforme avança. Um ponto só aparece quando alguém fala dele ou quando a carruagem passa perto.
- **O mapa é uma folha nas mãos do jogador** (pedido do Matheus, 22/12, card #137). Ela sobe ao ser pega do prego (card #170), em 3D, com a luz do lugar, e a cabine ou o acampamento continua em volta. Quem a desenhou foi o protagonista, e ele desenha bem:
  - um lugar de que só se ouviu falar, ou que se viu de passagem, é um estudo a grafite, sem o terreno em volta;
  - quando a carruagem chega nele, o desenho ganha a tinta e a paisagem;
  - a estrada percorrida é um traço firme, a que dá para tomar é tracejada, e um círculo vermelho marca a carruagem;
  - cada rumor é um bilhete preso na folha, com um risco até o lugar. O bilhete não diz se é verdade.
- **Rumores marcam pontos:** o que os sobreviventes contam no refúgio vira uma anotação no mapa ("o comboio parou perto do moinho"). Como os rumores podem mentir, a anotação também pode.

### Estradas (proposta)

- Escolher uma estrada no mapa leva a um trecho curto em primeira pessoa (de 30 segundos a 2 minutos), feito com os painéis do palco da região.
- **A mecânica de habilidade da região mora nas estradas:** navegar pelo som no Vale Mudo, ler o chão no Charco de Ossos. Algumas estradas são mais perigosas e mais curtas, outras mais seguras e mais longas.
- A porta pode bater no meio de uma estrada, como já previsto.

### Paradas (proposta)

- Chegar a um ponto para a carruagem diante de uma **vista fixa**: um painel de 3 ou 4 camadas (na Feira, em 3D desde o card #184) visto pela janela, pelo periscópio e pela fresta. A câmera continua dentro da cabine.
- **Procurar:** o periscópio aproxima, a lanterna revela, o relâmpago mostra por um instante o que a escuridão escondia. Coisas que dá para pegar aparecem como detalhes na pintura, não como ícones brilhando. O relâmpago deixa de ser busca e vira clima (card #85, ver "O relâmpago vira clima").
- **Coletar sem sair, pela escotilha:** a ferramenta base é um gancho preso a uma corda, num minijogo curto (de 5 a 15 segundos) de mirar e recolher numa manivela (card #214). O risco: a pressa faz barulho, e algo do outro lado puxa a corda de volta, com um ferimento, perda de sanidade ou algo pior.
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
| Lanterna | Fica na janela até a carruagem partir, até ser erguida para quem está na porta ou, desde o card #92, até o jogador tirá-la de lá | Só sair com a carruagem: com ela gastando por tempo, o jogador não teria como poupá-la numa parada |

O card #85 revê esta tabela: a janela vira um posto da cabine, o relâmpago cai sozinho e a lanterna é levada à mão (ver "A cabine em primeira pessoa, o clima e o relógio").

Como o gancho entrou no jogo (card #56, tudo **Proposta**, menos a última linha):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que dá para fisgar | Depois de procurar na visita: o que a busca mostrou e o que já estava à vista. O achado do relâmpago é fisgado depois do clarão, no escuro e de memória | Fisgar qualquer ponto da pintura: procurar deixaria de importar |
| Errar | O achado continua lá, mas cada lançamento na parada, certo ou errado, aumenta a chance de vir algo vivo na corda do próximo | Errar perde o achado: pune a mira e não cria o "lanço mais uma vez?" |
| Recolher (**Decidido** pelo Matheus em 22/12, jogando o trecho de teste; card #214) | O que o gancho pega vem numa manivela, segurando um botão. Segurado, ela gira cada vez mais rápido; solto, para, e a catraca guarda o que já veio. Depressa, ela se ouve na estrada (o Apresentador vem mais rápido) e a corda estica; esticada até o fim, é puxada de volta: parte dela volta e ele ganha 4 segundos. A escolha é quanto durar cada giro | A disputa do #56: puxar quando a corda cedia e aliviar quando ela puxava, por uns 4 segundos. O Leonardo achou a mecânica ruim (19/12), e reflexo é difícil de equilibrar |
| O que há na corda | A corda conta, sem texto: parada é entulho, com trancos num ritmo é algo vivo. O jogador vê antes de girar | Sortear às cegas: a pressa viraria cara ou coroa |
| Quanto custa a corda puxada de volta | Entulho: só a corda e o barulho. Algo vivo: mais um castigo, a cada puxada. Com a mão já ferida, o gancho vai no lugar dela. Recolhida com cuidado, nem algo vivo cobra nada (**Proposta**) | Perder o achado, como na disputa do #56: dois preços para o mesmo erro |
| Soltar a corda | O achado volta para o lugar e pode ser fisgado de novo, com mais chance de algo vivo no próximo lançamento (**Proposta**) | Soltar perde o achado, como no #56: ninguém soltaria |
| Quanto dura | Mão ferida (a mira treme) e gancho perdido (nada de coletar) duram até o refúgio | Curar com o tempo: ninguém voltaria por causa disso |
| Os três castigos (**Decidido** pelo Leonardo em 17/12) | Mão ferida, gancho perdido e, bem mais raro, alguém deixado de fora segue a corda e bate à porta. Os números ficam em `content/defs/balance_def.gd`. Desde o card #94 (**Proposta**): o deixado de fora é alguém recusado antes desta expedição, nunca quem ainda não bateu, e a corda toma o lugar da batida que a estrada sorteou | Só um deles |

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
| A porta bate mais | Fica para o ritmo das batidas (ver "A jornada da porta, dos visitantes e do refúgio"). O núcleo já mede quão longe e há quanto tempo a carruagem está fora (`expedition_strain`), e essa medida segue contando com a lanterna vazia | Criar agora o sistema que decide quando alguém bate |
| Onde a lanterna se enche | Cheia a cada volta ao refúgio. Quando o porão (#58) existir, o óleo achado nas paradas passa a decidir quanto o refúgio tem | O óleo pescado encher a lanterna na hora |
| Comprimento da estrada | Cada estrada tem um comprimento (de 1 a 10), e cada unidade queima o mesmo tanto. As cinco da Feira têm 1 | Um custo só por estrada: "mais longe" seria só contar estradas |
| A última gota | A busca com a lanterna que gasta a última gota acende a parada até a carruagem partir, e o periscópio enxerga por essa luz. Até lá, a chama fica morrendo | A lanterna apagar no meio da busca: a última gota se perderia |
| A chama | Quatro estados: cheia, baixa (metade gasta), morrendo (80% gasta) e apagada. Ela diminui e escurece a cabine; apagada, a cabine fica no escuro, mas à vista (ver "A cabine sem chama", no #116) | Uma chama que diminui sem degraus: a tela leria o número exato, contra "nunca uma barra" |
| Números iniciais | A lanterna leva 12; cada unidade de estrada gasta 2; a busca com a lanterna gasta 1. Dá a volta inteira da Feira (5 estradas) com duas buscas de lanterna, e não as quatro paradas com lanterna. Os números ficam em `content/defs/balance_def.gd` e no `.tres` da lanterna, para o playtest (#53) ajustar | — |

O card #85 revê esta tabela, e o #92 a pôs no código: a estrada continua gastando, a lanterna acesa gasta também por tempo, e o escuro faz a porta bater mais cedo (ver "O relógio, a lanterna e a luz"). Os números que valem são os de lá.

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

**Substituído em 22/12** por `docs/run.md` (card #151): mapa de ramos no lugar dos 4 pontos, e dois enxertos.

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

- As perguntas do roteiro do visitante são opções da conversa com ele (ver "O diálogo com os visitantes", logo abaixo; até 18/12, "Perguntar" abria uma lista curta). Cada opção de resposta tem um tom escondido nos dados: acolher, confrontar ou neutro.
- Cada visitante tem uma condição de abertura nos dados: os tons escolhidos e as ações feitas ou evitadas no encontro. Por exemplo, a mãe de `docs/visitantes.md` se abre com quem pergunta se o filho está bem e não ergue a lanterna.
- Cumprida a condição, uma opção nova aparece entre as outras da conversa, sem nenhum indicativo.
- Se o jogador a escolher, a abertura acontece: a pergunta custa menos paciência, e a resposta é a fala mais longa do roteiro. Na impostora, ela é uma pergunta como as outras: mostra os sinais da fala que perguntar já mostra (tom que escorrega, frases repetidas), e nenhum sinal novo.
- A dica para achar a abertura vem dos rumores do refúgio ("não aponta luz pra ela"), nunca de um texto na tela.

Como a personalidade é fixa, os sobreviventes do refúgio podem contar sobre ela ("o ferreiro gagueja desde criança"). Os rumores viram ferramenta de investigação, e o impostor que imita o ferreiro talvez não copie a gagueira. A escrita fica viável: cada personagem tem um roteiro só, e o impostor o imita com distorções por regra. A escrita dupla fica no que acontece depois que ele entra no refúgio.

### O diálogo com os visitantes

**Decidido (Leonardo, 18/12, card #100):** a conversa é uma árvore de falas e opções.

- No posto da porta, clicar no visitante começa a conversa: ele diz uma frase curta.
- Depois aparecem as opções de resposta. Escolhida uma, o visitante responde, e vêm opções novas, até a conversa acabar.
- A fala surge aos poucos, letra a letra, como se ele estivesse falando, e com a voz dele (um murmúrio, ver "Som e vozes"). Clicar completa a fala na hora.
- Uma fala grande pode vir em partes, sem dar espaço para o jogador responder: a parte fica na tela para dar tempo de ler, o clique passa para a próxima, e as opções só aparecem depois da última.
- Uma opção pode ser uma ação em vez de uma resposta: dar um item, dar um recurso, encerrar a conversa, não falar nada.
- No protótipo, o Claude escolhe as falas, as consequências e as escolhas (card #89). Os diálogos definitivos ficam para o Leonardo e o Matheus (card #101).

Como a árvore encaixa no resto da porta (**Proposta** do Claude, para o card #89):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Onde fica a árvore | Dentro do `.tres` de cada visitante, como as perguntas hoje: nós com as partes da fala e as opções, e cada opção com o texto, o tom, o custo de paciência, a condição para aparecer, o efeito e o nó seguinte. As perguntas de hoje viram opções e mantêm os ids, que os fatos e os saves guardam | Um arquivo de diálogo à parte do visitante: o autor leria o roteiro em dois lugares |
| O que custa paciência | Cada opção tem o seu custo nos dados, 1 por padrão. Uma fala curta e o "…" podem custar 0, e o ponto sensível segue custando o dobro | Toda fala custar 1: a mãe (paciência 4) se esgotaria em quatro trocas, e a conversa viraria contagem |
| Os sinais | Uma opção de resposta conta como perguntar: mostra os sinais da fala que perguntar já mostra, e nenhum sinal novo. O texto é o mesmo no humano e no impostor | O impostor distorcer o texto da conversa (saber o seu nome, responder ao que não foi perguntado): fica para o card #101, porque cada fala pediria duas versões |
| A abertura | Igual à de cima, só que dentro da árvore: a opção destravada aparece sem indicativo e sai se a postura se quebra | Um ramo próprio da abertura: o jogador veria que a conversa mudou de rumo |
| Não falar nada | O "…" é o Esperar de hoje: sai a placa, fica a ação no núcleo, com o mesmo silêncio de uns 4 s. O ponto sensível do acendedor e a abertura da noiva continuam valendo | Manter a placa Esperar ao lado da conversa: o jogador teria dois jeitos de calar |
| Encerrar a conversa | A conversa acaba, e o visitante continua na porta esperando a decisão, com a paciência caindo por tempo | Encerrar contar como Ignorar: o jogador perderia a chance de investigar depois de falar |
| Dar um recurso | No protótipo, só um caso: dar óleo ao acendedor. Gasta óleo, e ele vai embora satisfeito, seja humano ou impostor. É uma troca, óleo no lugar do risco | Uma reação diferente por natureza: seria um sinal de graça, fora do N e do M |
| A decisão e as investigações | Abrir, Deixar subir, Segurar e Ignorar continuam nas placas, fora da conversa. A lanterna, a fresta e o periscópio também: usar um deles no meio da conversa faz o visitante reagir, e depois a conversa volta às opções | A decisão como opção da conversa: decidir deixaria de ser um gesto, contra a mão e as placas do #83 |
| Clicar para completar | Cala também a voz | A voz seguir até o fim: voz e texto se separariam, contra o #46 |
| Onde vale | Só na porta, no protótipo. O formato dos dados serve à conversa na fogueira do refúgio depois | Construir as duas juntas: a fogueira ainda não tem as falas |

O menu de perguntas com Voltar (#93) sai com a árvore.

No código desde o card #89, com estes ajustes à Proposta acima (Proposta também, escolhidos pelo Claude como a opção mais robusta):

- **A conversa só anda para a frente.** Cada fala aponta direto para a seguinte, dentro do `.tres`, e um `.tres` não guarda um laço de recursos: a conversa não volta a uma fala já dita. Uma opção pode aparecer em várias falas, e as perguntas de antes ficaram espalhadas pela árvore, cada uma no ramo que faz sentido. Descartado: falas com id, apontadas pelo nome, que permitiriam voltar ao começo, mas trocariam a referência direta entre definições (`docs/arquitetura.md`, seção 5) por nomes que só a validação confere.
- **Opção que não custa paciência é só conversa.** Ela não mostra sinal nem conta para a insistência, mas o tom conta para a abertura. A que custa paciência é perguntar (ou esperar, no "…"), com o preço dela no lugar do da ação, e mostra o que perguntar (ou esperar) mostra.
- **O "…" e o encerrar são opções de cada fala**, escritas nos dados, e não botões fixos; o catálogo exige o "…" em toda fala com opções. O "…" sem fala própria deixa a do visitante como estava, e é oferecido de novo. Uma opção já escolhida no encontro não volta, menos o "…".
- **Encerrar a conversa tira o perguntar, não o esperar.** Sem opções na tela, esperar volta a ser a placa de antes (cada espera é outra chance, card #90), e as investigações e as decisões seguem. Perguntar acaba com a conversa: o jogador escolheu parar de falar.
- **A abertura da noiva** pede esperar sem ter perguntado nada que custe paciência (`investigation.ask` nenhuma vez), e não "nenhuma pergunta": desde o card #89, o próprio "…" grava `question_asked`, como toda opção.
- **Falar começa a conversa.** O clique no visitante (o fundo das placas) ou o botão Falar, que recebe o foco do controle, dizem a saudação; o mesmo clique completa a fala e passa as partes, mas nunca escolhe uma opção. Antes de falar, o visitante não diz nada na placa, também num encontro novo do mesmo visitante (o dia seguinte). O foco vai para a primeira fala a dizer, nunca para dar óleo nem para encerrar, e por 0,4 s depois que as opções aparecem um aperto não escolhe nenhuma.
- **Dar óleo** gasta 3 do óleo da lanterna, oferecido só quando ela tem esse óleo; se era o último óleo, a lanterna acesa ainda queima até a carruagem partir. O acendedor só volta a bater numa expedição seguinte, como quem foi recusado, mas não foi recusado: a corda do gancho não o traz.
- **Na partida**, quem uma opção mandou embora diz a fala seguinte inteira, com todas as partes juntas, porque não há clique para passá-las. Lida a resposta, a placa diz o que aconteceu: "A paciência acabou. Foi embora." ou "Forçou a porta e entrou." (**Proposta**, card #113). Antes ela não dizia nada, e a conversa parecia só acabar.

### Rumores do refúgio (decidido)

**Decidido (16/12, os dois, card #70):**

- **Todos os sobreviventes do refúgio dão rumores** sobre os personagens que ainda vão aparecer.
- **Os humanos dão rumores corretos. Só o impostor mente**, e de forma sutil: fica ambíguo, ou mente sobre uma mania (diz que alguém gagueja quando não gagueja). Assim ele leva o jogador a recusar um sobrevivente de verdade. É a resposta do card #70 à pergunta "que custo cobra o impostor que entrou no refúgio?".
- **Vale para os rumores sobre personagens.** Os rumores sobre lugares, que viram anotações no mapa (ver "Mapa"), seguem como proposta.
- **O rumor é uma dica, não uma certeza.** Saber que a costureira pisca muito só descarta essa suspeita. Na porta, o impostor ainda pode errar outras manias e comportamentos, ou até conhecer a mania e imitá-la, deixando escapar algo em outro ponto.

**Proposta (22/12, card #130), no código:**

- **Quando:** a cada volta ao refúgio, a primeira coisa que o recrutado diz no fogo é um rumor. Depois vêm as falas dele, e o rumor de novo, para quem não leu.
- **Sobre quem:** alguém que ainda pode bater: não está dentro, nem se perdeu. Dois recrutados na mesma noite falam de pessoas diferentes, enquanto houver gente para todos. Se só resta um por vir, todos falam dele, e um humano e um impostor podem se contradizer (a pergunta sobre isso segue aberta no card #70). Depois da última expedição ninguém conta nada, porque ninguém mais vai bater.
- **Sobre o quê:** o primeiro rumor de cada recrutado é sobre a mania, o da volta seguinte é sobre o ponto sensível, e assim por diante. O assunto vai pelas voltas desde que ele entrou, nunca pela natureza. O impostor mente só quando o assunto é a mania; do ponto sensível, ele também diz a verdade. Descartado: só os humanos falarem do ponto sensível, como a tabela das fichas sugeria, porque ouvir um desses rumores provaria que a pessoa é humana.
- **Sem sorteio:** quem fala de quem sai da volta e do lugar na roda, sem gerador nem campo no save. Descartado: sortear, que pediria um gerador novo e uma versão nova do save, para quatro visitantes e três expedições.
- **Sem aviso na tela** de que aquilo é um rumor ou de que pode ser mentira.
- Só quem tem modelo 3D aparece no fogo. Desde o card #148, os quatro visitantes têm.

### Investigar custa caro (decidido)

Cada visitante tem paciência para umas 3 ou 4 ações antes de desistir, forçar a porta ou ir embora: perguntar, abrir a fresta, olhar pelo periscópio, erguer a lanterna, esperar (um relâmpago, até o card #90). Investigar mais deixa a decisão mais fácil, mas cobra. Todos os custos abaixo entram, equilibrados (o card #85 troca "esperar um relâmpago" por "esperar" calado na porta, que pode trazer um relâmpago, e faz a paciência cair também com o tempo):

| Quem paga | Custo |
| --- | --- |
| O visitante | Paciência: a batida acelera e a voz sobe; um humano interrogado demais entra no refúgio desconfiado de você |
| A região | Vale Mudo: falar faz barulho. Feira: no cerco, a multidão aperta a carruagem. Charco: parado, o chão fecha sobre as rodas |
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
6. **A lanterna por tempo e o custo do escuro**, que pede a porta que bate mais conforme a medida da expedição (o ritmo das batidas, em "A jornada da porta, dos visitantes e do refúgio").

Descartado: construir em duas etapas, com o relógio, a lanterna por tempo e a luz depois do #53. O núcleo seria refeito duas vezes (a paciência por tempo já precisa do relógio), e o playtest gastaria os 10 a 12 amigos, que só descobrem os sinais uma vez, numa versão que já se sabe que vai mudar.

### Andar pela cabine e os postos

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Onde se anda (**Decidido**) | Só dentro da cabine, com colisão. Ela pode crescer numa versão futura (**Proposta, card #128**: cresceu, ver "A cabine maior") | Descer da carruagem nas paradas: descartado aqui e aceito em 27/12 (card #216, ver "Exploração das regiões"), ainda fora da run |
| Como se anda (**Decidido**) | W A S D andam, o mouse olha, e uma mira no centro da tela aponta o que dá para usar | A câmera sentada que gira pela borda (#42), que não funcionou no teste |
| A porta (**Decidido**) | Mirar na porta e clicar leva a câmera a um ângulo fixo, escolhido para ficar bonito, e solta o cursor, como em No, I'm Not a Human. Dali se responde, pergunta, espera, ergue a lanterna, segura, abre e deixa subir. Uma tecla volta a andar | Mirar em cada placa com a mira: lento para uma conversa |
| Os outros postos (**Decidido**) | O mesmo padrão vale para tudo que se usa parado: a janela da parada, o periscópio e a escotilha do gancho. O posto em que o jogador está é estado do núcleo, porque as regras precisam saber se ele estava olhando quando o relâmpago caiu | Uma placa 2D por posto, como a da parada hoje |
| O mapa (**Decidido** em 18/12; **muda**, Leonardo, 22/12, card #151: deixa de abrir de qualquer lugar, ver `docs/run.md`, seção 3. No código desde o card #170) | Uma tecla (**M**), de qualquer lugar, e não um posto. Ele não para o relógio: só a pausa para | Mapa como posto e como tecla ao mesmo tempo: ninguém iria ao posto, e o M pararia a porta para o jogador pensar |
| Investigar exige ir até o objeto (**Decidido**) | A lanterna se pega e se carrega; o periscópio fica no lugar dele. Enquanto o jogador vai, o visitante espera e se irrita | Escolher tudo no posto da porta: andar não teria sentido |
| A lanterna na porta (**Decidido**) | Erguê-la para o visitante continua sendo uma ação do posto da porta. Chegar com ela acesa na mão ilumina a cabine, mas não conta como erguê-la | Contar a luz da mão como erguer: a mãe se ofenderia e o olho brilharia sem o jogador escolher nada |
| O diálogo na porta (**Decidido**) | À la No, I'm Not a Human: as perguntas como falas escritas e a resposta em legenda perto da fresta. As placas Abrir / Deixar subir / Segurar / Ignorar podem usar a arte de madeira do #83. Desde 18/12, a conversa é uma árvore de falas e opções (ver "O diálogo com os visitantes") | A placa única de hoje |
| A batida longe da porta (**Decidido**) | Além do som, a porta treme e solta poeira, para quem está no fundo da cabine ou joga sem som | Só o som: exclui quem não ouve |

O #83 levou a câmera do banco à porta, com a mão e as placas, e o #88 (18/12) trocou o banco pelo andar livre: a porta virou o posto da porta, a placa 2D da parada saiu, e as buscas ficaram nos postos da janela e do periscópio. Escolhas do Leonardo no #88:

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Sair do posto (**Decidido**) | Clique direito, R e LB. **Decidido pelo Leonardo em 18/12 (card #102), à espera do OK do Matheus na PR:** também o B do controle, que passa a ser "voltar" em todo lugar (na porta fecha antes a lista de perguntas; fecha o mapa e a pausa) e deixa de segurar a porta. Um clique fora das placas da porta não tira mais o jogador dela: quem lê a fala do visitante clica ali | Esc: já fecha o mapa e abre a pausa, que o B só fecha |
| A mira do gancho (**Decidido**) | Sai do W A S D e vai para o mouse e o analógico direito, como o olhar | Mirar no W A S D: as mesmas teclas andariam e mirariam |
| O periscópio durante uma batida (**Proposta**, provisória até o playtest) | Olha o visitante de cima, por uma câmera no teto com o anel da ocular. É a investigação do periscópio, paga uma vez por encontro | Periscópio só nas paradas: a investigação do periscópio sumiria da porta |
| A altura dos olhos (**Decidido** baixar, Matheus, 21/12, card #108; o número é **Proposta** até o playtest #53) | 1,2 m, a mesma dos postos da porta e da janela. A 1,45 m os olhos ficavam na borda de cima da janela, feita para o olhar do banco, e em pé só se via o chão lá fora | Subir ou aumentar a janela no modelo da cabine |
| O enquadramento da janela (**Proposta**, card #108) | No posto, a cabeça chega perto do vão e a lente fecha de 70° para 48° (eram 42° até o card #212, que abriu e subiu um pouco a vista para o que fica no chão das paradas em 3D aparecer): a parada enche a tela, sem a parede nem o chão vazio embaixo da pintura, e tudo que se busca dali (lanterna e relâmpago) cabe na vista. A lanterna erguida fica do lado de fora do vão, no canto, com a chama à vista. A pintura da parada se desfaz em pontilhado nas pontas e no pé, onde a terra pintada acabava numa borda reta sobre o chão liso; o chão que falta é arte do #106 | O posto de viés do #88, com metade da tela na parede |

Sentar e agachar (card #125, pedido do Leonardo em 21/12). O que ele pediu é a mecânica com animação; as escolhas abaixo são **Proposta** do Claude, no código e à espera do playtest e do OK dos dois:

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Para que serve sentar | Só clima e descanso: sentar no banco para ver a viagem passar. O relógio segue correndo | Passar o tempo mais rápido: mexe na paciência e no óleo, e pede uma regra própria |
| Para que serve agachar | Só olhar de mais baixo e andar mais devagar (0,7 m/s, contra 1,3) | Esconder-se de quem olha pela janela: tiraria a escolha do pano (#98) e pede o núcleo. Pode vir num card próprio |
| Os lugares do banco | Três: o do jogador e os dos dois visitantes que cabem dentro. A mira escolhe em qual sentar, e quem viaja dentro ocupa o seu (card #126) | Um lugar só, no meio: brigaria com os visitantes |
| Sentar | Vira de costas, desce até o assento em 1,5 s, e o couro cede um pouco. Sentado, o olhar vai até 110° para cada lado e 40° para baixo. Levantar leva 0,9 s, com o corpo indo para a frente antes de subir | Um corte até o banco |
| Agachar | Um aperto agacha e outro levanta. Olhos a 0,7 m, contra 1,2 m de pé | Segurar a tecla: cansa a mão e, no controle, prende o polegar |
| A tecla | Ctrl e o direcional para baixo | C: já é Deixar subir na porta, e um aperto no instante em que o visitante vai embora agacharia. O clique do analógico esquerdo escapa ao andar |
| Alguém bate | Nada levanta o jogador: ele se levanta e vai até a porta, como já era. Na porta e nos outros postos, ele fica de pé | A batida levantá-lo: tira dele a escolha de deixar esperando |
| O corpo | Não aparece: só a luva com a lanterna, como de pé | Pernas em 3D: arte nova, num card de arte |

### A cabine maior (card #128, Proposta)

À espera do OK do Matheus. Parte do teste de carroça maior que ele mandou em 21/12.

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Tamanho | 2,4 × 4,8 m por dentro (era 2 × 2 m), com o mesmo teto de 1,9 m | 3,0 × 4,8 × 2,4 m, a Proposta do card #118: o teto mais alto tira do lugar o periscópio e a escotilha, que são medidos a partir dele |
| Para onde cresce | Para o fundo. A porta, as duas janelas, o periscópio e a escotilha ficam juntos, como estavam, e o banco vai para a parede do fundo | As janelas no meio da carroça, como no teste do Matheus: a pintura da parada sairia do enquadramento da janela e da fresta da porta |
| O que tem no fundo | Beliche, prateleira, fogareiro apagado, bancada, baú, barril, caixotes, tapete, e ervas, ossos e panelas que balançam com a estrada. Só decoração | Dar uso a cada móvel agora: cada um seria uma mecânica, em card próprio |
| Luz | Só a lanterna, que agora alcança o fundo. Fogareiro e velas apagados | Fogo no fogareiro: seria uma segunda luz, e a chama da lanterna é onde se lê o óleo |
| Com a lanterna apagada | O escuro ficou um pouco mais fechado (luz ambiente de 1,1, era 2,0) | Manter 2,0: na cabine comprida, apagar a lanterna quase vazia clareava o fundo |

**O que muda no jogo:** do banco até a porta são uns três segundos de caminhada, quando antes era um passo. Isso pesa a favor de ficar perto da porta e contra descansar. Do banco, as janelas só aparecem de lado, e a mão não alcança mais a lanterna no gancho nem o pano da janela. As regras e o save não mudam.

### Quem viaja dentro (card #126)

**Decidido pelos dois em 22/12: quem viaja dentro é um modelo 3D sentado no banco.** O retrato 2D continua na porta. Do banco o jogador vê a pessoa de perto e de lado, e um retrato apareceria como recorte. Isso amplia o caminho híbrido da seção de arte: as pessoas são 2D na porta, e 3D dentro da cabine e no estribo.

**Mudado em 27/12 (Leonardo, card #229): quem vai no estribo também é o modelo 3D.** Até ali era o retrato da porta cortado na cintura, e na janela parecia recorte. Agora vai em pé numa tábua sobre a roda de trás, com as mãos num corrimão ou numa correia; quem já está no corrimão passa para a correia quando outro sobe. O corpo balança com a carruagem. O retrato fica só para quem não tiver modelo. O corpo tapa os achados das paradas em menos casos do que o retrato tapava, e do posto da janela em nenhum achado a mais.

O resto está no código como **Proposta**, até o playtest:

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Quando aparece | Depois que o retrato terminou de entrar pela porta, e só quando o jogador não está olhando para o banco | Aparecer na hora: a mesma pessoa estaria na porta e no banco, ou surgiria do nada |
| Os lugares | Primeiro as pontas, nunca o lugar em que o jogador está sentado, e sempre sobra um para ele | Lugar fixo por visitante: brigaria com o jogador |
| O que faz | Respira, pisca e, de tempos em tempos, vira a cabeça para o jogador por alguns segundos | Encarar o jogador o tempo todo: cansa e perde o susto |
| Humano e impostor | Fazem exatamente o mesmo, e a mania de piscar também não aparece ali | Mostrar sinais no banco: daria de graça o que a porta cobra em paciência |
| Quem ainda não tem modelo | Viaja sem ser visto e não ocupa lugar. Desde o card #148, os quatro visitantes têm | Um vulto provisório |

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
| Como se espera (**Decidido**; a placa vira o "…" da conversa desde 18/12, ver "O diálogo com os visitantes") | Uma placa do posto da porta que custa paciência como as outras investigações e deixa o jogador calado por uns 4 s, com as placas apagadas. O relâmpago que cair nesse tempo aparece. Depois do silêncio, ela é oferecida de novo: cada espera é outra chance | Uma ação instantânea, que só cobra e registra; ou esperar sortear na hora se cai um relâmpago, à parte dos que caem sozinhos |
| Quem vê a sombra que falta (**Decidido**) | O relâmpago a mostra a quem vê o visitante quando ele cai: no posto da porta com a fresta aberta neste encontro, ou no posto do periscópio. Com a porta fechada não se vê ninguém | Bastar estar no posto da porta; ou só a fresta, sem o periscópio |
| O olho que brilha com a porta fechada (**Decidido**, Leonardo, 23/12, card #73) | Erguer a lanterna com a porta fechada continua revelando o sinal, e agora ele aparece: dois pontos claros entre as tábuas, que piscam com os olhos e somem quando a fresta abre. Do visitante não se vê mais nada. O tamanho e o lugar dos pontos são **Proposta** | Só contar com a fresta aberta: o sinal custaria duas ações, e 27 impostores em 400 runs simuladas mostraram só 1 sinal, com N = 2. Mais paciência resolveria (noiva 6, acendedor 5, mãe 6, menino 5), mas deixaria a porta mais folgada |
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
| Quem já esgotou (**Proposta**) | Quem saiu sem paciência volta numa batida de uma expedição seguinte (card #94) e espera a resposta: o tempo só manda embora quem ele mesmo cansa | O tempo mandar embora no primeiro passo: o jogador nunca mais responderia a quem voltou |
| O humor pelo tempo (**Proposta**) | O visitante continua calmo até o primeiro suspiro | Inquieto no primeiro décimo de segundo: o tempo pesaria no humor como uma ação |
| O aviso antes do fim (**Proposta**, card #113, 21/12) | O humor chega ao limite ("ninguém vai esperar muito mais") também quando qualquer próxima ação seria a última, além dos 75% de paciência gasta. Com paciência 3 ou 4, a terceira pergunta custa 2, pela insistência, e o visitante ia de "as batidas apressam" direto para a partida | Baixar os 75% para todos: a noiva, com paciência 5, avisaria cedo demais. Mostrar o preço da pergunta: contra o Decidido do #45. Avisar também quando só o ponto sensível seria a última ação: diria ao jogador que há um ponto sensível à mão antes do recuo, então quem insiste nele ainda pode perder o visitante sem o aviso |
| O tempo durante a conversa (**Proposta**, card #113, 21/12) | Segue gastando paciência como está. Medido nas árvores do #89, a 15 letras por segundo: ler uma conversa inteira gasta de 0,04 a 0,47 ponto, e quem encerra o encontro são as perguntas pagas. Rever no playtest #53, pelo menino, o de menos paciência | Parar o tempo enquanto o visitante fala: o núcleo dependeria de a tela dizer quando uma fala acabou, e a conversa acabaria na mesma pergunta |
| O ritmo de cada um (**Proposta**) | Segundos para gastar 1 ponto: noiva 60, mãe 45, acendedor 45, menino 30 | — |
| O que o simulador confere (**Proposta**) | O pior caso: o jogador longe da porta até o piso, depois 6 s na porta antes de cada ação e 6 s para responder, com o impostor ainda na porta | Não passar tempo: a regra nova ficaria sem conferência |
| Como a tela mostra (**Proposta**) | Na porta, uma linha curta de suspiro por uns 3 s, mais leve que qualquer reação a uma ação. Longe dela, as batidas vêm mais cedo e tremem mais a porta conforme o humor | Mostrar só a troca de humor: o jogador não perceberia o tempo entre dois humores |

### O relógio, a lanterna e a luz

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Quando o relógio corre (**Decidido**) | O tempo todo, também andando pela cabine sem ninguém na porta. Só a pausa para o relógio | Só nos encontros e nas paradas |
| A estrada (**Decidido**) | Continua gastando óleo sempre, como no #57. "Volto ou arrisco mais um ponto?" não pode depender de o jogador lembrar de apagar a lanterna | A estrada só gastar com a lanterna acesa: apagar viraria a estratégia dominante, e o óleo pararia de acabar |
| A lanterna (**Decidido**) | Acesa, gasta óleo por tempo, além da estrada. O jogador acende e apaga quando quiser | Gastar só ao usar: deixá-la acesa não custaria nada |
| O custo do escuro (**Decidido**) | Viajar ou ficar parado no escuro faz a porta bater mais cedo, na mesma expedição: a medida da expedição (`expedition_strain`) cresce mais rápido no escuro. Cada região pode pesar isso diferente (em umas o escuro é mais seguro, em outras a luz). Um recrutado que seja impostor também age mais no escuro (as maldades pequenas da expedição, em "A jornada da porta, dos visitantes e do refúgio"; o mal grande fica para o refúgio, #50) | Deixar o custo do escuro para depois: sem ele, a lanterna por tempo é a "barra de combustível" que o esboço proíbe |
| A medida da expedição (**Decidido**) | Deixa de ser o óleo queimado e vira uma medida própria: as estradas, o tempo fora e o escuro | Seguir sendo o óleo: viajar no escuro baixaria a medida que faz a porta bater mais |
| O óleo (**Decidido**) | Vira um campo do estado da run, porque não sai mais só das estradas e buscas registradas. A chama da cabine segue sendo o único lugar onde ele aparece | Um fato com hora para cada acender e apagar |

No código (card #92, **Proposta** do Matheus com o Claude, 21/12; os números são para o playtest #53 ajustar):

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Números do óleo | A lanterna leva 20 (era 12), a estrada segue gastando 2, a busca com a lanterna 1, e a lanterna acesa gasta 1 por minuto. As cinco estradas da Feira deixam uns 10 minutos de luz | Manter 12: as cinco estradas deixariam 2 minutos de luz, e o escuro não seria escolha |
| O tempo que conta | Só dentro de uma região. No refúgio, o tempo não gasta óleo nem conta para a medida | Contar também no refúgio: a pausa para respirar cobraria |
| A medida da expedição | 2 por unidade de estrada e 0,5 por minuto fora. Buscar com a lanterna, dar óleo ou ser roubado não conta | Contar também a busca: gastar luz para ver melhor já custa o óleo |
| O que já foi visto | O que uma busca com luz mostrou pode ser fisgado depois que a lanterna apaga, de memória, como o achado do relâmpago. A busca feita às cegas pode ser refeita com luz | Só fisgar com a lanterna acesa: o óleo acabando no meio do gancho soltaria a corda sozinho |
| O peso do escuro | Fica em cada região. Na Feira, o escuro conta em dobro na medida e a chance de baterem é 1,5 vez maior. Abaixo de 1, o escuro é o mais seguro | Um peso só para o jogo todo: a região onde a luz atrai não teria como existir |
| Acender e apagar | A tecla da lanterna, andando com ela na mão. Na porta e na janela, a mesma tecla ergue, e erguer acende | Apagar também na porta e na janela: a mesma tecla faria duas coisas no mesmo posto |
| A cabine sem chama (**Decidido**, Leonardo, 19/12, card #116) | Fica escura, mas com as formas e as texturas à vista, como olhos que se acostumam ao escuro em cerca de um segundo. No conjunto, a imagem continua mais escura que com a chama morrendo, onde quer que a lanterna esteja; reacesa, vale na hora só a luz da chama. O visitante na fresta não fica mais visível por isso. O quanto (`DARK_AMBIENT`, em `game/carriage/carriage.gd`) é **Proposta** até o playtest #53 | Tudo preto, como era: o jogador achou que as texturas tinham sumido |
| A chama viva (**Proposta**, Matheus, 24/12, card #206) | A luz treme sem compasso, balança com as sombras e leva sopros, mais na estrada; batida na porta também a sacode. Quem anda com ela a puxa para trás. A luz nunca sai do vidro: de fora, o corpo da lanterna piscava. O tamanho da chama quase não muda, porque é nele que se lê o óleo. Com pouco óleo ela tremula para cima, nunca abaixo do escuro da cabine sem chama | Duas ondas sempre no mesmo compasso, saindo de um ponto parado: parecia lâmpada |
| A lanterna que o impostor apagou | O jogador não a reacende até a próxima estrada, como o #96 decidiu. A tela diz só "O pavio não pega.", o mesmo que diz sem óleo | Uma mensagem para cada caso: a tela denunciaria o impostor |
| A última gota | Se a busca ou o óleo dado gastam o último ponto, a lanterna acesa queima até a carruagem partir (#57). Se ele acaba pelo tempo, ela apaga na hora | A última gota também para o tempo: a lanterna nunca apagaria parada |

### Em aberto

- Quanto dura um dia e quando a noite acaba, já que o relógio corre sempre. A lore ("o mundo esqueceu como terminar as coisas") pode responder.
- O que um impostor recrutado faz no escuro: maldades pequenas dentro, e mais no escuro (ver "A jornada da porta, dos visitantes e do refúgio"). O mal grande fica para o refúgio e o erro com atraso, #50.
- O peso do escuro nas outras regiões (o da Feira está na tabela acima).
- Se a lanterna que um impostor apagou deve mesmo ficar sem acender até a próxima estrada (#96), agora que o jogador acende e apaga a dele.
- O que acontece com um visitante irritado ou frustrado, além de ir embora: em parte respondido pela cena do Segurar e pelo Ignorar (ver "A jornada da porta, dos visitantes e do refúgio").
- A lanterna vazia na porta: pelo #57, ela ainda revela o brilho no olho, para proteger N. Com a lanterna na mão do jogador, isso deixa de ter sentido físico.
- Campo de visão ajustável, para quem enjoa andando a 480×270 ampliado.

## A jornada da porta, dos visitantes e do refúgio

Brainstorm de 18/12, do Leonardo com o Claude (card #95). Começou num teste da PR #59: clicando em "Abrir", nada aparecia na tela, e o próximo visitante batia na mesma hora. Abrir, segurar e ignorar não tinham consequência visível, e quem entrava não ia para lugar nenhum.

O que o Leonardo escolheu está marcado como **Decidido**, e o que o Claude completou, como **Proposta**. Esta seção vale sobre o esboço e sobre os trechos mais antigos deste documento onde eles divergem.

```
REFÚGIO (fogueira) ─► EXPEDIÇÃO ───────────────────────────────► VOLTA ─► REFÚGIO
 rumores · troca       estrada ─ parada ─ estrada ─ parada ...    quem veio chega
 região pelo mapa              └─ às vezes: BATIDA
                                   ├─ ABRIR ──────── viaja dentro
                                   ├─ DEIXAR SUBIR ─ viaja fora
                                   ├─ SEGURAR ────── a cena da personalidade
                                   └─ IGNORAR ────── o visitante decide sozinho
```

### O lugar da porta no jogo

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que a porta é (**Decidido**) | Uma mecânica forte entre outras, não o jogo inteiro. O centro é viver a expedição: explorar, pescar achados, cuidar do óleo e escolher a próxima estrada. Substitui o "é o coração do jogo" do esboço | A porta como o centro: o jogo vira "esperar a próxima batida" |
| Batidas seguidas (**Decidido**) | Nunca acontecem. Uma batida é um acontecimento, não um relógio | A fila de hoje, em que cada visitante bate assim que o anterior sai |
| De onde vem quem bate (**Proposta**) | Do mundo: de uma parada (alguém viu a carruagem parar) ou da estrada. Retoma o "quem é achado numa parada vem bater na porta" de "O que se encontra" | Uma fila da run inteira, sem relação com onde a carruagem está |
| Quando bate (**Proposta**) | A medida da expedição e o escuro adiantam a batida, como já decidido em "O custo do escuro". Arriscar mais traz mais batidas | Um intervalo fixo de tempo |
| O intervalo (**Proposta**) | Nunca duas batidas sem o jogador ter feito algo no mundo entre elas, como andar uma estrada ou buscar numa parada | Só tempo: o jogador esperaria parado pela próxima |

### Aceitar: Abrir e Deixar subir

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Duas placas de aceitar (**Decidido**) | **Abrir:** a pessoa viaja dentro. **Deixar subir:** ela viaja fora. Uma decisão, um gesto. A placa decide a viagem até a volta; nas saídas seguintes, quem vai e onde se escolhe na fogueira | Dois passos, "Abrir" e depois "dentro ou fora?": um clique a mais na hora mais apertada, que é o cerco. Ou mudar a pessoa de lugar no meio da viagem, na cabine: pede uma interação nova, e um impostor mandado para fora pode se recusar |
| O retorno (**Decidido**, no card #94) | Abrir: a porta gira até abrir, o retrato some para dentro, e a placa diz "<nome> entrou". Segurar e Ignorar também ganham retorno | Só um aviso, sem a porta se mexer |
| O retorno de Deixar subir (**Proposta**) | A pessoa some da fresta, e se ouvem os passos dela no estribo | |

### Dentro e fora

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O preço de cada lugar (**Decidido**) | Fora, o risco de perder a pessoa é maior. Dentro, se ela for impostora, pode fazer mal ao jogador | Um lugar só: aceitar não teria escolha moral |
| O impostor dentro (**Decidido**) | Faz maldades pequenas e disfarçadas: um pouco de óleo some, um achado desaparece do porão, a lanterna apaga sozinha, a porta aparece destrancada. Nada o denuncia com certeza, mas o jogador pode notar e cruzar. O mal grande continua sendo a absorção, mais tarde, como diz `docs/lore.md` | Um ataque direto: entrega quem ele é e mata a dedução no refúgio. Nada durante a expedição: dentro e fora perderiam o peso |
| O impostor fora (**Decidido**) | Pode desistir de viajar junto e simplesmente fugir | |
| A lotação (**Decidido**) | Cabem 2 dentro e 2 fora. A vaga obriga a escolher, e no cerco não dá para levar todos | Sem limite: aceitar só pesaria pelo risco e pelo ofício. 1 dentro e 1 fora: quase todo visitante viraria uma recusa |
| Lotação cheia (**Proposta**) | Quem bate com o lugar cheio só pode ser recusado: a placa daquele lugar apaga. O impostor que força a porta entra mesmo sem lugar | Bater só quem cabe: a lotação nunca apertaria |
| Quem vai em cada saída (**Decidido**) | Na fogueira, antes de cada expedição, o jogador escolhe quem leva e onde cada um viaja, dentro ou fora. Quem vai ajuda com o ofício na viagem e corre o risco. Quem fica oferece o ofício como troca. O impostor só faz as maldades pequenas na viagem se for junto | O recrutado ficar no refúgio depois da primeira volta. Ou viajar sempre junto, no lugar escolhido na porta |
| O que é "fora" (**Proposta**) | Agarrado no estribo, sem a proteção da carruagem. Bate com a lore: "a carruagem só transporta quem está dentro" | No teto, a pé ao lado |
| O risco de cair (**Decidido**, Leonardo, 18/12, card #96) | A cada estrada, todo mundo no estribo tem a mesma chance de se perder, que cresce com o comprimento da estrada, a medida da expedição e o escuro. A natureza só decide como: o humano cai e grita, o impostor larga calado. Quem se perde sai da run e nunca mais bate. Reaparecer depois, "hostil, morto ou salvo por outra pessoa", como no esboço, fica para um card próprio | Queda e fuga com chances separadas: o ritmo das perdas também entregaria a natureza. Quem se perde voltar a bater numa expedição seguinte |
| O ofício e o lugar (**Proposta**) | Alguns ofícios dependem de onde a pessoa está. A mãe só trata a mão ferida dentro; um vigia só enxerga a estrada à frente fora. Assim "fora" não é só castigo | Ofícios que valem em qualquer lugar |
| O impostor no escuro (**Decidido**, card #96) | Age mais no escuro, como "O custo do escuro" já previa. No #96, as maldades são duas: um pouco de óleo some, e a lanterna apaga sozinha até a próxima estrada (Leonardo, 18/12). O achado que some do porão espera o #58, e a porta destrancada, uma definição do que ela causa | Só o óleo: a lanterna apagando esperaria o #92 |
| Para depois (**Proposta**) | A carruagem com fome devorar quem está dentro: entra junto com alimentá-la, que entrou no protótipo em 22/12 (`docs/run.md`, seção 5) | |

### O que o jogador fica sabendo

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O aviso (**Decidido**) | Misto: o que é violento faz barulho (alguém caiu e gritou). O que é silencioso só se vê olhando: o impostor que sumiu, o clandestino quieto | Só olhando: uma perda sem aviso parece injusta. Sempre com aviso: entrega demais, e a fuga deixa de ser ambígua |
| O silêncio como pista (**Decidido**, Leonardo, 18/12, card #96) | Um humano que cai grita; um impostor que desiste some sem um som. Notar o silêncio é mais uma pista, e é a única: a chance de se perder é a mesma para os dois. Não conta para o N/M da porta, porque acontece depois dela. Desde o card #138 o grito se ouve atrás da carruagem, e a legenda na cabine fica para quem joga sem som. Quem está no estribo aparece na borda da vista da parada pela janela, meio atrás do batente, e quem sumiu já não está lá. Pelo periscópio, não: a mira dele fica presa à pintura da parada e não desce até o lado da carruagem, e vê-los por ele pede mudar essa mira | Ficarem no meio da janela: tapam a parada que o jogador está ali para examinar |

### Recusar: Segurar e Ignorar

Responde à pergunta P3 do card #70: Segurar e Ignorar deixam de dar no mesmo.

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Segurar (**Decidido**) | É recusar na cara, e cria uma cena que depende de quem bate. Um se irrita e tenta forçar a porta, outro fica triste, outro faz drama e culpa o jogador por coisas que nem aconteceram. Deixar entrar tem consequência, e segurar também precisa ter, senão vira a fuga fácil da tensão | Segurar só como reflexo contra quem força a porta: a cena da recusa se perde. Cortar uma das duas |
| Ignorar (**Decidido**) | É fingir que não tem ninguém. Não há cena: o visitante decide sozinho, e o jogador não sabe o que ele fez. Ele pode ir embora, esperar, procurar outra entrada e aparecer na janela, subir escondido ou voltar diferente outro dia | |
| Quem tenta forçar (**Decidido**) | A cena toca sozinha (a tristeza, o drama, a culpa). Só quem tenta forçar a porta pede um gesto: apertar uma tecla rapidamente, numa disputa contra o visitante. Se o jogador não apertar rápido o bastante, o visitante ganha | Só assistir, com o desfecho sorteado. Uma cena com falas para responder: pede escrita para cada visitante |
| O que acontece quando o visitante ganha a disputa (**Proposta**) | Ele entra, como se tivesse sido aberto, ou quebra algo na porta, conforme a personalidade. A força dele na disputa sai do temperamento | |
| A disputa para quem não consegue apertar rápido (**Proposta**) | Uma opção de acessibilidade que troca o apertar rápido por segurar a tecla, para depois do protótipo | |
| A reação ao segurar (**Proposta**) | Um campo novo da personalidade, ao lado do temperamento, do ponto sensível, da abertura e das manias. É a mesma no humano e no impostor, e o impostor pode imitá-la mal, o que seria mais um sinal (aí entra no N/M e no simulador) | Uma reação sorteada: rompe a personalidade fixa e os rumores não poderiam contá-la |
| O que segurar desdobra (**Proposta**) | Quem força a porta pode quebrar algo ou entrar. O destino de quem sai triste pode chegar pelos rumores ("acharam a noiva na estrada"). Quem culpa o jogador pode espalhar isso entre os sobreviventes | |

### A janela

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Cobrir e descobrir (**Decidido**) | A janela pode ser coberta. Descoberta, o jogador vê lá fora (a parada, os achados, o relâmpago), e quem está fora o vê. Coberta, ninguém o vê, mas ele também não vê a parada: não se busca pela janela, e o relâmpago não mostra o achado | Uma janela sempre aberta: o Ignorar não teria como funcionar |
| A janela como entrada (**Decidido**) | No protótipo, não: a janela é só ver e ser visto, e a porta continua sendo o único lugar onde se decide quem entra. A janela aberta, por onde se alcança e se é alcançado, fica anotada para depois | Uma segunda frente de defesa já no protótipo |
| Quem foi ignorado e aparece na janela (**Proposta**) | Com a janela descoberta, ele vê o jogador, o fingir cai, e ele reage como na cena do Segurar, ou pior, porque foi enganado. O rosto no vidro também mostra sinais: mais um ângulo para investigar | |
| O pano (**Decidido**, Matheus, 18/12, card #98) | Um pano todo remendado, enrolado e amarrado acima da janela. O jogador mira nele e solta: o pano desenrola por cima do vão. Mirando de novo, enrola de volta. Com o pano descido, o posto da janela não tem uso. O pano faz som quando o jogador o enrola ou desenrola (Matheus, 22/12, card #138). Quem um dia entrar escondido pela janela mexe no pano com outro som, para o jogador distinguir os dois; antes, o som do tecido ficava guardado só para essa entrada | Uma cortina de couro com a textura do banco, sem imagem nova |
| O pano da janela esquerda (**Proposta**, card #127) | A janela da esquerda tem o mesmo pano, que desce e sobe do mesmo jeito. Não muda regra nenhuma: quem procura outra entrada aparece só na janela da direita, que é a do posto | O ignorado olhar pelas duas janelas: o rosto precisaria de um posto na esquerda, e fica para quando a janela for entrada |
| O que o ignorado faz (**Proposta**, Matheus, 18/12, card #98, até o playtest #53) | Vai embora (40), espera e bate de novo alguns segundos depois (20), procura outra entrada e aparece na janela (25) ou volta outro dia ressentido (15). São pesos no `BalanceDef`. Subir escondido fica para o clandestino (#99). Estrada, entrada numa região, refúgio e dia novo deixam o plano para trás, e quem fica para trás quando a carruagem sai dirigindo só vai embora | Pesos iguais |
| O ressentimento (**Proposta**, Matheus, 18/12, card #98) | Quem volta outro dia, e quem viu o jogador pela janela, volta ressentido: parte da paciência já gasta (`BalanceDef.ignored_grudge`), como se tivesse esperado. Nunca abaixo do que os sinais de N ainda pedem, como o tempo longe da porta. Não tem retrato nem fala nova | Voltar igual, como qualquer batida |
| O rosto no vidro e o N/M (**Decidido**, Matheus, 18/12, card #98) | O rosto fica um tempo no vidro (`window_face_seconds`) e diz a fala de quem foi segurado, na legenda da cabine. Olhar o rosto do posto da janela mostra o que a fresta mostraria, sem custo. O relâmpago com o jogador na janela acende o rosto, mas não mostra sinal: sem fundo atrás dele, não há onde ver a sombra. Não conta no N/M da porta nem no simulador: vem depois da porta, como o silêncio do #96 | Contar no N/M: o simulador teria de jogar a janela também |

### O clandestino

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Quem sobe escondido (**Decidido**) | Um impostor ou um humano pode subir na carruagem sem o jogador saber. Descobre-se investigando, ou porque de tempos em tempos um sorteio o faz soltar um barulho sem querer | |
| De onde ele vem (**Proposta**) | É a outra saída de quem foi segurado ou ignorado: em vez de ir embora, ele subiu. Fecha o "procura outra entrada" sem criar um personagem a mais. No jogo desde o card #99: 25% de chance (`BalanceDef.stowaway_chance`, até o playtest #53) para quem foi segurado, ou foi ignorado e iria embora. Só na estrada, um por vez, e quem já subiu não sobe de novo na mesma expedição. Na chegada ao refúgio, que é zona segura, ele já não está lá | Um personagem só para isso |
| Como se acha (**Proposta**) | O periscópio já olha de cima, pelo teto (#88), e quem está agarrado lá fora aparece nele. No jogo desde o card #99: numa parada, com a lanterna acesa, ele está no fim da lente à esquerda, fora do primeiro olhar e longe dos achados. A janela pegar alguém passando ainda não existe | Aparecer no meio da lente: achá-lo não pediria procurar, e ele taparia os achados |
| O barulho (**Proposta**) | Passos no teto, a carruagem pendendo para um lado, uma respiração do lado de fora. O núcleo sorteia e a tela só mostra, como no relâmpago. É um gerador novo, então passa pelo contrato do sorteio em `docs/arquitetura.md`. No jogo desde o card #99, a cada 25 a 60 s, como legenda na cabine e, desde o card #138, também como som, vindo do teto. A legenda diz o barulho, e nunca que há alguém nem quem é | |
| Descoberto (**Proposta**) | Vira um encontro como os outros, com as mesmas placas, e também a opção de deixar como está. No jogo desde o card #99: mirando nele, "[E] Chamar à porta", como no cerco. Não chamar é deixar como está. Como ele está do lado de fora, recusá-lo na porta basta; expulsar alguém de dentro segue em aberto | |

### O que o recrutado vale

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O valor (**Decidido**) | Principalmente o **ofício**, fixo de cada personagem, e os **rumores**. Trazer recursos ao entrar existe, mas é raro | Recursos como valor principal: vira loot, e o impostor também traria. Só informação: fraco demais para justificar o risco |
| Recusar todo mundo (**Decidido**) | Sem recrutados, ninguém ajuda, e a expedição fica mais difícil. Recusar é uma escolha real, não uma saída segura | |
| Exemplos de ofício (**Proposta**) | A mãe trata a mão ferida, o acendedor economiza óleo, o menino conhece atalhos no mapa. Os rumores podem contar o ofício, e o impostor promete o ofício e falha ou sabota | |

### A Feira: o cerco

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| A pressão da Feira (**Decidido**) | Um cerco: a carruagem para numa parada e os sorridentes a cercam. Mãos batem nas paredes, rostos colam na janela, e o periscópio mostra a multidão. O jogador escolhe quem deixar entrar no meio de todos, enquanto a carruagem balança. Sair dali abandona todo mundo. Substitui "várias batidas seguidas" (o card #49 vira o cerco) | O desfile, com gente correndo ao lado da carruagem em movimento. A fila na porta: é o que mais parece "mais uma batida" |
| A multidão (**Proposta**) | Sorridentes anônimos, só silhuetas e mãos, e os visitantes com nome batem no meio deles. O cerco usa a janela coberta ou descoberta e quem viaja fora, que fica no meio deles, e não pede retrato novo | Um retrato para cada pessoa da multidão |
| Quantas vezes (**Proposta**) | Um momento único da região, numa parada só | O cerco como a regra da região |
| Como se escolhe no meio de todos (**Decidido**, Matheus, 19/12, card #49) | Pela janela descoberta ou pelo periscópio: os visitantes com nome aparecem no meio das silhuetas, e o jogador mira num deles e o chama à porta. O encontro é o de sempre, um visitante por vez, com as mesmas placas. Com o pano descido, só o periscópio serve | Um bater logo depois do outro: é a fila na porta descartada acima. Vários rostos na fresta ao mesmo tempo, com o jogador alternando: refaz o núcleo e a tela da porta, que atendem um por vez em todas as regras |
| Onde e quando (**Proposta**, Matheus e Claude, 19/12, card #49; **muda**, Leonardo, 22/12, card #151: só a partir da segunda expedição, ver `docs/run.md`, seção 3) | A parada do cerco é sorteada a cada run entre as da Feira, no sorteio do mundo, ao entrar na região. O cerco começa na primeira chegada a ela e não se repete: voltando lá depois, a parada é a de sempre | Uma parada fixa: o jogador aprenderia a evitá-la. Disparar pela medida da expedição: o cerco viraria castigo de quem arrisca, e não um momento da região |
| Quem está na multidão (**Proposta**, Matheus e Claude, 19/12, card #49) | Todo visitante com nome que ainda anda pelo mundo e não foi recusado nesta expedição, os mesmos que uma estrada poderia trazer. O cerco toma o lugar da batida que a estrada até ali sorteou, e nenhuma outra batida chega enquanto ele dura | Só alguns, sorteados: a lotação já obriga a escolher |
| O que o cerco faz com a parada (**Proposta**, Matheus e Claude, 19/12, card #49) | A multidão tapa a parada: a janela e o periscópio mostram as silhuetas no lugar dos achados, não se busca, o gancho não tem o que pescar e o relâmpago não mostra achado. A carruagem balança, e as batidas nas paredes aparecem na legenda da cabine e, desde o card #138, se ouvem de cada parede, com o murmúrio da multidão. Quem viaja no estribo aparece no meio da multidão | Buscar durante o cerco: tira a pressão de decidir |
| A paciência no cerco (**Proposta**, Matheus e Claude, 19/12, card #49, números até o playtest #53) | Gasta mais rápido, para quem está na porta e para quem espera na multidão (`BalanceDef.siege_wear_factor`). Quem espera na multidão segue o piso de quem está longe da porta: o tempo nunca leva a paciência que as ações de N ainda pedem, para a espera não denunciar o impostor | A espera sem custo: chamar um por um, com calma, mataria o cerco |
| Sair dali (**Proposta**, Matheus e Claude, 19/12, card #49) | Pegar uma estrada é abandonar: quem está na porta fica para trás, ignorado, como em qualquer partida, e cada um que esperava na multidão grava `visitor_abandoned`. O abandonado conta como recusado: só volta a bater numa expedição seguinte, e a corda do gancho pode trazê-lo | O abandonado perdido para sempre: castigo grande para quem nem chegou à porta |
| A multidão na tela (**Proposta**, Matheus e Claude, 19/12, card #49) | Silhuetas escuras feitas pelo código a partir dos retratos que já existem, balançando na frente da pintura da parada. Os visitantes com nome ficam no meio delas, com o retrato visível como o de quem viaja no estribo. Nas duas janelas descobertas há gente escura colada no vidro, só vulto e mãos (na esquerda desde o card #229): na da direita ela fica nos cantos, porque é dali que se chama alguém; na da esquerda ela enche o vidro, e ninguém ali tem nome nem responde. Com o pano descido, o pano treme com as mãos do lado de fora | Arte nova para a multidão |
| Para depois (**Proposta**) | O teto de castigo do #43: o cerco é a pressão da região sobre a porta, mas o teto só faz sentido quando a sanidade existir, a terceira dimensão. A multidão forçando a porta, e o som das mãos (#38) | |

### O refúgio: a fogueira

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que ele é (**Decidido**) | Uma fase entre as expedições, não um corte seco: conversar, se equipar, trocar e escolher a próxima região. Substitui o "refúgio mínimo" | O refúgio mínimo do primeiro escopo |
| Como aparece (**Decidido**, Leonardo e Matheus, 21/12, card #97; substitui a cena fixa de 18/12) | Um acampamento em 3D em volta da carruagem parada. O jogador abre a porta, desce e anda por ele, e volta pela mesma porta para partir. É uma zona segura, para conversar com o pessoal e, no futuro, com um comerciante. A cena fixa de 18/12 vinha do limite do que dava para fazer naquela época (ver "O acampamento em 3D", abaixo) | Uma cena fixa em primeira pessoa, na fogueira, no padrão dos postos da cabine (a escolha de 18/12). Uma tela 2D: vira o corte seco que o refúgio não pode ser |
| O que se vê das janelas da carruagem parada nele (**Proposta**, card #127, trocada pelo #97) | O próprio acampamento em 3D, com a Feira ao longe na colina. Das camadas pintadas do #127 fica só o céu | Só a noite escura: parecia que o jogo não tinha carregado. As camadas pintadas como horizonte: parecem papel de fundo assim que o jogador anda |
| Comprar (**Decidido**) | Troca com os ofícios de quem o jogador recrutou: o que ele trouxe no porão vale um serviço. O que dá para conseguir depende de quem entrou. A moeda com um mercador fixo fica para o futuro | Moeda e mercador agora: desliga a compra do recrutamento e pede uma economia a mais. Sem compra |
| Quem está na fogueira (**Proposta**) | Cada recrutado ocupa um lugar em volta do fogo, com o retrato da porta. Quem foi recusado ou perdido deixa um lugar vazio. Clicar em alguém abre o diálogo da porta (#89), com rumores e troca. O impostor mente no rumor e pode enganar na troca. Quem vai na próxima saída se escolhe ao partir (ver "O acampamento em 3D", card #133). A região se escolhe pelo mapa, no M; no protótipo, que só tem a Feira, o mapa escolhe a rota | |
| Construção (**Proposta**) | Nenhuma, para o refúgio não virar um jogo de gestão | |
| A troca no protótipo (**Proposta**) | Os enxertos vêm da fome da carruagem, e não da troca (`docs/run.md`, seção 5). A troca só dá o que já existe: óleo, cura da mão ferida, conserto do gancho, um rumor a mais | |

Nos documentos, "run" é o jogo inteiro, até um final. O refúgio fica entre as **expedições** de uma mesma run.

### O acampamento em 3D

Conversa do Matheus com o Leonardo e o Claude em 21/12 (card #97). O que os dois escolheram está marcado como **Decidido**, e o que o Claude completou, como **Proposta**.

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Como se constrói (**Decidido**, Matheus, 21/12) | O acampamento é montado em volta da carruagem, no mesmo mundo 3D da cabine. Ele aparece quando a carruagem chega ao refúgio e some quando ela parte. Sair é andar pela porta, sem corte nem tela de carregamento, e a carruagem vista de fora é o casco do #128 | Uma cena de refúgio à parte, trocada por um controlador de fluxo: a saída vira um corte, e seriam dois jogadores para manter. Fica para quando o refúgio crescer a ponto de pedir isso |
| Nada de papel de fundo (**Decidido**, Matheus, 21/12) | O que o jogador alcança e o que ele vê em volta é 3D: o chão com relevo, a cerca, a carroça, as árvores, e a colina da Feira ao longe, com a roda-gigante e as tendas em silhueta e algumas luzes acesas. A distância se perde na névoa e no escuro, nunca numa pintura. Só o céu é pintado | As camadas pintadas do palco do refúgio (#127) como horizonte: assim que o jogador anda, elas se revelam como um papel de fundo |
| O tamanho (**Proposta**) | Uma clareira de uns 25 m de lado, cercada, com a carruagem estacionada perto de uma ponta. A cerca, as árvores e um barranco fecham a área andável, e a parede invisível que segura o jogador fica escondida atrás deles. A estrada por onde a carruagem chega sai pela abertura da cerca e some na névoa | Um refúgio grande, com vários lugares: pede mais arte e mais regras antes de o protótipo provar o ciclo |
| O que há nele (**Proposta**) | A fogueira no meio, com um tronco para sentar por visitante da run e mais um para o jogador; a carroça quebrada e a cerca torta do #127, agora em 3D; uma lona esticada como abrigo, caixotes, um varal com panos, árvores secas, o chão de terra batida com marcas de roda, tufos de mato e poças. Um canto fica livre para o comerciante, que chega com a moeda, no futuro | |
| A luz (**Proposta**) | O fogo é a luz principal: tremula, faz sombra e deixa a noite escura além da cerca. A lanterna na mão funciona como na cabine. Um luar fraco só recorta as silhuetas, e a névoa fica mais densa longe do fogo | Uma luz chapada pelo acampamento: tira do fogo o papel de centro |
| O som (**Proposta**) | O crepitar do fogo, mais alto perto dele, e o vento. Fora da carruagem, o som de fora não chega mais abafado pela cabine | |
| Zona segura (**Proposta**) | No refúgio não chega batida, e o tempo não gasta óleo nem paciência (o núcleo já não gasta). Quem é ignorado ali só vai embora: não bate de novo nem aparece na janela, porque a porta fica aberta e o jogador anda do lado de fora. A batida do prólogo vem na primeira estrada da run, que traz alguém com certeza, a não ser que ela chegue ao cerco (**Decidido**, Leonardo e Matheus, 22/12, card #134). | |
| Os recrutados (**Decidido**, Matheus, 22/12, card #133: modelo 3D e falas próprias; o resto é **Proposta**) | Quem foi recrutado senta num tronco em volta do fogo, com o modelo 3D do #126, e o primeiro fica do lado do fogo que se vê da porta. Mirar nele e apertar `interact` mostra uma fala dele no refúgio, com o nome e a voz, e ele olha para o jogador. As falas são as mesmas para humano e impostor (`docs/visitantes.md`, "Na fogueira"). Quem ainda não tem modelo não aparece, e o tronco dele fica livre. O tronco de quem foi perdido ou recusado fica vazio | O retrato da porta no tronco: pareceria um recorte ao lado de um modelo 3D |
| Escolher quem vai (**Proposta**, 22/12, card #133) | Ao puxar a corda para partir (no mapa, até o card #170), com alguém recrutado, aparece "Quem vai?": uma linha por pessoa, com o nome e onde ela vai (dentro, no estribo ou fica), e quantos cabem. Apertar a linha passa para a próxima opção que cabe na lotação, e Partir de novo confirma. Todos começam em "Fica" a cada volta. Quem é posto para dentro já aparece no banco | Mirar em cada recrutado no fogo (a proposta de 21/12): `interact` ali virou a conversa, e quem ainda não tem modelo 3D não aparece para ser mirado. Uma lista sempre aberta no mapa: a folha cheia de lugares e rumores não tem espaço |
| Sentar no fogo (**Proposta**) | O tronco do jogador senta como o banco da cabine (#125) | |
| Partir (**Proposta**) | Só de dentro da carruagem, puxando a corda de uma janela (card #170). Ao partir, a porta fecha, quem vai embarca e o acampamento fica para trás. Depois da última expedição, a carruagem não parte mais, e a corda diz "Passar a noite" (ver "A última noite", abaixo) | Partir de qualquer lugar, levando o jogador para a cabine: some com o caminho de volta, que é o que fecha a cena |
| A carruagem por fora (**Proposta** do Claude, 22/12) | O casco do Leonardo (#128), que já envolve a cabine de 2,4 × 4,8 m e pisa no chão do acampamento. A luz do fogo o alcança | Tratar de novo o modelo do #118, que veio do Tripo: o #128 o substituiu |
| Como a arte chega (**Proposta** do Claude, 21/12) | Primeiro um bloqueio: o acampamento inteiro em formas simples, já com a luz do fogo, a névoa e a saída pela porta, mostrado em capturas da tela do jogo para os dois aprovarem a composição. Depois, os modelos finais por script do Blender, com a paleta e as superfícies da cabine (`tools/blender/LEIAME.md`), e texturas novas de chão e de casca pelo pipeline de arte. O que um script fizer tosco demais (uma árvore, a carroça quebrada) pode vir do Tripo, como a carruagem | Modelar tudo de uma vez, sem bloqueio: com a régua de "muito bom", errar a composição joga fora a arte inteira |
| Se o retrato não bastar (**Proposta**) | Se nas capturas do bloqueio o retrato sentado parecer um recorte de papel, os recrutados ganham figuras 3D sentadas num card próprio, junto com o #126 | |
| Onde precisa rodar (**Proposta**) | Nos PCs dos dois. O fogo é a única luz que faz sombra no acampamento, além da lanterna na mão | |
| O que fica na tela (**Proposta**) | O acampamento é só apresentação. Quem viaja e quantas expedições faltam são do núcleo (o comando `ChooseTraveller`), e onde o jogador anda não é salvo: uma run carregada no refúgio abre com o jogador na cabine | |

### A última noite

**Em aberto desde 22/12:** a run ganhou finais e pode acabar no meio (`docs/run.md`, seção 7). Falta escolher se o final em que o impostor toma o lugar do jogador substitui esta noite (card #180).

O fim da run do protótipo (card #50). O Matheus aprovou em 22/12 que o impostor leva alguém junto; o Leonardo ainda não viu, então tudo aqui é **Proposta**.

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| Quando (**Proposta**) | De volta da última expedição, a corda diz "Passar a noite" (card #170), e puxá-la abre a placa "Terminar a viagem", que confirma. O jogador escolhe a hora, e pode antes conversar com todos no fogo | A noite cair sozinha na volta: tira a última conversa, quando o jogador já sabe que vai perder alguém |
| O que o impostor faz (**Proposta**) | Cada impostor que dormiu no refúgio some e leva junto um humano que também estava lá, sorteado. Sem humano, some sozinho | Só ir embora: o erro na porta não custaria nada. Destruir o refúgio: um erro só apagaria todos os acertos |
| O que ele deixa (**Proposta**) | A cena do "Erro com atraso" da ficha dele (`docs/visitantes.md`), contada em texto na tela de fechamento | As cenas montadas em 3D no acampamento: pedem a boneca, o véu e a máscara modelados. Ficam para um card próprio |
| A tela de fechamento (**Proposta**) | "De manhã": uma linha para cada um que entrou na carruagem, com o que foi dele (era um impostor, sumiu nesta noite, continua aqui, caiu ou sumiu na estrada), e a placa para começar outra viagem | Uma página de diário: o diário está fora do protótipo (`docs/prototipo.md`). Esta tela não é guardada em lugar nenhum |
| Quem ficou de fora (**Proposta**) | A tela não fala de quem o jogador recusou: ele não descobre se acertou | Contar a natureza de todos: responde a dúvida, e a run seguinte perde o peso |

### No protótipo e a ordem de construção

| Ponto | Escolha | Alternativa descartada |
| --- | --- | --- |
| O que entra (**Decidido**) | Tudo o que esta seção decide, menos o que ela deixa para depois: a janela como entrada e a moeda (ver `docs/prototipo.md`). A fome da carruagem entrou em 22/12 (`docs/run.md`) | Só a espinha, deixando o clandestino e o cerco para depois do playtest. Ou só o conserto do teste, sem provar o ciclo |
| A run do protótipo (**Decidido** em 18/12; o objetivo, a rota e o fim **mudam**, Leonardo, 22/12, card #151, ver `docs/run.md`) | 3 expedições pela Feira, com paradas e visitantes diferentes. Quem foi recusado pode bater de novo numa expedição seguinte. O impostor que entrou se revela no fim, e o protótipo acaba ali. Como só existe a Feira, o mapa escolhe a rota, não a região | 2 expedições: a troca na fogueira aconteceria uma vez só. Sem limite, até o jogador parar: difícil de equilibrar para o playtest |
| Como se constrói (**Decidido**) | Em fatias pela ordem da jornada, cada uma jogável sozinha (lista abaixo) | Um visitante de ponta a ponta primeiro: a porta seguiria quebrada para os outros. Por camada, primeiro todas as regras e depois todas as telas: semanas sem nada novo para jogar |

1. **A porta:** Abrir e Deixar subir com retorno, a cena do Segurar com a disputa contra quem força, e o ritmo novo das batidas. É o card #94.
2. **Dentro e fora:** quem cai, com o grito, o impostor que foge calado e as maldades pequenas.
3. **A fogueira:** a cena, os rumores, a troca, os ofícios e a escolha de quem vai na próxima saída.
4. **A janela:** o Ignorar, o rosto no vidro, cobrir e descobrir.
5. **O clandestino.**
6. **O cerco da Feira.**

**Proposta:** o que uma fatia só acrescenta ao vocabulário de `docs/arquitetura.md` vai na PR da própria fatia, junto com o código, como no #90. Exemplos: um lugar novo do visitante no estado da run, fatos novos (caiu, fugiu, subiu escondido), geradores novos (a queda, a fuga, o barulho) e comandos novos (Deixar subir). Só uma mudança de regra de um contrato vai antes, numa PR de documento, como pede o `CLAUDE.md`.

### Em aberto

- A dedução no refúgio (#50): como o jogador aponta quem foi.
- Os números: o risco de cair, a chance de fuga, a chance de alguém subir escondido, o ritmo do barulho do clandestino e o intervalo entre as batidas.
- Se o clandestino agarrado no teto pode cair numa estrada, como quem viaja no estribo, e o que ele faz se ninguém o achar. Hoje não cai e não faz mal nenhum (card #99).
- O ofício e a reação ao segurar de cada um dos 4 visitantes (`docs/visitantes.md`).
- Se a reação ao segurar conta como sinal no N/M e no simulador. O rosto na janela não conta (card #98).
- Como se expulsa um impostor descoberto dentro.
- Se um recrutado pode deixar o refúgio ou morrer lá, e quantos cabem na fogueira.

## Som e vozes

**Decidido:** não há vozes de verdade. As falas usam um som sintético, no estilo de Undertale, No, I'm Not a Human ou Papers, Please. Os sons de ambiente vêm de bancos gratuitos que permitam uso no jogo.

### Vozes (proposta)

- Cada personagem tem um timbre de fala, que soa enquanto o texto aparece letra a letra. Para horror, puxa mais para o murmúrio de Papers, Please do que para o blip de Undertale.
- **A porta abafa a voz:** com a porta fechada, tudo passa por um filtro abafado, que abre com a fresta. Ouvir melhor tem o custo de se expor, e o abafamento disfarça a falta de voz real.
- **Feito e trocado:** Matheus e Leonardo gravaram umas 30 sílabas cada (card #37), que foram as vozes até o #149. Ficam guardadas em `som/silabas/`.
- Com sanidade baixa: sussurros no mesmo formato e batidas que não existem.
- **A voz é um murmúrio contínuo (Leonardo, 21/12, card #111; vale para o playtest #53).** Ela não imita palavras nem faz pausas: soa do começo ao fim da fala e só então se cala. Substitui a sílaba por palavra do #46, em que as sílabas se cortavam a seco.
- **Os quatro da Feira (Proposta, card #149; o Matheus escolheu de ouvido em 22/12, falta o Leonardo ouvir).** Gente sussurrando baixinho, entrecortada, sem monstro: a primeira versão, com rosnado e sopro de fantasma, ficou demoníaca demais (Matheus). O acendedor tem a garganta de um homem grande. As vozes saem de duas gravações CC0 do Freesound, esticadas no tempo, picadas, embaralhadas e em parte invertidas: a intenção é que nenhuma palavra se entenda, em língua nenhuma, então continua não havendo dublagem. Substituem as do #111, feitas das sílabas gravadas, que não combinavam com o jogo:

| Quem | Caráter |
| --- | --- |
| A mãe | um sussurro de mulher, baixo e entrecortado |
| A noiva | a mesma mulher da mãe, mais aguda e em pedaços mais curtos |
| O menino | um sussurro baixinho e entrecortado, mais agudo que o das mulheres |
| O acendedor | a mesma pessoa do menino, bem mais grave |

Os quatro são lentos (1,7 vez a duração da gravação, no mesmo tom) e têm o mesmo ritmo: os primeiros candidatos soaram rápidos demais (Matheus, 22/12). A voz do menino não quebra; as "quebras de tom" de `docs/visitantes.md` ficam para depois do playtest. Os sussurros foram escurecidos, porque a porta fechada corta em 800 Hz e um sussurro vive acima disso, e perdem quase tudo acima de 1,8 kHz, porque os "s" e os estalos de boca estouravam.

Descartado: tocar as gravações mais rápido (voz de desenho animado) e subir só o tom das sílabas (soou robotizado). Guardado: as sílabas gravadas e a ferramenta que faz murmúrios delas (`som/silabas/`), para os sussurros da sanidade baixa.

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

### Música (proposta, card #186)

Ideia do Leonardo (22/12), com a referência "1 Hour of Dark Piano", de Lucas King. O Matheus escolheu as músicas em 22/12; falta o Leonardo ouvir.

| Onde | O que toca |
| --- | --- |
| Estrada | Frases curtas de um piano sombrio ("Nightmare"), com 15 a 35 s de silêncio entre elas. A primeira entra de 2 a 4 s depois da partida: com mais espera, o Matheus não chegava a ouvi-la (22/12) |
| Alguém na porta, ou o cerco | Nada: o piano some em 2 s com a batida e só volta de 2 a 4 s depois que a visita acaba |
| Refúgio | Uma música inteira, mais triste que assustadora ("Sleepy Upright Piano") |
| Perseguição do Apresentador (#185) | Sombria e forte ("Tension and Chase!", sem o começo longo), só com ele na estrada: mais alta e rápida quanto mais perto, sempre abaixo do aplauso. Recua na reverência, some com alguém na porta e corta quando ele alcança a carruagem. O piano fica calado enquanto isso |
| Menu principal | Um tema, quando o menu existir |

- O piano nunca muda por causa de um impostor nem conta o que a tela esconde.
- Descartado: piano o tempo todo, como na referência. Cobriria a batida, a voz atrás da porta e os passos no teto, e cansaria.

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
- **Modelos orgânicos complexos** (a carruagem com raízes) saíam toscos por script. **Proposta (card #128):** a carruagem com raízes, que no card #118 veio do Tripo, agora é feita por script (`tools/blender/exterior.py`). A mão que segura a lanterna continua vindo do Tripo.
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
- **A dedução** do traidor atrasado. Os rumores e a fogueira já estão decididos (ver "Rumores do refúgio" e "A jornada da porta, dos visitantes e do refúgio"); falta a dedução.
- **As perguntas de história do esboço:** o que aconteceu com o mundo, o que é a carruagem, quem é o protagonista. A fundação está em `docs/lore.md`; o que segue em aberto está na última seção dela.
