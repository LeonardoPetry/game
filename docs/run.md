# A Carruagem — a run do protótipo

22 de dez. de 2026 · Leonardo, com o Claude

## Status deste documento

Este documento diz o que o jogador tenta fazer numa run do protótipo, do refúgio ao teatro. É a reforma da run, dos cards marcados **[Pano]** no Trello. Onde ele diverge de `docs/brainstorm.md` ou de `docs/prototipo.md`, vale este, porque é o mais recente.

- **Decidido:** as respostas do Leonardo no [card #151](https://trello.com/c/4JO8r8d6), em 22/12.
- **Proposta:** o detalhe que veio dos cards, citado pelo número. Pode ser trocado sem custo.
- **O que veio do `/critico` de 23/12** está marcado com o card [#191](https://trello.com/c/FBTMYbZa). O Matheus escolheu fazer a run inteira, sem corte, antes de chamar de jogável. Em 23/12 os dois decidiram que o jogador escolhe quem o Apresentador leva e que o jogo passa de quatro visitantes. O resto é Proposta.

**Pouco disto está no jogo.** Já entraram o tempo na estrada (#156), a perseguição (#157), a porta que abre para vigiar a estrada (#158), o Apresentador nela, com o aplauso e a poeira (#159), e a escolha de quem ele leva, com a derrota quando não sobra ninguém (#160), a vigia de quem viaja no banco (#162) e a trilha da perseguição (#185). Também entraram o porão provisório, a troca de achados pela página (#177, #173) e a fome na volta (#163). No resto, o código segue como está em `docs/prototipo.md` e `docs/brainstorm.md` até cada card entrar.

## 1. A run em uma página

**Decidido:** o objetivo da run é **encerrar o espetáculo da Feira**. O jogador junta três peças, leva-as ao teatro e faz o pano descer.

```
 EXPEDIÇÃO 1              EXPEDIÇÃO 2                EXPEDIÇÃO 3
 a última página          a corda do pano            a máscara
 (acampamento)            (roda-gigante)             (carrossel)
      │                        │                         │
      └─► refúgio ─────────────┴─► refúgio               └─► TEATRO: o pano desce
          a carruagem come         a carruagem cobra
```

Três forças apertam o jogador:

- **O Apresentador** vem atrás da carruagem e leva gente.
- **A carruagem** cobra comida a cada volta, e o que ela aceita é o que foi de alguém, ou alguém.
- **A porta** continua a mesma: quem entra pode ser um impostor.

Isso conversa com a lore: num mundo que esqueceu como terminar as coisas (`docs/lore.md`), a Feira é um espetáculo que nunca acaba, e o jogador é quem o termina.

## 2. As peças e o cartaz

| Ponto | Escolha |
| --- | --- |
| As três peças (**Decidido**) | A última página, a corda do pano e a máscara |
| Onde ficam (**Proposta**, #171) | A página no acampamento, a corda na roda-gigante e a máscara no carrossel, presa a um cavalo (no código desde o card #175) |
| Como o jogador sabe o objetivo (**Proposta**, #171) | Um **cartaz do espetáculo** pregado na cabine, com três espaços vazios na forma das peças. Cada peça achada é pendurada ali. Não há tela de objetivo nem menu |
| Perder uma peça (**Proposta**, #167 e #171) | Na terceira saída, a página e a corda que faltarem estão nas duas primeiras paradas, à vista, e a carruagem não sai de uma parada enquanto uma peça estiver nela (no código desde o card #167). Na primeira, a página recusada na porta fica no acampamento, ao alcance do gancho. Com a carruagem parada, o vento a arrasta até o caixote, com som e legenda, e ela fica batendo ali (card #211), à vista da janela mesmo com duas pessoas no estribo. Depois disso o gancho a alcança sem outra busca (card #212) |
| Quando o teatro abre (**Proposta**, #171) | Só com as três peças. Nenhum caminho pode deixar a run sem saída, e um teste prova isso |

## 3. O mapa de ramos

**Decidido:** um mapa de ramos entra no lugar do anel de cinco pontos, e o jogador escolhe o lado **na bifurcação**. O mapa deixa de abrir de qualquer lugar com a tecla M.

**No código desde o card #167** (**Proposta**, como todo número e lugar daqui): três mapas feitos à mão, um por expedição. A estrada se escolhe pelas janelas (#168), e só por elas desde o #170.

| Expedição | Caminho |
| --- | --- |
| 1 | Portão → **Carroça quebrada** (os achados) ou **Gente na estrada** → Acampamento → Portão |
| 2 | Portão → **Carroça quebrada** ou **Gente na estrada** → Desvio → **volta cedo** ou Encruzilhada → **estrada calma**, mais longa, ou **cerco** no Acampamento → Roda-gigante → Portão |
| 3 | Portão → **Carroça quebrada** ou **Gente na estrada** → Carrossel → Teatro → Portão (até o #179 fazer o fim no teatro) |

- Só se anda para a frente, e o caminho deixado para trás é riscado.
- A folha mostra o mapa inteiro da saída, sem neblina: para escolher é preciso comparar. Em cada saída, a carruagem só volta ao refúgio depois de rodar até o portão.
- Pela Gente na estrada alguém sempre vem bater, se ainda houver quem bata e a carruagem esperar. Pela carroça quebrada é a sorte de sempre.
- A volta cedo da expedição 2 leva ao refúgio sem a corda, que reaparece na terceira.
- O cerco deixou de ser sorteado nestes mapas: ele está no ramo perigoso da segunda saída (#176).
- Na terceira saída, a corda do gancho nunca leva o gancho embora, e a peça que segura a carruagem fica ao alcance mesmo sem óleo. Sem isso a run poderia travar ali.
- No máximo um ícone por mapa mente. A pista da janela nunca mente.

**As três opções do mapa 2** são duas bifurcações seguidas, cada uma com dois lados. O trecho até cada uma não gasta óleo, não traz outra batida e não afasta o Apresentador; quem estava para bater bate lá.

### A bifurcação (**Proposta**, no código desde o card #168)

1. A escolha é sempre num ponto sem parada: o portão, na saída, o desvio e a encruzilhada. Até o desvio, e dele até a encruzilhada, a carruagem anda 15 s e para.
2. Cada janela lateral mostra uma estrada, com pistas do que há nela: luz, som, marcas no chão. Todo som tem um sinal visual junto.
3. O jogador puxa a corda ao lado da janela, e a carruagem vira para aquele lado.
4. A carruagem espera e nunca escolhe sozinha, mas o Apresentador continua vindo.
5. Com um caminho só pela frente, qualquer uma das duas cordas segue viagem.

| Onde | Janela esquerda | Janela direita |
| --- | --- | --- |
| Portão | Carroça quebrada: uma carroça parada, entulho e um lampião morrendo; madeira rangendo | Gente na estrada: fogo aceso, roupa no varal e sacos; o fogo estalando |
| Desvio | Voltar cedo: os lampiões acesos e a cerca do caminho de volta; sem som | Seguir: bandeirolas, um estandarte e uma máscara no chão, quase no escuro; sem som |
| Encruzilhada | Estrada calma: cerca, toco e estandarte, sem lampião; sem som | Cerco: máscaras no chão, um lampião e uma carroça com alguém passando na janela; o murmúrio da multidão |

As pistas usam os modelos e sons que o jogo já tem; a arte própria é o #169. O pano baixado sobre a janela as esconde.

### O mapa como item (**Proposta**, no código desde o card #170)

- Fica num prego ao lado da porta. Ocupa as duas mãos, precisa de luz e não para o tempo.
- Mostra o caminho, os ícones e os rumores. A escolha continua na bifurcação.
- **No código desde o #169** (**Proposta**), a caixa marca os achados e as duas pessoas marcam Gente na estrada. No Desvio, a seta indica a volta cedo e a lua, o caminho quase no escuro até a Encruzilhada. O ramo de folhas marca a estrada calma. As máscaras só aparecem quando a multidão já está à vista na estrada do cerco e ficam na folha depois da chegada.
- Tudo o que move a carruagem é da corda: partir, seguir, voltar ao refúgio e a última noite. A run termina sem ninguém pegar o mapa.
- Pode falhar pela história (ainda fora do código): um impostor risca uma estrada falsa, ou a carruagem o come. A run segue pelas janelas.
- **Volta atrás se**, no teste, a pessoa pega e devolve sem pensar. Aí ele abre de novo de qualquer lugar, e só a bifurcação fica.

### O cerco e a estrada bloqueada

- **Decidido:** o cerco só acontece a partir da segunda expedição.
- **Proposta** (#176): ele sai do sorteio e mora no ramo perigoso da expedição 2. Enquanto dura, o aplauso some e o Apresentador não avança.
- **Proposta** (#176): uma estrada bloqueada se abre com o gancho, mandando alguém descer ou pegando o caminho mais longo. Toda barreira tem pelo menos duas saídas.

## 4. O Apresentador

**Decidido:** ele persegue a carruagem, e o aplauso lento é o som dele. Os números e as regras finas seguem em teste no trecho do [card #153](https://trello.com/c/yoL6qogo).

| Regra | Proposta (#157, #159) |
| --- | --- |
| A distância | Contada em segundos até a carruagem. Cai com o tempo, e nenhuma tela mostra o número |
| Olhar o segura | Visto pela porta, ele para e faz uma reverência, mais curta a cada olhada na mesma parada: 14, 10, 6 e 2 s. Ela acaba mesmo se ele estiver sendo visto. Partir zera a conta e o deixa para trás |
| Saber onde ele está | O aplauso muda de volume, brilho e ritmo com a distância, e a poeira da porta treme no mesmo ritmo, para quem joga sem som. Ele nunca surge do nada |
| Quando alcança | Leva alguém de dentro ou do estribo. Sem ninguém, leva o jogador. Quem escolhe a pessoa é o jogador (#191, abaixo) |
| Folga | Depois de um pico, de 30 a 45 s sem ameaça nova |
| Por expedição | Na 1, aparece longe, na volta, e não alcança ninguém. Na 2, começa com o dobro da distância. Na 3, já está na estrada na partida |

**O que o trecho de teste mudou em relação ao card, e falta escolher:**

- No #157, a reverência dura mesmo sem ninguém olhar, e é assim que está no núcleo. No trecho, ele só para **enquanto é visto**. Quem escolhe entre as duas é o playtest.
- A corda do gancho vem numa manivela, como no trecho (no jogo desde o card #214; `docs/brainstorm.md`, "Paradas").

**Resolvido no #160 (Proposta):** quando ele leva outra pessoa, precisa ficar claro que não foi o jogador. Em 22/12, o Leonardo viu a noiva ser levada da porta, a luz apagou e ele achou que tinha morrido. Agora o jogador aponta a pessoa e, quando a luz volta, a legenda diz o nome dela.

**Escolha alguém:** quem o Apresentador leva é o jogador que escolhe (**Decidido**, Leonardo e Matheus, 23/12, #191). Se ele levasse quem está mais perto, gente a bordo viraria só escudo. Os detalhes abaixo são Proposta:

1. O aplauso para, e a mão enluvada entra pela fresta.
2. O jogador aponta quem vai, com 8 s para decidir. Nenhum número aparece: a mão avança para o rosto do jogador conforme o tempo acaba. Se não aponta, ele leva o jogador.
3. Um impostor não o satisfaz: ele volta mais cedo. O jogo não explica por quê, e é assim que o jogador pode deduzir quem entregou. Fora do código: é hipótese de balanceamento, para medir no playtest.

- **Por que não é a mesma decisão da fome** (seção 5): aqui é no susto, e só serve uma pessoa. A carruagem cobra no refúgio, com calma, e aceita um objeto.
- **Como isso responde à queixa acima:** quem apontou sabe que foi outra pessoa.
- **O que o simulador precisa mostrar:** deixar todo mundo entrar não pode ser a melhor jogada em todas as runs.

**A batida que é ele (Proposta, #191):** uma vez por run, na volta da expedição 2, o aplauso para sem o jogador estar olhando e logo batem à porta. É ele. Fora dali, o aplauso só para quando ele é visto, no cerco ou quando já alcançou, e esse silêncio sem motivo é a pista. Abrir é ser alcançado; olhar pela fresta provoca a reverência; segurar é a disputa de sempre.

**Vigiar a estrada:**

- **Proposta** (#158, no código): a porta abre sem ninguém batendo, mais que a fresta (60° em vez de 26°), porque na fresta a estrada vira uma tira. Quem bate tapa a vista: enquanto o jogador interroga, não segura o Apresentador com o olhar. É o que dá preço a cada pergunta, sem barra nenhuma (#191).
- **Proposta** (#162): dá para pedir a quem está no banco que vigie. A pessoa só avisa, não provoca a reverência, e pode errar. O impostor erra mais, mas nenhum erro sozinho entrega ninguém.
  - No código: um de cada vez. A pessoa olha a cada 35 a 60 s e diz que não há ninguém, que há alguém ou que está perto (a 25 s ou menos). Um humano erra 20% das vezes e um impostor, 35%; os dois dizem o contrário do que há. Uma em cada quatro olhadas é contada com 8 s de atraso, igual nos dois.
  - Pedir de novo, ou a outro, não traz o aviso mais cedo: senão, bastava perguntar até a resposta se repetir.
  - No simulador (400 expedições de 7 min com cada natureza), quem conferisse todos os avisos e julgasse só pela conta de erros acertaria 70% das vezes. No cara ou coroa, acertaria 50%.
- **Proposta** (#185): a trilha da perseguição diz o mesmo que o aplauso, mais baixa que ele, e corta quando ele alcança a carruagem.

## 5. A fome da carruagem

**Decidido:** a fome e dois enxertos entram no protótipo, sem esperar o trecho de teste (#210). Dá para alimentar a carruagem com uma pessoa.

**No protótipo (#163).** Na primeira volta, uma fita de cabelo vem com a página ou fica na soleira se a carruagem voltou cedo. A madeira a engole sem gastar espaço no porão. Nas demais voltas, se o Apresentador levou alguém, um botão dessa pessoa fica no banco ou no estribo. A fita e o botão são provisórios.

A carruagem aceita comida, velas e quem está na fogueira. Ao adiar a decisão e tentar partir, o jogador vê o que ela escolheria. A preferência atual é botão, primeiro objeto aceito no porão e por último uma pessoa. O jogador pode voltar atrás. Se não houver oferta, a tela avisa antes do final da fome.

**Regras de design**

- Ela cobra uma vez a cada volta ao refúgio. Não há medidor.
- Na expedição 1, come sozinha um achado que foi de alguém. A partir da 2, o jogador escolhe um objeto ou uma pessoa. Se não escolher, ela escolhe.
- Dar uma pessoa é a acusação do jogador, e ele pode errar. O jogo nunca diz se ela era humana.
- Se o Apresentador já levou alguém nesta expedição, a carruagem sempre aceita um objeto, e há um ao alcance: duas perdas seguidas sem escolha seriam só castigo (#191).
- Na tela, a porta não fecha, a madeira do chão se abre, e um recrutado diz: "Ela quer uma coisa que foi de alguém".

**Os dois enxertos (#164).** Depois de alimentar a carruagem pela primeira vez, puxe a corda para partir. Há um lampião e uma luva na soleira. Encaixe um deles ou deixe os dois para trás. A escolha vale para o resto da partida. A oferta na soleira e os valores abaixo são provisórios.

| Enxerto | Vem de | O que faz | O preço |
| --- | --- | --- | --- |
| O olho, na parede de trás | Um lampião de alguém | Uma reverência automática por travessia com o Apresentador em aproximação e a estrada visível | Em algumas travessias, vira o olhar para dentro |
| O braço, na escotilha | Uma luva de couro | O periscópio revela uma reserva extra na roda-gigante e outra no carrossel | De cada quatro medidas, bebe uma. A lanterna recebe até três |

O ouvido no teto, o enxerto de uma pessoa e o limite de enxertos ficam para o jogo completo.

## 6. As três expedições

Tudo aqui é **Proposta**, fora o que as seções acima decidem.

### Expedição 1: aprender (#173, #181)

- A cabine começa escura, e a luz cai primeiro no cartaz. **No código desde o card #181:** só a chama da lanterna à vista, um facho que acha o cartaz e depois a cabine, em uns 6 s. O jogador anda e olha o tempo todo, e pegar a lanterna faz a cabine começar a acender na hora.
- A primeira batida vem na primeira estrada, com a carruagem andando (no código desde o card #181), e quem bate continua lá se a carruagem chegar antes da resposta. A primeira bifurcação não castiga nenhum lado.
- **A última página está com quem bate no acampamento.** A pessoa a mostra pela fresta. Se entra, entrega. Se não, troca por óleo ou por um achado. Recusada ou perdida, a página fica ao alcance do gancho.
- Cada mecânica aparece três vezes: ver sem risco, usar com calma e usar sob pressão.
- Quem trava recebe ajuda em três passos: um som, depois uma fala ou um rangido, e só então uma linha de texto. **No código desde o card #181,** até a segunda partida: aos 20 s sem avançar, o som do que leva adiante (as duas cordas balançam, ou o papel farfalha lá fora; na porta, é a própria batida); aos 35 s, a madeira range ali, ou quem bate chama; aos 50 s, a linha. O tempo não corre com o mapa na mão, num posto no acampamento nem para quem está vasculhando a parada.

### Expedição 2: escolher (#174, #176)

- **A corda do pano está presa no alto da roda-gigante.** Um relâmpago a mostra de graça; a lanterna mostra na hora, mas gasta óleo. O primeiro relâmpago é garantido.
- Depois, o jogador a fisga de memória, com o Apresentador chegando.
- O cerco mora aqui, no ramo perigoso. Ele ainda não traz de volta uma peça perdida: a multidão tapa a parada até a carruagem sair, e a página só reaparece na terceira saída (o resto do #176).

### Expedição 3: a virada (#175, #179)

- **A máscara do carrossel só passa no escuro.** Com a lanterna acesa, em qualquer lugar da cabine, o carrossel termina a volta e para com a máscara atrás da coluna, e uma nota diz que nada ali gira na luz (a nota é **Proposta**, no código desde o card #175). No escuro ele roda, uma volta a cada 12 s, e o gancho pega a máscara quando ela passa pela frente. A música dele dura uma volta e muda de frase com a máscara na frente, então dá para mirar pelo compasso (**Proposta**, no código desde o card #182). É a única cena que contraria o que o jogo ensinou: até ali, luz e olhar protegem.
- **O teatro (no código desde o card #179):**
  1. Com as três peças, os cavalos não saem dali. O cartaz ao lado da porta entrega uma peça por vez, com um [E] para cada: vestir a máscara, ler a última fala e amarrar a corda no pano. O lugar dela no cartaz fica vazio.
  2. **Proposta:** a máscara fica no rosto do jogador, e não no palco. Ela escurece a borda da vista ao ser vestida e outra vez na manivela, que é onde ele faz o último ato. A página fica no balcão do palco, e a corda, na lateral do pano.
  3. O alçapão passa a abrir na corda do pano, com a mesma manivela do gancho, de costas para a porta. Soltar guarda o que desceu, e [R] levanta para ir olhar a estrada.
  4. O aplauso chega mais perto enquanto isso. Se o Apresentador chega antes, leva alguém, e o jogador volta a puxar de onde parou. Sem ninguém, leva o jogador.
- **O tamanho do pano (Proposta):** quatro cordas do gancho, uns 40 s em puxadas curtas. Medido em `simulation/run_curtain_simulation.gd`: sozinho, dá para vencer com ele a 60 s, e com ele a 45 s só olhando para trás uma vez na hora certa. Segurar o botão sem parar perde de qualquer distância. Com um humano a bordo, até com ele a 30 s se vence, ao preço dessa pessoa.
- **A plateia (#191, no código desde o card #179):** quem o jogador perdeu ou entregou aparece na primeira fila quando ele veste a máscara, de frente para ele e com a máscara sorridente do teatro. O sorriso é igual para todos, então não diz a natureza de ninguém. Quando o pano cai, eles somem e as máscaras ficam no chão. É o motivo para querer terminar.
- **Palmas aqui dentro (#191, só entra se passar num teste):** se há um impostor a bordo, alguém aplaude no ritmo do Apresentador, que vem mais rápido. O jogador está de costas: ou segue puxando, ou larga a corda e se vira.
  - **A ressalva do Leonardo (23/12):** um impostor que se revela sozinho quebraria a dedução, que é o centro do jogo.
  - **A versão a testar:** as palmas dizem que há um, nunca quem. Param quando o jogador se vira, e ninguém é apontado. Quem ele entrega sai do que viu na porta, nos rumores e na estrada, e ele pode errar.
  - **Passa se** quem joga acusa por algo que lembrava, e não no chute, e se a porta continua importando na run seguinte.
  - **Se não passar,** sai. O impostor a bordo segue pesando contra o jogador na estrada, sem aviso nenhum.

## 7. Como a run acaba

**Decidido:** a run pode acabar em derrota no meio, antes do teatro.

**Proposta** (#180, no código): quatro finais, de até 30 s cada, em tempo real. Cada um começa por algo que o jogador fez.

1. O pano desce, e o aplauso para. O Apresentador sai diante do pano, faz a última reverência e some, a plateia some também, e a vela apaga (uns 10 s). A página conta o que foi de cada um.
2. A carruagem come você.
3. O Apresentador leva você.
4. O impostor toma o seu lugar: a cabine escurece, e quando a chama volta alguém está diante do jogador com a máscara dele no rosto (uns 7 s). A página não diz quem era. É a verdade que `docs/lore.md` guarda em "O ciclo entre as runs".

**Quando o final 4 acontece (Proposta, #191, no código):** o pano desce, mas só sobrou impostor a bordo. Se ainda há um humano, o impostor leva esse humano, como na última noite de hoje, e o final é o 1. Com isso, a run nova acaba no teatro, porque a última expedição não deixa peça para trás. A última noite (#50) só resta para uma run salva antes de o teatro prender a carruagem.

**As cutscenes (Decidido):** entram no jogo, mas depois; não se faz nenhuma agora. **Proposta:** até lá, a única que toma a câmera é a cena já pronta do #150, só na primeira vez que o Apresentador leva alguém (#160).

## 8. A porta e os achados

- **Os sinais do impostor** (**Proposta**, #178): espalhá-los entre as ações da porta, para as duas ações grátis não bastarem. Depende da saída escolhida no [#70](https://trello.com/c/Sdo9YYon). Todo impostor continua mostrando o mínimo de sinais.
- **Só vale o sinal que se percebe** ([#190](https://trello.com/c/mIZFVhYv) e #191, em teste). O sorteio reserva no máximo um sinal de voz por visitante. A voz pode soar de dentro da cabine, ganhar um segundo sussurro ou cair de tom no meio da frase. A legenda descreve o que se ouve, inclusive quando um humano tem a mesma mania. A chuva que atravessa o rosto aparece por enquanto em texto. O clima e as contradições que dependem de uma resposta específica ficam fora do mínimo de duas pistas. A contradição só entra no registro quando o visitante dá a resposta correspondente.
  - **A conferir jogando**. Comparar a primeira fala com a resposta à pergunta, com fones, em mono e sem som. Avançar o texto no meio da resposta e verificar se a pista ainda é compreensível. Depois, atender outro visitante e conferir se a voz anterior sumiu. Observar se a legenda entrega a solução por contagem e se o segundo sussurro se distingue da reverberação da porta.
- **Os achados** (#177). O protótipo usa três espaços configuráveis em `BalanceDef.hold_capacity`. Comida, velas e remédio ocupam um espaço por unidade. Com o porão cheio, a partida espera a escolha de largar o novo achado ou substituir um antigo, inclusive depois de carregar o save. O óleo recupera até duas medidas na lanterna. Página, corda e máscara vão para o cartaz.
- Depois de olhar pela fresta, cada tipo de objeto no porão ganha uma opção de troca pela página. O visitante leva uma unidade e vai embora. A troca consome o objeto de vez, inclusive se era o último antes da volta.
- Comida e velas alimentam a carruagem. Curar a mão com remédio continua como proposta. O mesmo pode servir a mais de um fim.

### Mais gente na porta (#191, #192)

**Decidido** (Leonardo e Matheus, 23/12): o jogo passa de quatro visitantes. Chegar a oito, a ordem e o sorteio são **Proposta**.

A porta tem sete visitantes: os quatro primeiros, a moça, o velho e a coveira. O repo tem retratos para mais três, abaixo. Com mais gente do que cabe numa run, cada run sorteia quem aparece, e a segunda não repete a primeira.

| Quem | O que já existe | O que falta na arte da porta |
| --- | --- | --- |
| O homem de chapéu | Ficha, retrato, olhos fechados e relevo, aprovados pelos dois em 16/12. Hoje só servem aos testes | Nada |
| A moça de capuz vermelho | **No jogo** desde 23/12: porta, conversa, voz, banco e fogueira | Nada |
| O velho de terno | **No jogo** desde 24/12: porta, conversa, voz, banco e fogueira | Nada |
| A coveira | **No jogo** desde 24/12: porta, conversa com a acusação, voz, banco e fogueira | Nada |
| O encapuzado | Ficha, e um retrato de referência com os olhos brilhando | Gerar de novo sem os olhos, porque o brilho é sinal de impostor |
| O médico da peste | Retrato de referência | Decidir: a máscara esconde os olhos, e dois sinais somem |

- **A ordem:** entraram a moça, o velho e a coveira. O próximo é o homem de chapéu, que espera as três imagens do corpo. O encapuzado vem quando os sinais de voz soarem (#190), porque nele o jogador decide pelo que ouve. O médico da peste fica por último.
- **O que cada um ainda pede, além do retrato:** ficha (segredo, mania, ponto sensível, abertura e ofício), a conversa e os rumores, a voz e o corpo em 3D para o banco e a fogueira, que parte de três imagens (frente, perfil e costas).
- **As manias vão se repetir** entre visitantes, e isso ajuda: decorar quem tem qual deixa de bastar.

### Três acontecimentos na porta (**Decidido**, #192)

O Leonardo e o Matheus aprovaram as três em 23/12. Cada uma acontece **no máximo uma vez por run**, e nenhuma na expedição 1, em que o jogador ainda aprende a porta.

**1. Dois batem juntos.** Duas pessoas na porta, e só cabe uma. Uma acusa a outra.
- **As naturezas:** podem ser dois humanos ou um humano e um impostor. O jogo nunca avisa qual dos casos é. Se fosse sempre um de cada, bastaria achar um sinal para saber dos dois.
- **A acusação** segue a regra dos rumores: o humano diz a mania verdadeira do outro, e o impostor mente sobre ela.
- **O custo:** a paciência é uma só para os dois. Examinar um gasta a do outro.
- **As saídas:** abrir para um, ou para nenhum. Quem fica de fora viu você escolher.
- **A carruagem já cheia:** a cena não acontece.
- **O que pede:** dois retratos lado a lado na fresta e a escolha de quem examinar. É a mais cara das três.
- **No jogo desde o card #196.** São **Proposta**: a chance de 35% por batida, da expedição 2 em diante (`BalanceDef.pair_chance`); o segundo rosto por trás do primeiro, acima do ombro, porque a fresta só tem a largura de meio rosto; a placa "Ao lado: …", que vira para o outro sem custo; e o que um gasta sair também da paciência do outro, até o tempo de que ele precisa para mostrar os sinais mínimos, para ainda poder ser julgado. A fresta e a lanterna ficam como estão ao virar; olhar o outro de perto é outra ação. Quem fica de fora conta como recusado, ou como ignorado se ninguém respondeu a nenhum dos dois: não bate de novo na mesma expedição, e na seguinte lembra.
- **Alternativas descartadas:** dois retratos na mesma altura (não cabem na fresta), e uma conversa a três (cada um já fala contra o outro quando é a sua vez).

**2. Quem você recusou volta copiado.** Um humano recusado pode bater de novo na expedição seguinte, e já não ser ele.
- **A pista é a mágoa que falta.** Quem foi recusado volta com menos paciência, regra que o jogo já tem para quem o jogador ignorou. A cópia volta gentil, como se fosse a primeira vez.
- **A segunda pista é a memória.** O humano cita o que você fez: "Da outra vez você ergueu a lanterna." A cópia não sabe, ou erra.
- **Além disso,** a cópia mostra os sinais de um impostor comum.
- **O que ela ensina:** recusar também tem preço. O "não" deixa de ser a resposta segura.
- **O que muda (⚠️ regra nova):** a natureza é sorteada no começo da run e não mudava. Aqui ela pode mudar uma vez, só fora da carruagem, e a troca vira um fato no registro da run (`visitor_copied`), que nenhuma tela mostra.
- **No jogo desde o card #196.** São **Proposta**: a chance de 50% por volta de um humano recusado (`BalanceDef.copied_chance`), as falas de memória (`docs/visitantes.md`) e a cópia só não saber, sem nunca errar. A mágoa não ganhou regra nova: a paciência gasta já não volta na run, e a da cópia recomeça inteira.

**3. O impostor que não sabe que é um.** Ele tem medo de impostores e quer ajudar a achá-los.
- **Na porta,** ele mostra os sinais como qualquer impostor, então a dedução continua justa. O que muda é o comportamento: ele não força a porta e não mente nos rumores.
- **No refúgio,** ele começa a notar. "Hoje não senti o frio." / "Você me viu respirar?"
- **Antes da última partida,** ele pede que você decida: "Se eu não responder amanhã, não abre." O jogador escolhe entre deixá-lo ficar e pedir que vá.
  - **Se fica,** ele segue como os outros, e pode viajar. A bordo quando o pano desce, conta como qualquer impostor: leva um humano, ou toma o lugar do jogador se só houver impostores.
  - **Se vai,** ele não leva ninguém, e a run perde quem mais ajudava.
  - **Mudou no #179 (Proposta):** a pergunta era na última noite no refúgio, que a run nova não tem mais, porque acaba no teatro. Sem isso, a cena nunca aconteceria.
- **No jogo desde o card #196.** São **Proposta**: a chance de 40% por batida de um impostor, da expedição 2 em diante (`BalanceDef.unaware_chance`); as três falas serem as mesmas para quem quer que seja; ele também não fazer maldade na estrada, vigiar tão bem quanto um humano e cair do estribo em vez de sumir calado; e a escolha aparecer ao puxar a corda para a última partida, na linha dele em "Quem vai?" (numa run salva antes do #179, em "Passar a noite"). Outro impostor no refúgio continua levando alguém. A coveira e o acendedor empurram a porta segurada por temperamento, sejam o que forem, e ele também. O medo de impostores ainda não tem fala própria: a ajuda dele é dizer a verdade nos rumores, na acusação e na vigia. De manhã, quem foi mandado embora aparece como "Foi embora antes da noite", sem dizer o que era.
- **Por que é a mais forte (segredo dos autores):** pela lore, quem joga a run depois do final do impostor já é o impostor que tomou o lugar do jogador, e não sabe (`docs/lore.md`, "O ciclo entre as runs"). Ele é o jogador visto de fora. O jogo nunca diz isso.

**A ordem:** primeiro o recusado que volta, que reusa quase tudo; depois o impostor que não sabe, que é texto e uma escolha; por último os dois juntos.

**As três estão no jogo** desde 26/12 (card #196). Falta jogar para acertar as chances.

**O teste mais barato:** as três cabem no teste de papel (#166), com cartas de natureza.

## 9. A ordem de construção

**Decidido** (Leonardo, 25/12, [#210](https://trello.com/c/wPyDxOpG)): as etapas 2 e 3 estão liberadas. Substitui "só começam se o trecho de teste passar" (#155). Os dois autores já jogaram o trecho vezes demais para dizer se ele dá medo, e quem responde é o playtest, com gente de fora. O risco aceito é construir em cima de um Apresentador que talvez não assuste.

| Etapa | O que entra | Cards |
| --- | --- | --- |
| 0. Decidir | As respostas e estes documentos | #151, #152 |
| 1. Tensão | O trecho de teste. Depois dele, o tempo de verdade na estrada, o Apresentador, a fresta e o vigia | #150, #153 a #162 |
| 2. Carruagem | A fome, os dois enxertos e a trilha que acelera | #163 a #165, #182, #185 |
| 3. A run inteira | Mapas, bifurcação, cartaz, as três expedições, o teatro e os finais | #166 a #183 |

**Congelado até o playtest da run inteira (#183) (Decidido; era até o trecho passar, #210):** as cenas da manhã, o uso dos móveis e a tela de título. A estrada e as paradas em 3D (#184) **não** congelam.

**Gente de fora em cada etapa (Proposta, #191).** Os dois autores já conhecem as regras e o trecho, e cada pessoa só joga pela primeira vez uma vez. Os 10 a 12 amigos se dividem, um por vez e sem explicação:

| Quando | Quantos | O que se quer saber |
| --- | --- | --- |
| O trecho de teste, já | 2 ou 3 | Dá medo? Entendem que olhar o segura? |
| Fim da etapa 1 | 2 ou 3 | A porta e o Apresentador juntos fazem hesitar? |
| Fim da etapa 2 | 2 | A fome é uma decisão ou uma taxa? |
| A run inteira (#183) | os outros | Dizem o objetivo sem ajuda? Contam uma decisão que doeu e um medo específico? Querem jogar de novo? |

Quem é de fora precisa de um executável com uma tela mínima de começar e o volume. Ele sai de `tools/exportar.sh` (card #227), e o roteiro das sessões está em `docs/playtest.md`. Essa tela mínima não é a tela de título, que segue congelada (acima).

**Duração:** de 35 a 45 minutos por run é um orçamento de tempo, ainda não medido. Quem mede é o playtest da run inteira (#183).

**O simulador da jornada (#183)** joga a run inteira pelas regras, do refúgio ao pano, com cinco jeitos de jogar, e para no primeiro defeito: rota sem saída, peça duplicada, save recusado, teatro sem as três peças, captura na primeira saída. Ele conhece os segredos e mira bem, então os minutos dele são o mínimo, e não dizem se dá medo. Em 48 partidas por jeito (sementes 2 a 49, 27/12):

| Jeito | Vitórias | Minutos em média | Pessoas perdidas por run |
| --- | --- | --- | --- |
| Deixa todos entrarem | 40 de 48 | 14,6 | 3,1 |
| Investiga e recusa com dois sinais (4 olhadas por estrada) | 38 de 48 | 15,2 | 1,8 |
| Procura com o periscópio e poupa óleo | 38 de 48 | 14,9 | 4,4 |
| Nunca olha para trás | 2 de 48 | 16,9 | 5,4 |
| Recusa todos | 0 de 48 | 11,9 | nenhuma |

- **Em aberto (para os autores):** quem recusa todos não venceu nenhuma, nem olhando para trás quatro vezes por estrada (0 de 96 com duas faixas de sementes). Sem ninguém, a primeira captura já é o fim. É o que a regra da seção 4 diz, mas o brainstorm promete que recusar é "uma escolha real". O playtest mostra se alguém joga assim e se entende por que perdeu.

## 10. Em aberto

- **Porão em grade (#58) ou poucos espaços sem grade (#177)?**
- **A reverência dura sem ninguém olhar?** (seção 4)
- **O impostor pode se revelar antes do fim?** O card #151 lista "o impostor só se revela no fim" entre os Decididos que a reforma muda, mas nenhum card diz como. As palmas no teatro (seção 6) avisam que há um, sem dizer quem, e só entram se passarem num teste (#191). Até ser escolhido, vale o Decidido de hoje.
- **O playtest da run inteira (#183) substitui o #53?**
- **Quantos visitantes aparecem em cada run?** O jogo passa de quatro (seção 8), e a run sorteia entre eles. Falta o número, que o simulador e o playtest ajudam a escolher (#192)
