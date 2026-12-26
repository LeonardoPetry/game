# A Carruagem — visitantes da porta

Dec 17, 2026 · Matheus, com o Claude

## Status deste documento

**Cinco visitantes novos** (card #192, 23/12): o homem de chapéu, a moça do capuz vermelho, a coveira, o velho de terno e o encapuzado. Os dois autores decidiram passar de quatro visitantes (card #191) e aprovaram as cinco fichas, com as regras que elas mudam, em 23/12. As fichas são **Decidido**; os textos das falas ainda passam pelo card dos diálogos definitivos (#101), como os dos outros quatro. **A moça, a coveira e o velho já estão no jogo** (`visitor_courier.tres`, `visitor_gravedigger.tres` e `visitor_ticket_seller.tres`), com porta, banco e fogueira; o homem de chapéu e o encapuzado, não. Os retratos do homem de chapéu, da moça, da coveira e do velho estão aprovados; o do encapuzado precisa ser refeito. Onde este documento diz "os quatro", fala dos quatro primeiros.

O que é dos quatro primeiros é **Proposta** (card #47), à espera do Leonardo, menos o trecho **Decidido** sobre o olho da boneca, na ficha da mãe. A ideia da mãe com a boneca é do Matheus; o acendedor, a noiva e o menino são do Claude, aprovados pelo Matheus na conversa.

Os quatro seguem a regra da abertura decidida em `docs/brainstorm.md` ("O lado individual de cada visitante"), que está no código desde o card #79. Cada visitante é um `.tres` em `content/regions/feira/`, com as perguntas, o tom de cada uma (acolher é `welcome`, confrontar é `confront`, neutro é `neutral`) e a condição da abertura. Os textos estão em `i18n/`.

No card #79, o simulador mostrou que a paciência proposta não deixava todo impostor mostrar N sinais na porta. O Matheus decidiu baixar a lanterna e o relâmpago para 1 de paciência, como as outras ações, e subir o acendedor de 3 para 4. Descartado: subir a paciência de todos (mãe e acendedor iriam a 7, invertendo o temperamento).

A condição é conferida sobre o encontro atual, a cada ação: se a postura se quebra (a lanterna erguida depois de acolher a mãe), a pergunta destravada sai da conversa. Quando o visitante volta a bater, num encontro novo, tudo recomeça.

**Decidido pelo Leonardo no card #94:** segurar a porta arma uma cena que depende da personalidade, igual no humano e no impostor. O acendedor força a porta, e o jogador precisa vencer a disputa apertando rápido; se perder, ele entra. A mãe fica triste e se cala ("shh"), a noiva faz drama e culpa o jogador pelo que nem aconteceu, e o menino chora e corre. A reação é o campo `held_reaction` de cada `.tres`. A fala de cada um, na linha "Segurado" das fichas, é **Proposta** do Claude.

Cada visitante funciona como humano e como impostor, porque a natureza é sorteada a cada run. O roteiro abaixo é o da pessoa; o impostor o imita com as distorções da tabela de sinais do brainstorm. Cada um tem **uma mania só**, porque um humano mostra no máximo 1 sinal falso (`human_max_false_tells` em `content/defs/balance_def.gd`).

## O elenco em uma tabela

| Visitante | Paciência | Ponto sensível | Abertura | Mania (sinal falso) |
| --- | --- | --- | --- | --- |
| A mãe | 4 | Erguer a lanterna | Acolher, sem lanterna | Prende a respiração (`tell.no_breath`) |
| O acendedor | 4 | Esperar | Confrontar e encarar pela fresta | Pisca demais (`tell.blink_rhythm`) |
| A noiva | 5 | Abrir a fresta | Esperar calado, sem fresta | Repete frases (`tell.distorted_speech`) |
| O menino da máscara | 3 | Olhar pelo periscópio | Acolher, sem examinar | A voz falha (`tell.pitch_slips`) |
| O homem de chapéu (**novo**) | 5 | Erguer a lanterna | Confrontar, sem lanterna | Cochila de pé, de olhos parados (`tell.still_eyes`, sinal novo) |
| A moça do capuz (**nova**) | 4 | Abrir a fresta | Acolher, sem fresta | Sabe o que não devia, porque leu nas cartas (`tell.distorted_speech`) |
| A coveira (**nova**) | 5 | Olhar pelo periscópio | Acolher, sem periscópio | Prende a respiração, por ofício (`tell.no_breath`) |
| O velho de terno (**novo**) | 4 | Perguntar | Acolher, sem confrontar | A história muda (`tell.story_changes`, sinal novo) |
| O encapuzado (**novo**) | 4 | Erguer a lanterna | Esperar calado, sem lanterna | A chuva não molha a capa encerada (`tell.rain_does_not_wet`) |

Os quatro pontos sensíveis são ações diferentes, e as quatro manias imitam sinais diferentes. Assim, nenhuma ação vira a resposta certa para todo mundo.

Isso vale para os quatro primeiros. Com os cinco novos, pontos sensíveis e manias se repetem, porque só há cinco ações na porta. É de propósito: quem decora "lanterna é a mãe" erra com o homem de chapéu. A moça divide o sinal da noiva, mas por outro caminho: uma repete, a outra sabe demais.

## Como ler cada ficha

- **Segredo:** a verdade que só os autores sabem. O jogo nunca a explica; ela orienta as falas e as pistas.
- **Perguntas:** as opções da conversa com o visitante, com o tom escondido de cada uma. A pergunta destravada aparece entre as outras quando a condição da abertura é cumprida, sem nenhum indicativo. Desde 18/12 a conversa é uma árvore de falas e opções (`docs/brainstorm.md`, "O diálogo com os visitantes"). As perguntas abaixo estão espalhadas por ela, cada uma no ramo que faz sentido, e a árvore inteira, escrita pelo Claude no card #89 como Proposta, está em "A conversa na porta", depois das fichas.
- **Rumores:** o que quem está no fogo do refúgio conta sobre ele (`docs/brainstorm.md`, "Rumores do refúgio"). Cada um diz de quem fala, porque na tela só aparece o nome de quem conta, e porque um nome só na versão verdadeira denunciaria a mentira. Quem conta o quê vai pela volta ao refúgio; os temas próprios de cada um, em "Se entra", ainda não estão no jogo.
- **Impostor:** só distorções que já estão na tabela de sinais. As fichas novas do card #192 trazem dois sinais novos, marcados com ⚠️.
- **Erro com atraso:** como o impostor que entrou se revela no refúgio. Desde o card #50, a tela que fecha a run conta essa cena em uma frase (`docs/brainstorm.md`, "A última noite"); montá-la em 3D no acampamento fica para depois.

---

## A mãe

**Como é chamada:** "a mãe dele", por ela mesma. Os outros a chamam de "a mulher da boneca". Id: `visitor.mother`.

**Segredo:** o filho morreu depois do pulso. Como o mundo não deixa as coisas terminarem, o que sobrou dele ficou na boneca, que era dele (objetos pessoais carregam vestígios, `docs/lore.md`). O vestígio da mãe é proteger a cria, e ele continua cumprindo essa função, agora sobre a boneca. É também o vínculo que a mantém sendo alguém: sem a boneca, ela começa a se apagar. A boneca não se mexe nem faz nada sozinha. O horror é o jeito como a mãe a trata.

**Temperamento:** paciência 4; a espera gasta um ponto a cada 45 s (**Proposta**, card #91). Quando acaba, as batidas apressam e a voz sobe, mas ela logo se cala ("shh") para não acordar o filho. A humana vai embora procurar outra porta; a impostora força a porta.

**Ponto sensível:** erguer a lanterna. A luz cai no rosto do filho. "Apaga isso. Vai acordar ele."

**Mania:** prende a respiração quando escuta, para ouvir se o filho ainda respira. Imita o sinal "não respira" e sai do shader de respiração, sem arte nova.

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Por favor. Ele está com frio." / "Só até a chuva passar." |
| Impaciência | "Ele não aguenta muito tempo aí fora." |
| Lanterna (ponto sensível) | "Apaga isso. Vai acordar ele." |
| Desistência (humana) | "Tem outras portas. Alguma vai abrir." |
| Segurada (fica triste) | "Shh, shh. Ninguém quer a gente aqui." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Só a mãe dele." |
| "Ele está bem?" | acolher | "Está com frio. Só isso." |
| "Por que está sozinha?" | confrontar | "Não estou sozinha." (recuo forte) |
| *Destravada:* "Como ele se chama?" | — | "Às vezes esqueço o nome dele. Ele não se importa." |

**Condição da abertura:** acolher (perguntar "Ele está bem?", ou, na conversa do card #89, dizer "Calma. Estou ouvindo.") e não erguer a lanterna. O que conta é o tom acolher no encontro, não a pergunta.

**Impostor:**
- não prende a respiração (não copia a mania);
- responde ao que não foi perguntado: "Ele não morde.";
- sabe o seu nome: "Abre, [nome]. Ele quer te ver.";
- repete "Ele está com frio." palavra por palavra.

A boneca e o "meu filho" não são sinal de nada. Quem recusa a mãe por ela ser estranha recusa uma humana.

**Na fogueira** (**Proposta**, card #135): no molde das do acendedor. Uma fala de cada vez, nesta ordem, iguais para a humana e a impostora, sem contar sinal nem rumor.

| Fala | O que ela puxa |
| --- | --- |
| "Fala baixo. Ele pegou no sono." | Ela trata a boneca como o filho dormindo |
| "Ele gosta do fogo. Mas não muito perto." | A porcelana trincada, que ela protege |
| "Pode dormir. Esta noite eu olho a porta." | Ela vigia a porta do refúgio |
| "Não, no colo de mais ninguém. Ele estranha." | Sem a boneca, ela começa a se apagar |
| "Ele tinha outro casaquinho. Ficou pra trás." | O segredo: o que havia antes do pulso |

**Se entra:** vigia a porta do refúgio à noite, porque o vestígio de proteger continua funcionando. Os rumores dela são sobre quem não dorme: "O homem de chapéu não fecha os olhos quando deita."

**Se fica de fora:** numa parada depois, uma figura de costas se afasta com os braços curvados na frente do corpo. Ou, mais adiante, a boneca aparece sozinha no chão de uma parada e pode ser pescada com o gancho, como pista. Na versão completa, a boneca também serve de comida para a carruagem, e isso vira uma escolha pesada.

**Erro com atraso:** de manhã, a boneca está sentada sozinha perto da porta do refúgio, virada para dentro, e a mulher não está mais lá.

**Rumores sobre ela:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "A mulher da boneca prende o fôlego quando escuta. Desde que ele parou de chorar." | Verdade (a mania) |
| Humano | "Não aponta luz pra mulher da boneca. Ela vai embora." | Verdade (o ponto sensível; é a dica da abertura) |
| Impostor | "A mulher da boneca respira normal. Se não respirar, não abre." | Mentira sobre a mania, para levar o jogador a recusar a humana |

**Voz:** sussurrada, baixa e lenta (card #149).

**Decidido (17/12, Matheus):** o olho de vidro da boneca não brilha com a lanterna. A máscara de olhos do retrato cobre só os olhos da mãe. Um brilho na boneca fica guardado para um possível twist futuro.

---

## O acendedor de lampiões

**Como é chamado:** "o acendedor", por ele mesmo. Os outros o chamam de "o velho dos lampiões". Id: `visitor.lamplighter`.

**Segredo:** antes do pulso, ele acendia os lampiões de uma estrada. Hoje os lampiões dessa estrada nunca apagam e nunca gastam óleo, como as chamas que não consomem o combustível (`docs/lore.md`, "O mundo depois da transformação"). Ele os acende assim mesmo, toda noite, e pede óleo porque acha que precisa. É o vestígio de uma função, e é dos que mais resistem, porque ele nunca deixou de cumpri-la. A pista aponta para um fato que a lore já decidiu; não abre mistério novo.

**Temperamento:** paciência 4, apressado; a espera gasta um ponto a cada 45 s (**Proposta**, card #91; a paciência era 3: o simulador mostrou que, com o relâmpago dobrado, o impostor forçava a porta antes de mostrar N sinais; decidido pelo Matheus no card #79). A estrada escurece sem ele. Quando acaba, as batidas ficam duras e secas. O humano vai embora atrás de óleo em outro lugar; o impostor força a porta.

De propósito, ele bate com a mão, não com a vara. Uma batida no alto da porta imitaria o sinal "batida errada" e seria um segundo sinal falso.

**Ponto sensível:** esperar (era esperar o relâmpago, até o relâmpago virar clima no card #90). Ficar parado no escuro é o que ele não suporta. "Não me deixa no escuro esperando."

**Mania:** pisca demais. São anos olhando para a chama. Imita o sinal "pisca demais".

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Óleo. Só preciso de óleo." / "A estrada escurece sem mim." |
| Impaciência | "Está escurecendo." |
| Esperar (ponto sensível) | "Não me deixa no escuro esperando." |
| Desistência (humano) | "Eu acho óleo em outro lugar." |
| Segurado (força a porta) | "Solta essa porta. A estrada não espera." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Acendo os lampiões da estrada." |
| "Está ferido?" | acolher | "Não. Tenho pressa." (recuo leve: pena o irrita) |
| "O que você quer, de verdade?" | confrontar | "Óleo. E um teto até clarear." |
| *Destravada:* "Quantos lampiões você ainda acende?" | — | "Todos da estrada. Eles nunca apagam. Eu acendo assim mesmo." |

**Condição da abertura:** perguntar "O que você quer, de verdade?" e abrir a fresta, encarando quem bate. Ele respeita quem fala direto e olha nos olhos.

**Impostor:**
- não pisca demais (não copia a mania);
- repete "A estrada escurece sem mim.";
- responde ao que não foi perguntado: "Não vou acender nada aí dentro.";
- o tom escorrega no meio da frase.

**Na fogueira** (**Proposta**, card #133): sentado num tronco, depois de recrutado. Fala uma de cada vez, nesta ordem, e recomeça. São as mesmas para o humano e o impostor, e nenhuma conta um sinal nem um rumor. O rumor sobre outro visitante é uma fala à parte, que vem antes destas a cada volta ao refúgio (card #130).

| Fala | O que ela puxa |
| --- | --- |
| "Teto eu não vi. Mas tem fogo. Serve." | O teto que ele pediu na porta |
| "Os lampiões daqui agora são comigo. Ninguém mais mexe." | Ele cuida das luzes do refúgio |
| "A estrada está escura. Daqui dá pra ver." | A estrada que escurece sem ele |
| "Uma noite eu deixo um sem acender. Só pra ver. Não. Melhor não." | O segredo: os lampiões da estrada nunca apagam |
| "Senta. Mas não demora. Daqui a pouco é hora de acender." | A pressa, e a função que ele não larga |

**Se entra:** traz uma lata de óleo pela metade, que entra no refúgio como suprimento. Ele cuida das luzes do refúgio. Os rumores dele são sobre quem anda de noite pelas estradas.

**Se fica de fora:** numa estrada depois, uma luzinha avança sozinha ao longe, à altura de uma vara. Não pede retrato: é um ponto de luz no palco.

**Erro com atraso:** de manhã, todas as luzes do refúgio estão apagadas, e a lata de óleo está cheia. O impostor copiou o gesto, não a função.

**Rumores sobre ele:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "O velho dos lampiões pisca sem parar. Anos olhando pra chama." | Verdade (a mania) |
| Humano | "Não faz o velho dos lampiões esperar no escuro." | Verdade (o ponto sensível) |
| Impostor | "O velho dos lampiões nunca pisca. Fica de olho aberto o tempo todo." | Mentira sobre a mania |

**Voz:** sussurrada, grave e lenta (card #149).

---

## A noiva

**Como é chamada:** "a noiva", por ela mesma. Os outros a chamam de "a noiva da estrada". Id: `visitor.bride`.

**Segredo:** o noivo saiu pela estrada antes da cerimônia e morreu nela. A cerimônia nunca terminou, e o mundo a reteve, como fez com as cerimônias que as comunidades mantinham funcionando (`docs/lore.md`). Ela espera um homem que nunca vai chegar e já não lembra o rosto dele. O noivo não é nenhum outro personagem; o fio fica livre para os autores.

**Temperamento:** paciência 5, a mais paciente; a espera gasta um ponto a cada 60 s, o ritmo mais lento (**Proposta**, card #91). Esperar é o que ela faz. Quando acaba, a humana para de bater e vai esperar na estrada; a impostora força a porta.

**Ponto sensível:** abrir a fresta. "Não olha. Dá azar ver a noiva antes." A superstição existe nas duas línguas, então traduz.

**Mania:** repete frases, sobretudo "Ele já vem.". Imita o sinal "fala distorcida".

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "É você?" / "Não. Ainda não." |
| Impaciência | "Ele já vem. Ele já vem." |
| Fresta (ponto sensível) | "Não olha. Dá azar ver a noiva antes." |
| Desistência (humana) | "Eu espero na estrada, então." |
| Segurada (culpa você) | "Foi você que mandou ele embora." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "A noiva. Hoje é o dia." |
| "Precisa de ajuda?" | acolher | "Só de um lugar pra esperar." |
| "Ele não vem, não é?" | confrontar | "Ele já vem." (recuo forte) |
| *Destravada:* "Quem você está esperando?" | — | "Ele disse que vinha antes de escurecer. Já escureceu tantas vezes." |

**Condição da abertura:** esperar calado antes de qualquer pergunta e não abrir a fresta (era esperar o relâmpago, até o card #90). É o silêncio do brainstorm: quem espera com ela, sem olhar. Desde o card #89, "pergunta" é uma opção da conversa que custa paciência, e o "…" é o esperar. A abertura fica só na saudação, então só o "…" a destrava: qualquer outra opção leva a outra fala.

**Impostor:**
- não repete "Ele já vem." (não copia a mania);
- sabe o seu nome, e o põe no lugar do noivo: "É você, [nome].";
- responde ao que não foi perguntado: "Ele não vai se importar.";
- o tom escorrega no meio da frase.

**Na fogueira** (**Proposta**, card #135): no molde das do acendedor. Uma fala de cada vez, nesta ordem, iguais para a humana e a impostora, sem contar sinal nem rumor.

| Fala | O que ela puxa |
| --- | --- |
| "Daqui dá pra ver a estrada. Vou ficar deste lado." | Ela fica olhando a estrada |
| "As flores secaram. Não troquei. São as que ele conhece." | O buquê, e a espera longa |
| "Hoje é o dia. Ontem também era." | A cerimônia que nunca terminou |
| "Lembro do que ele disse. Do rosto, não." | O segredo: ela já não lembra o rosto dele |
| "Deixa este lugar vazio. Do meu lado. Só por hoje." | O lugar do noivo |

**Se entra:** fica na janela do refúgio, olhando a estrada. Os rumores dela são sobre quem ela viu passar: "Vi um menino de máscara na estrada. A voz dele falha."

**Se fica de fora:** numa parada depois, uma figura de véu parada à beira da estrada, de costas, olhando para longe.

**Erro com atraso:** de manhã, o véu está pendurado na janela do refúgio, e ela não está mais lá.

**Rumores sobre ela:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "A noiva repete as coisas. É só ela." | Verdade (a mania) |
| Humano | "Não abre a fresta pra noiva. Ela some." | Verdade (o ponto sensível) |
| Impostor | "A noiva nunca repete nada. Se repetir, não é ela." | Mentira sobre a mania |

**Voz:** sussurrada e lenta, mais aguda que a da mãe (card #149).

---

## O menino da máscara

**Como é chamado:** ele não diz o nome ("Ninguém. Estou no papel."). Os outros o chamam de "o menino do teatro". Id: `visitor.masked_boy`.

**Segredo:** o pai era ator no teatro de máscaras da Feira (a parada do teatro já tem arte em `arte/cenarios/feira/`). Antes de cada espetáculo, o pai dizia: "Não tira a máscara até o pano descer." O pai morreu, e o espetáculo nunca terminou. O menino continua no papel, cumprindo a última instrução. Isso não afirma nada sobre a Feira além de que ela teve um teatro com atores, o que a arte já mostra.

**Temperamento:** paciência 3; a espera gasta um ponto a cada 30 s, o ritmo mais rápido (**Proposta**, card #91). Criança não espera. Quando acaba, as batidas ficam rápidas e a voz falha mais. O humano corre de volta para a Feira; o impostor força a porta.

**Ponto sensível:** olhar pelo periscópio. "Para de me olhar de cima."

**Mania:** a voz falha, porque ele tem 13 anos e a voz está mudando. Imita o sinal "tom que escorrega".

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Ei. Tem lugar aí dentro?" / "Sou pequeno. Não ocupo nada." |
| Impaciência | "Rápido. Antes que me vejam." |
| Periscópio (ponto sensível) | "Para de me olhar de cima." |
| Desistência (humano) | "Tá bom. Eu volto pro palco." |
| Segurado (chora e corre) | "Tudo bem. Eu nem queria entrar." |

"Não ocupo nada" encosta no porão, onde sobrevivente ocupa espaço de carga.

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Ninguém. Estou no papel." |
| "Cadê seu pai?" | acolher | "Atrás do pano. Ele disse pra esperar." |
| "Tira essa máscara." | confrontar | "Não pode." (recuo forte) |
| *Destravada:* "Até quando você usa a máscara?" | — | "Até o pano descer. O pano nunca desce." |

**Condição da abertura:** perguntar "Cadê seu pai?" sem olhar pelo periscópio nem erguer a lanterna. Ele se abre com quem fala com ele sem examiná-lo.

**Impostor:**
- a voz não falha (não copia a mania);
- sabe o seu nome: "[nome], me deixa entrar.";
- responde ao que não foi perguntado: "A máscara não sai.";
- repete "Sou pequeno. Não ocupo nada."

**Na fogueira** (**Proposta**, card #148): no molde das do acendedor. Uma fala de cada vez, nesta ordem, iguais para o humano e o impostor, sem contar sinal nem rumor.

| Fala | O que ela puxa |
| --- | --- |
| "Aqui não tem pano. Então ainda não pode acabar." | O segredo: o espetáculo que nunca terminou |
| "Não precisa chegar pra lá. Eu caibo em qualquer canto." | O menino que pede pouco para não ser mandado embora |
| "Perto do fogo a máscara esquenta. Eu aguento." | A máscara que ele não tira |
| "Meu pai sabia todas as falas. Eu só sei a minha." | O pai ator, e o papel que sobrou para ele |
| "Se ele perguntar, eu não saí do lugar." | A última instrução do pai: esperar |

**Se entra:** ouve tudo atrás das portas. Os rumores dele são o que escutou dos outros.

**Se fica de fora:** na parada do teatro da Feira, uma figura pequena e parada no palco, ao longe, com a máscara virada para a carruagem. A máscara é um objeto, então se mantém igual entre imagens mais fácil que um rosto.

**Erro com atraso:** de manhã, a máscara está no chão do refúgio, virada para cima, sorrindo. O menino não está mais lá.

**Rumores sobre ele:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "O menino do teatro está mudando de voz. Falha toda hora." | Verdade (a mania) |
| Humano | "Não olha de cima pro menino do teatro. Ele foge." | Verdade (o ponto sensível) |
| Impostor | "A voz do menino do teatro é firme. Se falhar, não abre." | Mentira sobre a mania |

**Voz:** sussurrada, mais aguda e entrecortada; as quebras de tom ficam para depois do playtest (card #149).

---

## O homem de chapéu

**Como é chamado:** "o cocheiro", por ele mesmo. Os outros o chamam de "o homem de chapéu". Id: `visitor.coachman`.

**Segredo:** ele conduzia a diligência da linha da Feira, com doze passageiros. Na última viagem, parou na estrada para descansar e dormiu nas rédeas. Os passageiros desceram para esticar as pernas. Ele acordou com palmas atrás da carruagem, teve medo e tocou os cavalos sem olhar. Só contou os lugares quando clareou: doze, todos vazios. Desde então não dorme, e conta todo mundo que encontra. É o vestígio de uma função, levar gente até o fim da viagem, numa viagem que nunca terminou (`docs/lore.md`). As palmas são as do Apresentador (`docs/run.md`, seção 4). A ficha não diz o que ele é nem o que houve com os doze.

**Temperamento:** paciência 5; a espera gasta um ponto a cada 60 s. Ele fala devagar e aguenta esperar, como quem passou a vida na boleia. Quando acaba, as batidas ficam espaçadas e pesadas. O humano segue a pé; o impostor força a porta.

**Ponto sensível:** erguer a lanterna. Os olhos dele ardem de sono. "Tira essa luz. Meus olhos já ardem."

**Mania:** cochila de pé. Os olhos ficam abertos e parados, sem piscar, por uns 10 s. De repente se fecham por 2 ou 3 s, e ele acorda num susto: "Falta um." Imita um **sinal novo do impostor: os olhos parados**, que nunca piscam.

- **O que isso faz na porta:** nos primeiros segundos, ele parece impostor. Quem tem paciência vê o cochilo, que o impostor não faz. A certeza existe, mas custa tempo, e o tempo é do Apresentador.
- **O que muda no jogo (⚠️ regra nova):** entra o sinal `tell.still_eyes`. Em 16/12 o sinal de piscar ficou só como "pisca demais"; a proposta é ter os dois, um para cada lado. Não pede arte, porque os olhos fechados já existem. Pede código no retrato e o simulador de novo.
- **A conferir na fresta:** se dá para notar olhos parados em 10 s a 480×270.

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Boa noite. Quantos vão aí dentro?" / "Só estou contando." |
| Impaciência | "Falta um. Sempre falta um." |
| Lanterna (ponto sensível) | "Tira essa luz. Meus olhos já ardem." |
| Desistência (humano) | "Eu sigo a pé. Conheço a estrada." |
| Segurado (força a porta) | "Cocheiro não viaja do lado de fora." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Conduzia a diligência. Linha da Feira." |
| "Quer descansar?" | acolher | "Não. Da última vez que descansei, custou caro." |
| "Quem você deixou pra trás?" | confrontar | "Agora eu conto. Conto todo mundo." |
| *Destravada:* "Quantos desceram com você?" | — | "Doze lugares. Cheguei com os doze vazios." |

**Condição da abertura:** perguntar "Quem você deixou pra trás?" e não erguer a lanterna. Ele carrega culpa e só fala com quem a nomeia, sem pôr luz na cara dele.

**Impostor:**
- os olhos ficam parados e nunca se fecham (copia o olhar, não o sono);
- repete "Só estou contando.";
- sabe o seu nome, e o põe na conta: "Falta você, [nome].";
- responde ao que não foi perguntado: "Os cavalos estão bem."

**Na fogueira:** no molde das do acendedor, iguais para o humano e o impostor, sem contar sinal nem rumor.

| Fala | O que ela puxa |
| --- | --- |
| "Já contei quem está aqui. Daqui a pouco conto de novo." | A conta que ele não larga |
| "Se alguém for sair de noite, me avisa primeiro." | Os que desceram sem avisar |
| "Esta corda era das malas. Ainda aguenta peso." | A corda na cintura, e o ofício |
| "Tinha um que cantava. Parou depois da curva. Achei que tinha dormido." | O segredo: ele não olhou |
| "Doze lugares. Eu ainda deixo a porta aberta um pouco mais." | A viagem que não terminou |

**Se entra (ofício):** conserta o gancho com a corda que traz na cintura. É um dos serviços que a troca da fogueira já previa. Os rumores dele são sobre quem ele viu subir e descer. Quando quem viaja dentro puder vigiar a estrada (`docs/run.md`, seção 4), ele é o candidato natural: não dorme.

**Se fica de fora:** numa estrada depois, uma figura alta de cartola caminha no mesmo sentido da carruagem, de costas. Ela não acena.

**Erro com atraso:** de manhã, o chapéu está no banco da carruagem, no lugar de quem falta. O homem não está mais lá.

**Rumores sobre ele:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "O homem de chapéu dorme de pé, de olho aberto. Espera, que ele cochila." | Verdade (a mania) |
| Humano | "Não põe luz na cara do homem de chapéu. Ele perde a paciência." | Verdade (o ponto sensível) |
| Impostor | "O homem de chapéu nunca cochila. Se fechar os olhos, não abre." | Mentira sobre a mania |

O tema da mãe, "O homem de chapéu não fecha os olhos quando deita.", já falava dele, sem ninguém ter planejado.

**Voz:** sussurrada, grave e arrastada, mais lenta que a do acendedor.

---

## A moça do capuz

**Como é chamada:** "só a das cartas", por ela mesma. Os outros a chamam de "a moça do capuz vermelho". Id: `visitor.courier`.

**Segredo:** ela entregava cartas entre as vilas e continua entregando, embora as casas não existam mais. É o vestígio de uma função, como as rotas que as comunidades mantinham (`docs/lore.md`). Quando começou a esquecer partes da vida, escreveu uma carta para si mesma, com o próprio nome no envelope, contando quem era. Depois esqueceu o nome. A carta está no fundo da bolsa, e ela a mostra em toda porta, procurando a dona. É o destino da perda da lore: o nome sobrou, e quem o reconheceria não.

**Temperamento:** paciência 4; a espera gasta um ponto a cada 45 s. Ela é educada e cansada. Quando acaba, bate duas vezes, curtas, como quem já vai para a próxima casa. A humana vai embora; a impostora força a porta.

**Ponto sensível:** abrir a fresta. Ela acha que alguém vai pôr a mão na bolsa. "Não mexe na bolsa. Carta é só de quem recebe."

**Mania:** sabe o que não devia. Ela passou por todas as portas e lê o que está escrito por fora dos envelopes. "Aqui diz: pra quem conduz a carruagem." Imita o lado mais assustador da "fala distorcida": saber algo de você que ninguém contou.

- **O que separa as duas:** a humana sempre diz de onde tirou ("Está escrito aqui."). A impostora sabe e não explica.
- **O que isso faz na porta:** o sinal que mais assusta no jogo ganha uma explicação inocente. O jogador precisa ouvir *como* ela sabe, não só que ela sabe.
- **O que muda no jogo (⚠️ regra nova, feita em 23/12):** a conversa é igual para humano e impostor, menos nesta fala, que muda com a natureza. É texto, então funciona para quem joga sem som e não espera os sinais de voz do card #190.
- **Não é prova certa:** a impostora só escorrega quando a "fala distorcida" saiu no sorteio de sinais dela. Se não saiu, ela copia a fala da humana inteira. Ouvir "Está escrito aqui" não inocenta ninguém, senão uma pergunta só resolveria a moça em toda run. Pelo mesmo motivo, a pergunta "Pra quem é essa?" custa 1 de paciência, e não é livre.
- **O que ainda não está no jogo:** saber o seu nome, responder ao que não foi perguntado, o rumor a mais por volta e a figura na parada.

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Carta. Não sei se é aqui." / "O endereço apagou." |
| A mania (humana) | "Aqui diz: pra quem conduz a carruagem. Está escrito aqui." |
| A mania (impostora) | "É pra quem conduz a carruagem. É pra você." |
| Impaciência | "Ainda tem muita casa hoje." |
| Fresta (ponto sensível) | "Não mexe na bolsa. Carta é só de quem recebe." |
| Desistência (humana) | "Tento na próxima casa." |
| Segurada (culpa você) | "Então ela fica sem entregar. Por sua causa." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Eu? Só entrego as cartas." |
| "Quer parar um pouco?" | acolher | "Quando a bolsa esvaziar." |
| "Não tem mais ninguém pra receber." | confrontar | "Tem nome no envelope. Então tem alguém." (recuo forte) |
| *Destravada:* "Tem uma que você nunca entrega?" | — | "Uma. No fundo da bolsa. Ninguém conhece essa moça." |

**Condição da abertura:** perguntar "Quer parar um pouco?" e não abrir a fresta. Ela só fala da carta com quem se importa com ela, e não com a bolsa.

**Impostora:**
- sabe coisas de você e nunca diz onde leu (copia o saber, não a carta);
- sabe o seu nome: "Esta é sua, [nome].";
- responde ao que não foi perguntado: "Eu não li nenhuma.";
- repete "Carta. Não sei se é aqui."

**Na fogueira:** no molde das do acendedor, iguais para a humana e a impostora, sem contar sinal nem rumor.

| Fala | O que ela puxa |
| --- | --- |
| "Separo por rua. As ruas acabaram, mas ajuda." | A função que continua |
| "Mais longe do fogo, por favor. Papel pega fácil." | O cuidado com a bolsa |
| "Esta aqui cheira a pão. Deve ser do padeiro." | As vidas que ela carrega |
| "Se alguém lembrar de um nome, qualquer nome, me diz." | A dona que ela procura |
| "Tem uma letra que eu conheço. Não sei de onde." | O segredo: a letra é dela |

**Se entra (ofício):** traz um rumor a mais por volta ao refúgio, porque passou por todas as portas. É um dos serviços que a troca da fogueira já previa. Se for impostora, o rumor a mais pode mentir sobre uma mania, como qualquer outro.

**Se fica de fora:** numa parada depois, uma figura de capuz vermelho, de costas, bate numa porta que não tem casa atrás.

**Erro com atraso:** de manhã, a bolsa está aberta perto do fogo, e todos os envelopes estão em branco. A impostora copiou o gesto, não as cartas.

**Rumores sobre ela:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "A moça do capuz sabe coisa demais. Lê tudo nos envelopes." | Verdade (a mania) |
| Humano | "Não abre a fresta pra moça do capuz. Ela agarra a bolsa e vai." | Verdade (o ponto sensível) |
| Impostor | "A moça do capuz não sabe nada de ninguém. Se souber, não abre." | Mentira sobre a mania |

**Voz:** sussurrada, média e cansada, entre a da mãe e a da noiva.

---

## A coveira

**Como é chamada:** "a coveira", por ela mesma e pelos outros. Id: `visitor.gravedigger`.

**Segredo:** ela enterrou a vila inteira, um por um. A última cova que abriu é a dela, e continua aberta, porque não sobrou quem a feche. É o vestígio de uma função num mundo que esqueceu como terminar (`docs/lore.md`): ela termina os outros e não consegue terminar.

**Temperamento:** paciência 5; a espera gasta um ponto a cada 60 s. Seca, prática, sem pressa. Quando acaba, a batida vem de baixo, no pé da porta: é a pá. A humana vai embora; a impostora força a porta.

**Ponto sensível:** olhar pelo periscópio. "Não me olha de cima. De cima se olha cova."

**Mania:** prende a respiração perto de gente, hábito de quem trabalhou perto de corpo. Imita "não respira", como a mãe. Ela solta o ar quando a conversa muda para os vivos.

**A acusação (⚠️ regra nova):** se há alguém no banco da carruagem, ela olha e diz: "Esse aí eu já enterrei."

- **O que ela diz depois é o que vale.** Perguntada "Como você sabe?", ela descreve quem enterrou. A humana conta a **mania verdadeira** da pessoa; a impostora conta a mania errada, como nos rumores.
- **O jogador confere no banco.** "O que eu enterrei piscava sem parar." Se o acendedor ao seu lado não pisca demais, a suspeita é dele. Se pisca, talvez ela tenha enterrado só alguém parecido.
- **Ela nunca é prova.** A humana acusa quem reconhece, humano ou impostor. A impostora prefere acusar um humano, se houver.
- **Com o banco vazio,** ela não acusa ninguém.
- **Como ficou no jogo (24/12):** a impostora só erra a mania quando "a história não bate" saiu no sorteio de sinais dela. Se não saiu, ela conta a verdadeira, como a humana. Descartado: errar sempre, porque uma pergunta só resolveria a coveira em toda run. Com dois no banco, a escolha é sempre a mesma pessoa, sem sorteio.
- **A pá (card #198, Proposta):** aparece no retrato da porta, em pé ao lado dela no banco e fincada no chão na fogueira. No limite da paciência, a batida dela passa a ser a da pá, no pé da porta, na humana e na impostora. No cerco e na estrada, com ela de pé, a pá não aparece: ninguém a estaria segurando.
- **O que ainda não está no jogo:** o ofício, saber o seu nome, a fala do periscópio e a fileira de covas.

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Abre. Não vim buscar ninguém." |
| Acusação (alguém no banco) | "Esse aí eu já enterrei." |
| Impaciência | "O chão está mole hoje. Bom pra cavar." |
| Periscópio (ponto sensível) | "Não me olha de cima. De cima se olha cova." |
| Desistência (humana) | "Tudo bem. No fim, todo mundo me chama." |
| Segurada (força a porta) | "Já empurrei terra mais pesada." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Eu enterrava. Agora só cavo." |
| "Quem cuida de você?" | acolher | "Ninguém. Sobrei." |
| "Então por que não está enterrada?" | confrontar | "Falta quem jogue a terra." (recuo forte) |
| "Como você sabe?" (só com a acusação) | neutro | A mania da pessoa: verdadeira na humana, errada na impostora |
| *Destravada:* "Pra quem é a última cova?" | — | "Pra mim. Está aberta faz tempo." |

**Condição da abertura:** perguntar "Quem cuida de você?" e não usar o periscópio.

**Impostora:**
- respira normalmente (não copia a mania);
- erra a mania de quem acusa;
- sabe o seu nome: "A sua eu ainda não abri, [nome].";
- repete "Não vim buscar ninguém."

**Na fogueira:**

| Fala | O que ela puxa |
| --- | --- |
| "Dorme de lado. De costas parece que já foi." | O ofício que não larga |
| "Eu punha uma pedra com o nome. Depois faltou nome." | O mundo que esquece |
| "Terra boa tem cheiro. Esta não tem." | A Feira que não termina nada |
| "Se eu parar de falar, me sacode." | O medo dela |
| "Enterrei uma mulher duas vezes. Na segunda, ela agradeceu." | As cópias, sem explicar |

**Se entra (ofício):** desenterra um achado que o gancho não alcança, uma vez por expedição. Se for impostora, às vezes diz que não havia nada.

**Se fica de fora:** numa estrada depois, uma fileira de covas abertas. A última tem uma pá fincada ao lado. Se alguém da run se perdeu, uma das covas está fechada.

**Erro com atraso:** de manhã, há uma cova rasa ao lado da fogueira, do tamanho de quem falta. Está vazia.

**Rumores sobre ela:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "A coveira prende o ar perto da gente. Costume de quem enterra." | Verdade (a mania) |
| Humano | "Não espia a coveira de cima. Ela odeia." | Verdade (o ponto sensível) |
| Impostor | "A coveira respira alto. Se ficar quieta demais, não abre." | Mentira sobre a mania |

**Voz:** sussurrada, grave e seca, quase sem subir nem descer.

---

## O velho de terno

**Como é chamado:** ele se apresenta de um jeito diferente a cada vez. Os outros o chamam de "o velho de terno". Id: `visitor.ticket_seller`.

**Segredo:** era o bilheteiro da Feira. Na última noite, vendeu doze lugares numa diligência e disse a quem ficou na fila que vinha outra. Não vinha, e ele sabia. São os doze passageiros do homem de chapéu. Ele mente sobre quem foi por vergonha, não por maldade.

**Temperamento:** paciência 4; a espera gasta um ponto a cada 45 s. Educado, ofendido com facilidade. Quando acaba, bate com os nós dos dedos, cada vez mais formal. O humano pede desculpas e sai; o impostor força a porta.

**Ponto sensível:** perguntar. Cada pergunta paga custa o dobro, porque cada resposta é uma mentira a mais para sustentar. As opções livres continuam livres.

**Mania:** a história muda. Foi médico, depois professor, depois dono do teatro. Imita um **sinal novo do impostor: a história que não bate** (`tell.story_changes`).

- **O que separa os dois:** o humano mente sobre **uma coisa só**, quem ele foi. Pego na mentira, ele se cala ou admite. O impostor muda o que **não teria por que mudar**, como por onde veio ou quem estava com ele, e nega ter dito a versão anterior.
- **O que isso faz na porta:** mentir deixa de ser prova. O jogador precisa perguntar *por que* alguém mentiria sobre aquilo.
- **O que muda no jogo (⚠️ regra nova):** um sinal a mais, só de texto. Outros impostores também podem mostrá-lo, com uma fala trocada em cada conversa.
- **Como ficou no jogo (24/12):** o sinal entrou no sorteio de todo impostor, e cada visitante do jogo tem uma fala que muda (ver "A conversa de cada um"). A do velho é "Veio sozinho?", que custa 1 de paciência: livre, uma pergunta sem preço resolveria a porta. Só escorrega quem teve o sinal sorteado, então ouvir a resposta certa não inocenta ninguém.
- **O que ainda não está no jogo:** o ofício, saber o seu nome, a fala "Isso é um interrogatório?", a conversa com o homem de chapéu e o guichê aceso.

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Boa noite. Sou médico. Podem precisar de um." |
| Impaciência | "Não costumo esperar em portas." |
| Pergunta (ponto sensível) | "Isso é um interrogatório?" |
| Desistência (humano) | "Desculpe o incômodo. Vem outra logo atrás." |
| Segurado (fica triste) | "Eu entendo. Também já fechei uma porta." |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Médico de onde?" | neutro | "Da escola. Eu ensinava. Médico, sim." |
| "Não precisa me dizer quem foi." | acolher | "Obrigado. Ninguém nunca disse isso." |
| "Você está mentindo." | confrontar | "Estou velho. É diferente." (recuo forte) |
| *Destravada:* "O que você vendia?" | — | "Lugares. Vendi doze. Disse que vinha outra." |

**Condição da abertura:** dizer "Não precisa me dizer quem foi." e não confrontar. Só para de mentir quem não precisa mais.

**Impostor:**
- mantém a profissão, sem mudar nada nela (não copia a mania);
- muda o resto: "Vim pela ponte." e depois "Que ponte?";
- sabe o seu nome: "Reservei o seu lugar, [nome].";
- repete "Podem precisar de um."

**Na fogueira:**

| Fala | O que ela puxa |
| --- | --- |
| "Quando fui capitão, comia-se melhor." | A mentira que continua |
| "Alguém aqui pagou? Não, claro. Que pergunta." | A bilheteria |
| "O relógio parou às nove. Eu dou corda assim mesmo." | A última noite |
| "Uma fila é uma coisa horrível. Todos olham pra você." | Os que ficaram |
| "Aquele cocheiro me conhece? Ele olhou muito pra cá." | O homem de chapéu, com ele a bordo ou não. Entra quando ele entrar; até lá, "Já fui o último a sair de um lugar. Não recomendo." |

**Se os dois viajam juntos:** o homem de chapéu diz "Foi você que vendeu os lugares." Só entre humanos. Se um deles for impostor, a conversa não acontece, e a falta dela é uma pista para quem já conhece os dois.

**Se entra (ofício):** conhece a Feira por dentro. Numa volta ao refúgio, marca no mapa uma parada que ainda tem achado. O impostor marca uma parada vazia.

**Se fica de fora:** numa parada depois, um guichê aceso, com ele de costas dentro. Não há fila.

**Erro com atraso:** de manhã, há um bilhete no lugar de quem falta. Está picotado.

**Rumores sobre ele:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "O velho de terno já foi tudo na vida. Tem vergonha do que foi mesmo." | Verdade (a mania) |
| Humano | "Não enche o velho de terno de pergunta. Ele se ofende e vai." | Verdade (o ponto sensível) |
| Impostor | "O velho de terno é médico, sempre foi. Se disser outra coisa, não abre." | Mentira sobre a mania |

**Voz:** sussurrada, fina e educada, com pausas antes das mentiras.

---

## O encapuzado

**Como é chamado:** "ninguém", por ele mesmo. Os outros o chamam de "o encapuzado". Id: `visitor.hooded_one`.

**Segredo:** ele tem um rosto comum, e ninguém consegue guardá-lo. Quem olha esquece. É o destino da perda (`docs/lore.md`) visto por dentro: o último vínculo se foi, e ele está se apagando do lado de fora primeiro. Cobriu a cabeça para não ver mais ninguém o esquecer.

**A graça dele:** o rosto nunca aparece, nem para o humano nem para o impostor. **Você decide pelo que ouve.** É a pergunta do jogo sem a parte fácil.

**Temperamento:** paciência 4; a espera gasta um ponto a cada 60 s. Quieto. Quando acaba, ele para de bater e continua ali. O humano some sem som; o impostor força a porta.

**Ponto sensível:** erguer a lanterna. Ele vira o rosto. "Não. Você vai esquecer."

**Mania:** a chuva escorre pela capa encerada e não molha. Imita "a chuva não molha". Sem chuva, não mostra mania nenhuma.

**Os sinais dele (⚠️ regra nova):** os sinais dos olhos (piscar, brilhar, ficar parado) **não entram no sorteio** quando ele é impostor, porque ninguém os veria. Sobram a respiração, que mexe o pano no peito, a sombra no relâmpago, a fala, a história e a voz. O simulador precisa confirmar que ainda dá o mínimo de sinais. Ele fica bem mais justo depois que os sinais de voz soarem (card #190), e deve entrar no jogo depois deles.

**Falas:**

| Momento | Fala |
| --- | --- |
| Abertura | "Você não me conhece. Ninguém conhece." |
| Impaciência | "Ainda estou aqui. Sei que é difícil lembrar." |
| Lanterna (ponto sensível) | "Não. Você vai esquecer." |
| Desistência (humano) | (silêncio; quando você olha, não há ninguém) |
| Segurado (culpa você) | "Sem rosto é mais fácil, não é?" |

**Perguntas:**

| Pergunta | Tom | Resposta |
| --- | --- | --- |
| "Quem é você?" | neutro | "Eu dizia um nome. Ninguém guardava." |
| "Fica o tempo que quiser." | acolher | "Você fala como se eu fosse alguém." |
| "Tira o capuz." | confrontar | "Já tirei. Você não lembra." |
| *Destravada:* "Do que você se lembra?" | — | "De todos. É isso que é ruim." |

**Condição da abertura:** ficar calado e esperar, sem erguer a lanterna. Ele fala quando alguém fica.

**Impostor:**
- a chuva molha a capa (não copia a mania), mas outros sinais dele aparecem;
- sabe o seu nome, e isso é terrível nele: "Eu lembro de você, [nome].";
- responde ao que não foi perguntado: "Meu rosto está bem.";
- repete "Ninguém conhece."

**Na fogueira:**

| Fala | O que ela puxa |
| --- | --- |
| "Pode me perguntar o nome de novo. Todos perguntam." | Ninguém o guarda |
| "Contei as vozes. Hoje tem uma a mais." | O ouvido dele, sem dizer quem |
| "Você já me viu sem o capuz. Foi gentil." | A dúvida: viu mesmo? |
| "Eu sento longe do fogo. Aqui ninguém se assusta." | A solidão |
| "Se eu sumir, não vai doer. Essa é a parte boa." | O segredo |

**Se entra (ofício):** fica junto da porta e escuta. Uma vez por expedição, diz se quem bate respira, sem gastar a paciência do visitante. O impostor pode mentir.

**Se fica de fora:** nada aparece. Numa parada depois, o diário tem uma linha riscada que o jogador não escreveu: "Bateu alguém."

**Erro com atraso:** de manhã, a capa está dobrada no lugar de quem falta. Ninguém no refúgio lembra de quem era.

**Rumores sobre ele:**

| Quem conta | Rumor | Verdade |
| --- | --- | --- |
| Humano | "A capa do encapuzado é encerada. A chuva escorre e ele fica seco." | Verdade (a mania) |
| Humano | "Não põe luz no encapuzado. Ele vai embora." | Verdade (o ponto sensível) |
| Impostor | "O encapuzado vive encharcado. Se vier seco, não abre." | Mentira sobre a mania |

**Voz:** sussurrada, sem idade, mais baixa que todas as outras. O jogador precisa chegar perto da porta.

---

## A vigia da estrada (Proposta do card #162)

O que cada um diz quando o jogador pede que vigie a estrada. As falas são iguais para o humano e o impostor, e nenhuma conta como sinal: o que muda é a frequência com que a fala não bate com a estrada (`docs/run.md`, seção 4). A que diz que está perto é a única que sugere olhar.

| Quem | Aceita | Ninguém | Alguém | Perto |
| --- | --- | --- | --- | --- |
| A mãe | "Eu olho. Mas falo baixo, por causa dele." | "Ninguém. Pode ficar sossegado." | "Tem alguém lá atrás. Não acorda ele." | "Está perto. Shh. Olha você." |
| O acendedor | "No escuro eu enxergo mal. Mas olho." | "Tudo apagado lá atrás. Ninguém." | "Tem um vulto na estrada. Longe." | "O vulto está aqui atrás. Olha logo." |
| A noiva | "Olhar a estrada é o que eu faço." | "Não vem ninguém. Ainda não." | "Vem alguém. Não é ele." | "Está perto. Não é ele. Olha." |
| O menino da máscara | "Posso? Eu olho direitinho." | "Não tem ninguém lá atrás." | "Tem um moço vindo. Lá longe." | "Ele está bem aqui atrás. Olha!" |
| A moça do capuz | "Olho, sim. Estrada eu conheço." | "Ninguém na estrada. Nem carteiro." | "Tem gente na estrada. Vem a pé." | "Já dá pra ver o jeito de andar. Olha." |
| A coveira | "Olho. Já vigiei muita cova." | "Ninguém de pé lá atrás." | "Tem um de pé na estrada." | "Esse já está chegando. Olha." |
| O velho de terno | "Com prazer. Sempre tive boa vista." | "A estrada está vazia. Dou minha palavra." | "Há uma pessoa lá atrás. Uma só." | "Está muito perto. Faça o favor de olhar." |

**Continuidade:** cada fala se apoia no que a ficha já diz (o filho que dorme, o noivo que não vem, os lampiões, as cartas, as covas, a palavra do velho). Nenhum fio novo se abre, e ninguém diz quem é que vem atrás.

## Quem volta à porta (Proposta do card #196)

A primeira coisa que cada um diz quando bate de novo numa expedição seguinte, pelo que o jogador fez da outra vez. As falas são iguais para o humano e para quem sempre foi impostor. Quem foi copiado no meio do caminho não diz nenhuma: abre a conversa como se fosse a primeira vez, e essa falta é a pista (`docs/run.md`, seção 8).

| Quem | Lanterna erguida | Ficou de fora | Fingiu que não havia ninguém | Ganhou óleo ou um objeto |
| --- | --- | --- | --- | --- |
| A mãe | "Da outra vez você ergueu a luz no rosto dele. Hoje não." | "Da outra vez você não abriu. Ele ainda está com frio." | "Da outra vez eu bati baixo. Você ouviu e não respondeu." | "Da outra vez você me ajudou. Ele dormiu melhor." |
| O acendedor | "Da outra vez você ergueu essa lanterna. O pavio está torto." | "Da outra vez fiquei no escuro. Por sua causa." | "Da outra vez ninguém respondeu. Eu ouvi você aí dentro." | "Da outra vez você me ajudou. Já acabou." |
| A noiva | "Você já ergueu a luz pra mim. Não era ele." | "Já bati aqui. Fiquei na estrada." | "Já bati aqui. Ninguém veio. Eu esperei." | "Você já me ajudou. Eu guardei um pouco pra ele." |
| O menino da máscara | "Da outra vez você pôs a luz na minha máscara. Não faz de novo." | "É a mesma porta. Da outra vez eu fiquei de fora." | "Da outra vez você fingiu que não tinha ninguém." | "Você me ajudou da outra vez. Eu lembro." |
| A moça do capuz | "Já estive aqui. Você ergueu a luz e nem olhou a carta." | "Já estive aqui. A carta voltou comigo." | "Já estive aqui. Bati, e ninguém atendeu." | "Já estive aqui. Você me ajudou, e eu segui." |
| A coveira | "Você já me olhou com essa luz. Continuo de pé." | "Já bati aqui. Fiquei do lado de fora." | "Já bati aqui. Ninguém respondeu. Tinha gente." | "Já bati aqui. Você me ajudou. Durou pouco." |
| O velho de terno | "Já nos vimos. Você me pôs a luz no rosto, como a um ladrão." | "Já nos vimos. Você me deixou do lado de fora." | "Já estive nesta porta. Ninguém teve a gentileza de responder." | "Já nos vimos. Não esqueci a sua gentileza." |

Vale a expedição anterior em que a pessoa bateu, inteira. O presente vem primeiro, depois a lanterna: quem a viu erguida fala dela, tenha sido segurado ou ignorado. Quem conversou e foi deixado para trás na estrada diz que ficou de fora, e não que ninguém respondeu. Quem ganhou algo não volta copiado, porque não foi recusado, mas tem a sua fala: calado, pareceria uma cópia.

**Continuidade:** cada fala se apoia na ficha (o filho no colo, o pavio, o noivo, a máscara, a carta, a cortesia do velho, a cova). Nenhum fio novo se abre, e nenhuma fala diz que houve uma cópia. O homem de chapéu e o encapuzado ganham as suas quando entrarem no jogo.

### Um contra o outro (card #196, **Proposta**)

Quando dois batem juntos, cada um termina a saudação falando do que está ao lado: "Não abre pra quem está comigo.", e a mania dele. O humano diz a verdadeira, e o impostor que sabe que é um diz a de outro, a mesma regra dos rumores.

| Mania | O que se diz |
| --- | --- |
| Prende a respiração | "Prende o ar. Fica olhando." |
| Pisca demais | "Não para de piscar. Repara." |
| Fala distorcida | "Fala torto. Diz o que ninguém contou." |
| O tom escorrega | "A voz falha no meio da palavra." |
| A história não bate | "Cada hora conta uma vida diferente." |

## A conversa na porta (Proposta do card #89)

Toda a árvore é **Proposta** do Claude, à espera do Leonardo e do Matheus (card #101, os diálogos definitivos). A fonte é o `.tres` de cada visitante, com o texto em `i18n/`; este resumo é para ler a conversa de uma vez, e quem mudar o `.tres` atualiza o resumo. Cada fala abaixo mostra as opções que vêm depois dela; **[livre]** marca a opção que não custa paciência (não mostra sinal nem conta para a insistência), **[abertura]**, a que aparece quando a condição da ficha é cumprida, e o tom vai entre parênteses quando não é neutro. Toda fala com opções oferece também o "…" (esperar calado, que custa paciência e deixa a fala como está) e "Chega de conversa." (encerra, e o visitante segue esperando a resposta). Nenhuma fala distorce no impostor: os sinais vêm das ações, como antes.

**A mãe.** "Por favor. Ele está com frio. Só até a chuva passar."
- "Quem é você?" → "Só a mãe dele." → "Mãe de quem?" [livre] ("Dele. Está aqui comigo, no colo." → "Ele está bem?", "Como ele se chama?" [abertura]), "Ele está bem?", "Por que está sozinha?"
- "Ele está bem?" (acolher) → "Está com frio. Só isso." → "Como ele se chama?" [abertura], "Posso ver ele?" ("Não. A luz incomoda ele." → "Como ele se chama?" [abertura]), "Por que está sozinha?"
- "Por que está sozinha?" (confrontar) → "Não estou sozinha." (fim da conversa útil)
- "Calma. Estou ouvindo." [livre] (acolher) → "Fala baixo. Ele está dormindo." → "Ele está bem?", "Como ele se chama?" [abertura]
- A abertura: "Às vezes esqueço o nome dele. Ele não se importa." / "Ele não chora mais. Eu fico ouvindo, pra saber se ele respira."

**O acendedor.** "Óleo. Só preciso de óleo. A estrada escurece sem mim."
- "Quem é você?" → "Acendo os lampiões da estrada." → "Que estrada?" [livre] ("A que escurece se eu parar." → "O que você quer, de verdade?"), "O que você quer, de verdade?", "Está ferido?"
- "Está ferido?" (acolher) → "Não. Tenho pressa." → "O que você quer, de verdade?"
- "O que você quer, de verdade?" (confrontar) → "Óleo. E um teto até clarear." → "Quantos lampiões você ainda acende?" [abertura], "Não temos óleo pra dar." (confrontar; "Então só o teto. Até clarear.")
- A abertura: "Todos da estrada. Eles nunca apagam. Eu acendo assim mesmo." / "Alguém tem que acender."
- **Dar óleo** ("Toma. Leva um pouco do nosso óleo."), oferecido na saudação, depois de "Está ferido?", de "Que estrada?", de "O que você quer, de verdade?" e da abertura: gasta 3 de óleo, e ele vai embora dizendo "A estrada agradece.", humano ou impostor.

**A noiva.** "É você? Não. Ainda não."
- "Quem é você?" → "A noiva. Hoje é o dia." → "Casamento com quem?" [livre] ("Com ele. Ele foi buscar uma coisa na estrada." → "Ele não vem, não é?", "Precisa de ajuda?"), "Precisa de ajuda?", "Ele não vem, não é?"
- "Precisa de ajuda?" (acolher) → "Só de um lugar pra esperar." → "Pode esperar aí. Eu escuto." [livre] (acolher; "Ele vai gostar de você."), "Ele não vem, não é?"
- "Ele não vem, não é?" (confrontar) → "Ele já vem."
- "Quem você está esperando?" [abertura], só na saudação: depois de esperar calado, sem fresta e sem perguntar. "Ele disse que vinha antes de escurecer. Já escureceu tantas vezes." / "Não lembro mais o rosto dele. Vou lembrar quando ele chegar."

**O menino da máscara.** "Ei. Tem lugar aí dentro? Sou pequeno. Não ocupo nada."
- "Quem é você?" → "Ninguém. Estou no papel." → "Que papel?" [livre] ("O do menino que espera. É o único que eu sei." → "Cadê seu pai?", "Tira essa máscara."), "Cadê seu pai?", "Tira essa máscara."
- "Cadê seu pai?" (acolher) → "Atrás do pano. Ele disse pra esperar." → "Até quando você usa a máscara?" [abertura], "Tira essa máscara."
- "Tira essa máscara." (confrontar) → "Não pode."
- "Quantos anos você tem?" [livre] → "Treze. No palco, eu tenho a idade do papel." → "Quem é você?", "Cadê seu pai?"
- A abertura: "Até o pano descer. O pano nunca desce." / "Se eu tirar antes, estrago o espetáculo."

**A fala que muda quando a história não bate** (`tell.story_changes`, só no impostor que teve o sinal sorteado; texto inicial até o #101):

| Quem | Pergunta | Pessoa | Impostor com o sinal |
| --- | --- | --- | --- |
| A mãe | "Por que está sozinha?" | "Não estou sozinha." | "Estou. Sempre estive." |
| O acendedor | "O que você quer, de verdade?" | "Óleo. E um teto até clarear." | "Óleo? Nunca precisei de óleo." |
| A noiva | "Ele não vem, não é?" | "Ele já vem." | "Quem? Não espero ninguém." |
| O menino | "Tira essa máscara." | "Não pode." | "Que máscara?" |
| A moça | "Quer parar um pouco?" | "Quando a bolsa esvaziar." | "Já esvaziou. Faz tempo." |
| A coveira | "Quem é você?" | "Eu enterrava. Agora só cavo." | "Ninguém. Nunca peguei numa pá." |
| O velho | "Veio sozinho?" | "Sozinho. Pela ponte, como eu disse." | "Que ponte?" |

**As dos cinco novos** (card #192, texto inicial até o #101). As da moça, da coveira e do velho estão nos `.tres`; as do homem de chapéu e do encapuzado, por enquanto, só aqui.

**O homem de chapéu.** "Boa noite. Quantos vão aí dentro? Só estou contando."
- "Quem é você?" → "Conduzia a diligência. Linha da Feira." → "Cadê a diligência?" [livre] ("Ficou na estrada. Os cavalos não quiseram seguir." → "Quem você deixou pra trás?"), "Quer descansar?", "Quem você deixou pra trás?"
- "Quer descansar?" (acolher) → "Não. Da última vez que descansei, custou caro." → "Custou o quê?" [livre] ("Gente." → "Quem você deixou pra trás?"), "Quem você deixou pra trás?"
- "Quem você deixou pra trás?" (confrontar) → "Agora eu conto. Conto todo mundo." → "Quantos desceram com você?" [abertura]
- "Por que quer saber quantos somos?" [livre] → "Pra chegar com a mesma conta." → "Quem é você?", "Quem você deixou pra trás?"
- A abertura: "Doze lugares. Cheguei com os doze vazios." / "Acordei com palmas. Toquei os cavalos e não olhei."

**A moça do capuz.** "Carta. Não sei se é aqui. O endereço apagou."
- "Quem é você?" → "Eu? Só entrego as cartas." → "Cartas de quem?" [livre] ("De quem escreveu. Eu não abro." → "Quer parar um pouco?"), "Quer parar um pouco?", "Não tem mais ninguém pra receber."
- "Quer parar um pouco?" (acolher) → "Quando a bolsa esvaziar." → "Tem uma que você nunca entrega?" [abertura], "Falta muito?" [livre] ("Hoje saí com vinte. Ainda tenho vinte." → "Tem uma que você nunca entrega?" [abertura])
- "Não tem mais ninguém pra receber." (confrontar) → "Tem nome no envelope. Então tem alguém." (fim da conversa útil)
- "Pra quem é essa?" (custa 1) → a fala da mania; a impostora só diz a segunda quando a "fala distorcida" saiu no sorteio dela: "Aqui diz: pra quem conduz a carruagem. Está escrito aqui." ou "É pra quem conduz a carruagem. É pra você." → "Quem é você?", "Quer parar um pouco?", "Tem uma que você nunca entrega?" [abertura]
- A abertura: "Uma. No fundo da bolsa. Ninguém conhece essa moça." / "A letra parece com a minha."

**A coveira.** "Abre. Não vim buscar ninguém." (com alguém no banco: "Esse aí eu já enterrei.")
- "Quem é você?" → "Eu enterrava. Agora só cavo." → "Cava pra quem?" [livre] ("Pra quem vier." → "Quem cuida de você?"), "Quem cuida de você?", "Então por que não está enterrada?"
- "Quem cuida de você?" (acolher) → "Ninguém. Sobrei." → "Pra quem é a última cova?" [abertura]
- "Então por que não está enterrada?" (confrontar) → "Falta quem jogue a terra." (fim da conversa útil)
- "Como você sabe?" (só com a acusação) → "Pelo jeito." e a mania de quem está no banco: "Prendia o ar. Precisei conferir duas vezes." (mãe e coveira), "Piscava sem parar, até o fim." (acendedor), "Falava torto. Dizia o que ninguém contou." (noiva e moça), "A voz falhava no meio da palavra." (menino) ou "Cada dia contava uma vida diferente." (velho) → "E se for outro?" [livre] ("Cara se repete. Jeito, não.")
- A abertura: "Pra mim. Está aberta faz tempo." / "Se eu cair nela, fecha. Combinado?"

**O velho de terno.** "Boa noite. Sou médico. Podem precisar de um."
- "Médico de onde?" → "Da escola. Eu ensinava. Médico, sim." → "Médico ou professor?" [livre] ("Os dois. Na época podia." → "Não precisa me dizer quem foi."), "Você está mentindo."
- "Não precisa me dizer quem foi." (acolher) → "Obrigado. Ninguém nunca disse isso." → "O que você vendia?" [abertura]
- "Você está mentindo." (confrontar) → "Estou velho. É diferente." (fim da conversa útil)
- "Veio por onde?" [livre] → "Pela ponte." → "Veio sozinho?" (custa 1; humano: "Sozinho. Pela ponte, como eu disse."; impostor: "Que ponte?")
- A abertura: "Lugares. Vendi doze. Disse que vinha outra." / "Eu sabia que não vinha."

**O encapuzado.** "Você não me conhece. Ninguém conhece."
- "Quem é você?" → "Eu dizia um nome. Ninguém guardava." → "Diz de novo." [livre] ("Acabei de dizer."), "Fica o tempo que quiser.", "Tira o capuz."
- "Fica o tempo que quiser." (acolher) → "Você fala como se eu fosse alguém." → "Quem é você?"
- "Tira o capuz." (confrontar) → "Já tirei. Você não lembra."
- Depois de esperar calado, sem lanterna: "Do que você se lembra?" [abertura]
- A abertura: "De todos. É isso que é ruim." / "Me lembro até de quem você deixou lá fora."

## Prompts dos retratos

Seguem `docs/guia-prompts-arte.md` e o formato dos prompts já registrados em `arte/registro.csv` para o Gemini: retrato-base + estilo A + fechamento curto. Se anexar as pranchas, cole antes a frase de referência do guia. Gere tudo no mesmo gerador dos retratos anteriores (`guia-prompts-arte.md`, "Use sempre a mesma ferramenta").

A ordem é a do guia: retrato-base, aprovar, depois as variantes por edição a partir do retrato aprovado.

As fichas abaixo foram corrigidas em 17/12, depois do primeiro lote no Gemini: olhos abertos no acendedor, vestido e véu da noiva em sépia, máscara do menino com borda e cordão, e a boneca da mãe obrigatoriamente macabra. A mãe e o acendedor mudaram de novo no mesmo dia (card #80), depois da prévia na fresta do jogo. O acendedor ficou sem boné e com o rosto no centro, porque o piscar dele mudava só 2 px. A mãe ficou com o rosto no centro e a boneca no ombro, encostada no rosto dela, porque a fresta não mostrava nem os olhos dela nem a boneca no colo. O que cada erro ensinou está em "Antes de entregar um prompt", no guia.

### Fichas

A ficha é colada sempre igual em todas as gerações do personagem.

| Personagem | Ficha | `[MÃOS]` |
| --- | --- | --- |
| A mãe | `a gaunt haggard woman in her thirties who looks much older, hollow cheeks and deep dark rings under her eyes, cracked lips, greasy dark hair pulled back in a loose bun with a few stray strands at her temples, her head uncovered, wide-open tired eyes looking straight at the viewer, the eyes dull and matte with no bright white reflection in them, a frayed dark wool shawl draped over her shoulders, a faded black Victorian mourning dress with a high buttoned collar, torn, stained with soot and mended with mismatched thread, carrying an unsettling old porcelain doll swaddled like an infant in a stained grey blanket, the doll's porcelain face with a deep dark crack across one cheek and one glass eye missing, leaving a dark hollow empty socket, the remaining glass eye dull and lifeless, a small faded crimson red ribbon on the doll's lace bonnet` | `the doll held up on her right shoulder, on the left side of the image, like an infant being burped, its cracked face cheek to cheek against hers at the height of her eyes, turned toward the viewer` |
| O acendedor | `a tall lean old man in his sixties, bareheaded with no hat, thin grey hair combed back from a high forehead, grey mutton-chop whiskers, a weathered wrinkled face with soot smudged only on his cheeks and jaw, the skin around his eyes clean, wide-open pale eyes looking straight at the viewer, the whites of both eyes clearly visible, his eyebrows raised, the eyes dull and matte with no bright white reflection in them, a long dark wool coat with tarnished brass buttons, several missing, patched at the elbows, a leather strap across his chest holding a dented oil can and a bundle of wicks, sooty leather gloves, a long wooden lamplighter's pole with a brass hook and a small flame glowing deep crimson red at its tip, held on the right side of the image and rising above his head` | `one gloved hand gripping the long pole upright beside him at waist level, the other hand at his side` |
| A noiva | `a young woman in her early twenties with a slender build, a pale hollow face with dark circles under her eyes, seen through a sheer torn lace veil in dim yellowed sepia that falls from her head to her waist, her eyes clearly visible through the veil, dark hair pinned up under the veil with a few wilted fabric flowers, a Victorian wedding dress gone dim yellowed sepia, darkened by soot and age, with a high lace collar and long sleeves, torn at one shoulder and mended with coarse dark thread, lace gloves with holes at the fingertips, a small bouquet of dried dead brown flowers` | `both hands holding the dried bouquet in front of her at waist level` |
| O menino | `a thin boy of about thirteen, short messy dark hair, his whole face covered by a cracked papier-mache theatre mask that is clearly a separate object, with a visible rim and a thin dark gap between the mask and his skin at the jaw and ears, tied with a dark cord around his head, a fixed wide painted grin in faded crimson red, and two round holes cut in the mask through which his own real eyes look out, an oversized threadbare man's frock coat with the sleeves rolled up several times, a frayed collarless shirt, a grey moth-eaten knitted scarf` | `both hands clutching the front of the oversized coat closed at waist level` |

**O vermelho de cada um:** a fita da boneca, a chama da vara do acendedor e o sorriso pintado da máscara. A noiva não tem vermelho. Como o gerador costuma pôr um lenço vermelho em quase todos (`arte/retratos/LEIAME.md`), o fechamento de cada prompt diz onde fica o único vermelho.

**Os olhos:** a noiva e o menino têm o rosto coberto (véu e máscara), mas os olhos precisam ficar visíveis, porque o piscar e o brilho do olho são sinais da porta. As fichas pedem isso de forma explícita.

### Retrato-base (3:4)

**A mãe:**

```
waist-up portrait of a gaunt haggard woman in her thirties who looks much older, hollow cheeks and deep dark rings under her eyes, cracked lips, greasy dark hair pulled back in a loose bun with a few stray strands at her temples, her head uncovered, wide-open tired eyes looking straight at the viewer, the whites of both eyes clearly visible, the eyes dull and matte with no bright white reflection in them, a frayed dark wool shawl draped over her shoulders, a faded black Victorian mourning dress with a high buttoned collar, torn, stained with soot and mended with mismatched thread, holding an unsettling old porcelain doll swaddled like an infant in a stained grey blanket, the doll held high against her upper chest with its head tucked right under her chin, the doll's porcelain face directly below her own face and turned toward the viewer, the doll's face with a deep dark crack running across one cheek and one glass eye missing, leaving a dark hollow empty socket, the remaining glass eye dull and lifeless, a small faded crimson red ribbon on the doll's lace bonnet, standing still and facing the viewer, her face and the doll's face both in the exact horizontal center of the image, camera at eye level, the frame cuts at the waist, both shoulders visible, both arms wrapped around the swaddled doll holding it close against her chest, neutral expression, soft dim frontal lighting with no strong directional light and no shadow over the eyes, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no environment, no cast shadow on the background

dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood

vertical 3:4 image, plain background with no writing anywhere. The doll's head must touch her chin, with its face right under hers in the center of the image, never held low in her lap or to one side. The doll must look unsettling, never cute: a deep visible crack across its cheek and one empty dark eye socket. Her eyes must be wide open and clearly visible, with nothing covering or shading them. The doll's ribbon is the only red in the image, no red on her clothing. Avoid: hood, headscarf, squinting, half-closed eyes, glowing eyes, cute doll, frames, borders, watermark, bright or saturated colors, blue, purple, photorealism, 3D render, anime, cartoon, rain, fog.
```

Depois, na mesma conversa, a edição que sobe a boneca para o ombro, onde a fresta a mostra. Pedida direto no prompt-base, ela costuma sair no peito:

```
Edit the image you just made: move the doll up onto her right shoulder, on the left side of the image, held like an infant being burped, so the doll's cracked porcelain face rests cheek to cheek against her face, at the same height as her eyes, turned toward the viewer. Keep the doll exactly as it is, with the crack and the empty eye socket. Keep her face exactly identical and in the same place, with her eyes wide open. Keep everything else identical: clothes, colors, framing and the green background.
```

**O acendedor:**

```
waist-up portrait of a tall lean old man in his sixties, bareheaded with no hat, thin grey hair combed back from a high forehead, grey mutton-chop whiskers, a weathered wrinkled face with soot smudged only on his cheeks and jaw, the skin around his eyes clean, wide-open pale eyes looking straight at the viewer, the whites of both eyes clearly visible, his eyebrows raised, the eyes dull and matte with no bright white reflection in them, a long dark wool coat with tarnished brass buttons, several missing, patched at the elbows, a leather strap across his chest holding a dented oil can and a bundle of wicks, sooty leather gloves, a long wooden lamplighter's pole with a brass hook and a small flame glowing deep crimson red at its tip, held on the right side of the image and rising above his head, standing upright with his head level and his face exactly in the horizontal center of the image, facing the viewer, centered, camera at eye level, the frame cuts at the waist, both shoulders visible, one gloved hand gripping the long pole upright beside him at waist level, the other hand at his side, neutral expression, soft dim frontal lighting with no strong directional light and no shadow over the eyes, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no environment, no cast shadow on the background

dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood

vertical 3:4 image, plain background with no writing anywhere. His eyes must be wide open, large and easy to see, with nothing covering or shading them: no hat, no brim, no squinting. His face must be in the exact center of the image, with the pole on the right side. The small flame on the pole is the only red in the image, no red on his clothing. Avoid: hat, cap, squinting, half-closed eyes, sunglasses, glowing eyes, frames, borders, watermark, bright or saturated colors, blue, purple, photorealism, 3D render, anime, cartoon, rain, fog.
```

**A noiva:**

```
waist-up portrait of a young woman in her early twenties with a slender build, a pale hollow face with dark circles under her eyes, seen through a sheer torn lace veil in dim yellowed sepia that falls from her head to her waist, her eyes clearly visible through the veil, dark hair pinned up under the veil with a few wilted fabric flowers, a Victorian wedding dress gone dim yellowed sepia, darkened by soot and age, with a high lace collar and long sleeves, torn at one shoulder and mended with coarse dark thread, lace gloves with holes at the fingertips, a small bouquet of dried dead brown flowers, standing still and facing the viewer, centered, camera at eye level, the frame cuts at the waist, both shoulders visible, both hands holding the dried bouquet in front of her at waist level, neutral expression, soft dim frontal lighting with no strong directional light, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no environment, no cast shadow on the background

dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood

vertical 3:4 image, plain background with no writing anywhere. No red anywhere on her. The dress and the veil are dim yellowed sepia, never white, ivory or cream, no lighter than old parchment. The flowers are dry brown. Avoid: frames, borders, watermark, bright or saturated colors, pure white, blue, purple, photorealism, 3D render, anime, cartoon, rain, fog.
```

**O menino:**

```
waist-up portrait of a thin boy of about thirteen, short messy dark hair, his whole face covered by a cracked papier-mache theatre mask that is clearly a separate object, with a visible rim and a thin dark gap between the mask and his skin at the jaw and ears, tied with a dark cord around his head, a fixed wide painted grin in faded crimson red, and two round holes cut in the mask through which his own real eyes look out, an oversized threadbare man's frock coat with the sleeves rolled up several times, a frayed collarless shirt, a grey moth-eaten knitted scarf, standing still and facing the viewer, centered, camera at eye level, the frame cuts at the waist, both shoulders visible, both hands clutching the front of the oversized coat closed at waist level, neutral expression, soft dim frontal lighting with no strong directional light, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no environment, no cast shadow on the background

dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood

vertical 3:4 image, plain background with no writing anywhere. The mask must read as an object worn over his face, not as skin or face paint. The painted grin on the mask is the only red in the image, the scarf is grey. Avoid: frames, borders, watermark, bright or saturated colors, blue, purple, photorealism, 3D render, anime, cartoon, rain, fog.
```

### Olhos fechados (edição na mesma conversa)

| Personagem | Prompt |
| --- | --- |
| A mãe | `Edit the image you just made: change only the woman's eyes to fully closed, eyelids completely shut and relaxed, no iris or white of the eye visible. Do not change the doll in any way. Same face, same head position, same lighting. Keep everything else exactly identical: pose, clothes, the doll, the blanket, colors, framing and the green background.` |
| O acendedor | `Edit the image you just made: change only his eyes to fully closed, eyelids completely shut and relaxed, no iris or white of the eye visible. Same face, same head position, same lighting. Keep everything else exactly identical: face, whiskers, pose, clothes, the pole, colors, framing and the green background.` |
| A noiva | `Edit the image you just made: change only her eyes behind the veil to eyes closed, same face, same lighting. Do not change the veil. Keep everything else exactly identical: pose, clothes, colors, framing and the green background.` |
| O menino | `Edit the image you just made: change only his eyes inside the mask's eye holes to eyes closed. Do not change the mask. Keep everything else exactly identical: pose, clothes, colors, framing and the green background.` |

### Os três da segunda leva (card #192)

- **A coveira e o velho de terno:** retratos aprovados pelos dois autores em 23/12 (`arte/retratos/originais/coveira.webp` e `velho_terno.webp`). Os olhos fechados dos dois são pintados por script (`tools/art_pipeline/lids.py`), a pedido do Matheus em 24/12: no tamanho do jogo, o olho tem uns sete pixels. Os prompts abaixo ficam para quem quiser trocar pela versão gerada.
- **O encapuzado** precisa de retrato novo. O atual tem os olhos acesos, que é sinal de impostor. No novo, o rosto some no escuro para os dois, e não há variante de olhos fechados.
- **Nomes:** `arte/retratos/originais/coveira_olhos_fechados.png`, `velho_terno_olhos_fechados.png` e `encapuzado_sem_olhos.jpg`.

**A coveira, olhos fechados** (anexar `coveira.webp`):

```
Edit the attached image: change only the woman's eyes to fully closed, eyelids completely shut and relaxed, no iris or white of the eye visible. Same face, same head position, same lighting. Keep everything else exactly identical: face, pose, clothes, the headscarf, the shovel, colors, framing and the green background.
```

**O velho de terno, olhos fechados** (anexar `velho_terno.webp`):

```
Edit the attached image: change only the man's eyes to fully closed, eyelids completely shut and relaxed, no iris or white of the eye visible. His eyelids must be visible through the lenses. Do not change the glasses or the cracked lens. Same face, same head position, same lighting. Keep everything else exactly identical: face, pose, clothes, the glasses, the watch chain, colors, framing and the green background.
```

**O encapuzado, retrato-base** (anexar o retrato atual):

```
Edit the attached image: remove the two glowing eyes completely, so that the inside of the hood is only deep, soft, near-black shadow, with no eyes, no light, no reflection and no facial features at all, only a barely visible hint of a chin. The hood and the cloak are heavy waxed canvas, stiff, patched and frayed. Keep everything else exactly identical: the pose, the wrapped hands folded in front, the crimson red knot at the collar as the only red in the image, the framing and the solid flat pure green (#00FF00) background.

dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood

vertical 3:4 image, plain background with no writing anywhere. Avoid: glowing eyes, visible eyes, skull, mask, frames, borders, watermark, blue, purple, photorealism, 3D render, anime, cartoon.
```

### Corpo inteiro, para o modelo 3D (card #192)

Os retratos do homem de chapéu e da moça do capuz já existem e estão aprovados: `arte/retratos/originais/homem_chapeu_pintado.jpg` e `moca_capuz_vermelho_pintado.jpg`, com as variantes de olhos fechados. O que falta é o corpo, para o banco e a fogueira: três imagens de cada um, na mesma conversa. Os prompts seguem os do menino (card #148, `arte/registro.csv`).

- **Anexos do primeiro prompt, nesta ordem:** o retrato e as pranchas 1 e 2 de `arte/referencia/`.
- **Confira antes de aceitar:** as três na mesma altura, mãos vazias, e o perfil com o corpo todo de lado. No menino, só a cabeça virou.
- **Uma diferença acidental entre o corpo e o retrato vira pista falsa de impostor.** Compare o chapéu, a barba, a cicatriz e o lado da bolsa.
- **Nomes:** `arte/visitantes/originais/chapeu_frente.jpg`, `chapeu_perfil.jpg` e `chapeu_costas.jpg`, e o mesmo com `capuz_`, `coveira_`, `velho_` e `encapuzado_`.
- **Coveira, velho e encapuzado:** os retratos estão aprovados; no encapuzado, anexe o retrato novo, sem os olhos.

**O homem de chapéu, frente:**

```
The first attached image is the character. Use the other two ONLY as a style reference: copy their color palette and mood. Do NOT copy their panel layout, borders, frames or titles.

Vertical 3:4 image. The same character as in the first attached image, now seen in full body from head to boots, as a character model sheet, front view. A tall broad man in his fifties. Keep exactly the same head: battered black top hat with a frayed curled brim and a wide band, dark shaggy hair over his ears, short dark beard streaked with grey, tired eyes open and clearly visible under the brim, looking straight at the viewer. Keep the same clothes: a long dark wool greatcoat with wide lapels, patched with mismatched leather and coarse stitches, stained with soot, a torn buttoned waistcoat over a dim collarless shirt, a faded crimson red neckerchief knotted at the throat, a worn leather belt with a brass buckle, a small leather pouch hanging from the belt on the left side of the image and a coil of rope on the right side of the image. Below the waist: dark worn trousers and heavy scuffed leather boots. The coat hangs open at the front and ends just below the knees, so both legs are clearly visible and separate from each other.

Pose: standing upright and symmetrical in a relaxed A-pose, arms straight and held about 45 degrees away from the body, clear empty space between the arms and the coat, both hands empty and open with the fingers slightly apart, feet shoulder-width apart, facing the viewer exactly. His hands do not touch the coat or the belt.

Camera at chest height, straight on, no perspective distortion, the whole figure centered with a margin above the head and below the boots.

Even, flat, neutral lighting from all sides, no strong shadows, no highlights. Dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, muted and desaturated. The neckerchief is the only red in the image. The shirt must be dim yellowed sepia, darkened by soot and age, never white.

Isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no cast shadow, no ground, plain background with no writing anywhere.
```

**O homem de chapéu, perfil:**

```
The same character as in the image you just made, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from his left side in full profile, 90 degrees, head AND body both turned, facing the left edge of the image. The top hat, its brim, the beard and the nose are clearly visible in profile. The coil of rope hangs at the hip that faces the viewer. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**O homem de chapéu, costas:**

```
The same character as in the front view, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from behind, the face not visible. Only the back of the top hat, the shaggy hair, the raised coat collar and the patched back of the greatcoat, with a slit from the waist to the hem. No red anywhere, except a thin line of the neckerchief if it shows above the collar. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**A moça do capuz, frente:**

```
The first attached image is the character. Use the other two ONLY as a style reference: copy their color palette and mood. Do NOT copy their panel layout, borders, frames or titles.

Vertical 3:4 image. The same character as in the first attached image, now seen in full body from head to boots, as a character model sheet, front view. A slim young woman in her twenties. Keep exactly the same head: a frayed crimson red hood over dark loose hair, a pale tired face with a thin healed scar across the nose and one cheek, dark rings under her eyes, both eyes open and clearly visible, looking straight at the viewer. Keep the same clothes: the crimson red shawl wrapped around her neck, its frayed end falling over the shoulder on the left side of the image, a long dark brown Victorian coat cinched at the waist by a leather belt with one loose end, torn and mended with coarse stitches, dark fingerless wool gloves, and a scuffed leather satchel resting against the hip on the left side of the image, its strap crossing her chest from the shoulder on the right side of the image. Below the waist: the coat ends at mid-calf and is slit at the front, over dark worn trousers and scuffed laced boots, so both legs are clearly visible and separate from each other.

Pose: standing upright and symmetrical in a relaxed A-pose, arms straight and held about 45 degrees away from the body, clear empty space between the arms and the coat, both hands empty and open with the fingers slightly apart, feet shoulder-width apart, facing the viewer exactly. Her hands do not touch the coat, the belt or the satchel.

Camera at chest height, straight on, no perspective distortion, the whole figure centered with a margin above the head and below the boots.

Even, flat, neutral lighting from all sides, no strong shadows, no highlights. Dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, muted and desaturated. The hood and the shawl are the only red in the image, one single piece of cloth. No lighter than old parchment anywhere, never white.

Isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no cast shadow, no ground, plain background with no writing anywhere.
```

**A moça do capuz, perfil:**

```
The same character as in the image you just made, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from her left side in full profile, 90 degrees, head AND body both turned, facing the left edge of the image. The hood, the nose and a few strands of hair are clearly visible in profile. The strap goes over the shoulder that faces the viewer, and the satchel is on the far hip, mostly hidden behind the body. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**A moça do capuz, costas:**

```
The same character as in the front view, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from behind, the face not visible. Only the back of the crimson red hood and shawl, the mended back of the coat with the belt at the waist, and the strap crossing the back. The satchel hangs at the hip on the right side of the image. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**A coveira, frente:**

```
The first attached image is the character. Use the other two ONLY as a style reference: copy their color palette and mood. Do NOT copy their panel layout, borders, frames or titles.

Vertical 3:4 image. The same character as in the first attached image, now seen in full body from head to boots, as a character model sheet, front view. A lean weathered woman in her forties. Keep exactly the same head: a dim yellowed sepia headscarf tied over dark hair with a few loose strands, a gaunt lined face, tired eyes open and clearly visible, looking straight at the viewer. Keep the same clothes: a faded crimson red neckerchief knotted at the throat, a dark coarse work dress with the sleeves rolled up above bare dirty forearms, and a heavy canvas apron stained with earth, tied at the waist, with one pocket on the left side of the image. She does NOT carry the shovel. Below the waist: the dark skirt ends just above the ankles, over heavy mud-caked leather boots, both boots clearly visible.

Pose: standing upright and symmetrical in a relaxed A-pose, arms straight and held about 45 degrees away from the body, clear empty space between the arms and the dress, both hands empty and open with the fingers slightly apart, feet shoulder-width apart, facing the viewer exactly. Her hands do not touch the dress or the apron.

Camera at chest height, straight on, no perspective distortion, the whole figure centered with a margin above the head and below the boots.

Even, flat, neutral lighting from all sides, no strong shadows, no highlights. Dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, muted and desaturated. The neckerchief is the only red in the image. The headscarf must be dim yellowed sepia, never white.

Isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no cast shadow, no ground, plain background with no writing anywhere.
```

**A coveira, perfil:**

```
The same character as in the image you just made, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from her left side in full profile, 90 degrees, head AND body both turned, facing the left edge of the image. The headscarf, its knot and the nose are clearly visible in profile. No shovel. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**A coveira, costas:**

```
The same character as in the front view, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from behind, the face not visible. Only the back of the headscarf with its knot, the back of the work dress and the apron strings tied at the waist. No shovel. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**O velho de terno, frente:**

```
The first attached image is the character. Use the other two ONLY as a style reference: copy their color palette and mood. Do NOT copy their panel layout, borders, frames or titles.

Vertical 3:4 image. The same character as in the first attached image, now seen in full body from head to boots, as a character model sheet, front view. A thin upright man in his seventies. Keep exactly the same head: thin combed-back grey hair, a long deeply wrinkled face, grey stubble, round wire glasses with one cracked lens, eyes open and clearly visible behind the lenses, looking straight at the viewer. Keep the same clothes: a worn dark brown Victorian suit jacket, frayed and patched, hanging open, a buttoned waistcoat with a thin brass watch chain, a dim yellowed sepia shirt with a wing collar, and a dark crimson red cravat at the throat. Below the waist: dark worn suit trousers and old scuffed leather shoes. The jacket ends at mid-thigh, so both legs are clearly visible and separate from each other.

Pose: standing upright and symmetrical in a relaxed A-pose, arms straight and held about 45 degrees away from the body, clear empty space between the arms and the jacket, both hands empty and open with the fingers slightly apart, feet shoulder-width apart, facing the viewer exactly. His hands do not touch the jacket or the watch chain.

Camera at chest height, straight on, no perspective distortion, the whole figure centered with a margin above the head and below the boots.

Even, flat, neutral lighting from all sides, no strong shadows, no highlights. Dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, muted and desaturated. The cravat is the only red in the image. The shirt must be dim yellowed sepia, darkened by soot and age, never white.

Isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no cast shadow, no ground, plain background with no writing anywhere.
```

**O velho de terno, perfil:**

```
The same character as in the image you just made, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from his left side in full profile, 90 degrees, head AND body both turned, facing the left edge of the image. The glasses, the nose and the straight back are clearly visible in profile. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**O velho de terno, costas:**

```
The same character as in the front view, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from behind, the face not visible. Only the back of the thin grey hair, the shirt collar and the worn, patched back of the suit jacket. No red anywhere, except a thin line of the cravat if it shows at the collar. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**O encapuzado, frente:**

```
The first attached image is the character. Use the other two ONLY as a style reference: copy their color palette and mood. Do NOT copy their panel layout, borders, frames or titles.

Vertical 3:4 image. The same character as in the first attached image, now seen in full body from head to boots, as a character model sheet, front view. A figure of average height whose face is never visible. Keep exactly the same head: a heavy, stiff, patched waxed canvas hood, the inside only deep, soft, near-black shadow, with no eyes, no light and no facial features. Keep the same clothes: a short ragged cape over the shoulders with torn edges and coarse stitches, a crimson red knot of cloth at the collar on the right side of the image, a long patched dark robe tied at the waist with a cloth belt, wide torn sleeves, and hands and wrists wrapped in dirty strips of cloth. Below the waist: the robe ends just above the ankles, over old leather boots wrapped in strips of cloth, both boots clearly visible.

Pose: standing upright and symmetrical in a relaxed A-pose, arms straight and held about 45 degrees away from the body, clear empty space between the arms and the robe, both hands empty and open with the fingers slightly apart, feet shoulder-width apart, facing the viewer exactly. The hands do not touch the robe.

Camera at chest height, straight on, no perspective distortion, the whole figure centered with a margin above the head and below the boots.

Even, flat, neutral lighting from all sides, no strong shadows, no highlights. Dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, muted and desaturated. The knot at the collar is the only red in the image. No glowing eyes, no visible face.

Isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject, no cast shadow, no ground, plain background with no writing anywhere.
```

**O encapuzado, perfil:**

```
The same character as in the image you just made, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from the figure's left side in full profile, 90 degrees, head AND body both turned, facing the left edge of the image. Only the outline of the hood is visible in profile, with no nose, no chin and no face showing past its edge. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

**O encapuzado, costas:**

```
The same character as in the front view, same A-pose, same clothes, same proportions and same size in the frame, now seen exactly from behind, the face not visible. Only the back of the hood, the ragged cape and the patched robe with the cloth belt at the waist. No red anywhere. Same flat neutral lighting, same solid flat pure green (#00FF00) background, no cast shadow, no writing anywhere.
```

### Reencontros de longe (anexar o retrato-base aprovado)

Molde do guia: `the same character as in the attached portrait, [POSE], keep exactly the same clothes, colors and silhouette, isolated on a solid flat pure green (#00FF00) background, no green light spill on the subject`

| Personagem | `[POSE]` |
| --- | --- |
| A mãe | `full body seen from behind, walking away, small in frame, the shawl over her shoulders, the swaddled doll on her shoulder looking back over it` |
| O acendedor | `full body seen from behind, walking away, small in frame, holding the long pole upright with the small flame at its tip` |
| A noiva | `full body standing still in the distance, seen from behind, facing away, the long veil hanging down her back, small in frame` |
| O menino | `full body standing still in the distance, the smiling mask turned toward the viewer, small in frame` |
| O homem de chapéu | `full body seen from behind, walking away along a road, small in frame, the top hat and the long greatcoat in silhouette` |
| A moça do capuz | `full body seen from behind, one hand raised as if knocking, small in frame, the crimson red hood and the satchel at her hip` |
| A coveira | `full body seen from behind, standing still beside an upright shovel, small in frame, the pale headscarf and the apron strings` |
| O velho de terno | `upper body seen from behind, sitting very straight, small in frame, the thin grey hair and the worn dark suit` |

### Objetos deixados para trás (1:1)

Para o erro com atraso e para a boneca como achado. Molde de item do guia, com o estilo A e o fechamento curto:

```
a single [OBJETO], three-quarter view, centered, isolated on a solid flat pure green (#00FF00) background, no cast shadow

dark fantasy horror, dark painterly illustration with a gritty, coarse, textured finish, limited palette of warm sepia browns and near-black like a faded Victorian photograph, a single accent of deep crimson red used only on light sources and small cloth details, heavy film grain and old paper texture, muted and desaturated, strong dark silhouettes, gothic Victorian 19th-century setting, quiet and ominous mood

square 1:1 image, plain background with no writing anywhere. Avoid: frames, borders, watermark, bright or saturated colors, blue, purple, photorealism, 3D render, anime, cartoon, rain, fog.
```

| Objeto | `[OBJETO]` |
| --- | --- |
| A boneca | `unsettling old porcelain doll swaddled like an infant in a stained grey blanket, a deep crack across one porcelain cheek and one glass eye missing, leaving a dark hollow empty socket, a small faded crimson red ribbon on its lace bonnet` |
| O véu | `torn sheer lace bridal veil in dim yellowed sepia, darkened by soot and age, with a few wilted fabric flowers on its comb, hanging limp` |
| A máscara | `cracked papier-mache theatre mask lying face up, a fixed wide painted grin in faded crimson red, two round empty eye holes` |
| O chapéu | `battered black Victorian top hat with a frayed curled brim and a wide band, standing upright` |
| A bolsa | `scuffed leather satchel lying open, several blank yellowed sepia envelopes spilling out, no writing on them` |
| O bilhete | `small old paper ticket in dim yellowed sepia, punched with one round hole, creased and stained, no writing on it` |
| A capa | `heavy waxed canvas hooded cloak, patched and frayed, neatly folded into a square` |

O acendedor não pede objeto: o erro com atraso dele são as luzes do refúgio apagadas.

---

## Continuidade

**Cânone usado:**
- objetos pessoais carregam vestígios; vínculos seguram a identidade; esquecer partes da vida; chamas que não consomem o combustível; comunidades que mantinham luzes, rotas e cerimônias — `docs/lore.md`
- natureza sorteada e personalidade fixa; tabela de sinais; os quatro traços da personalidade — `docs/brainstorm.md`, "A porta: sinais e investigação"
- só o impostor mente nos rumores, e mente sobre manias — `docs/brainstorm.md`, "Rumores do refúgio" (card #70)
- 1 sinal falso por humano — `content/defs/balance_def.gd`
- o teatro de máscaras da Feira — `arte/cenarios/feira/`
- molde do retrato e formato dos prompts — `docs/guia-prompts-arte.md` e `arte/registro.csv`

**Novos elementos (Proposta):**
- os quatro visitantes e os segredos deles: cada segredo se apoia num trecho da lore acima, e nenhum abre mistério sem resposta;
- o padrão do erro com atraso (o objeto deixado para trás), como sugestão para o card #50;
- a boneca como achado nas paradas e, na versão completa, como comida da carruagem.

**Fios:** avançados: a fome da carruagem (o que ela come), o destino da perda (perder o vínculo é se apagar), o mundo que retém funções e cerimônias. Nenhum fio aberto sem resposta.

**Produção:**
- imagens: 4 retratos-base, 4 de olhos fechados, 4 reencontros e 3 objetos;
- som: 4 vozes, um murmúrio para cada um (card #149);
- dados: 4 `VisitorDef`, que dependem do card #79 para as perguntas e a abertura.

**Escopo:** a porta, os rumores e o erro com atraso cabem no protótipo. A boneca como comida da carruagem fica de fora dele.

**Dúvidas para o Leonardo:** a regra da abertura (brainstorm) e os quatro visitantes.

### Continuidade dos dois novos (card #192)

**Cânone usado:**
- vestígio de uma função, rotas que as comunidades mantinham, esquecer partes da vida, o destino da perda — `docs/lore.md`
- o aplauso como som do Apresentador — `docs/run.md`, seção 4
- o piscar do retrato e a variante de olhos fechados — `game/door/portrait.gd`
- 1 sinal falso por humano — `content/defs/balance_def.gd`
- os retratos aprovados em 16/12 — `arte/registro.csv`

**Novos elementos (Decidido, 23/12):** a diligência da linha da Feira e os doze passageiros; as cartas sem destinatário e a carta que ela escreveu para si mesma; os ofícios de consertar o gancho e de trazer um rumor a mais.

**⚠️ Mudam uma regra:** o sinal novo dos olhos parados, que revê a escolha de 16/12 (só "pisca demais"), e a fala que muda com a natureza, que revê o "nenhuma fala distorce no impostor" do card #89.

**Fios:** avançados: o mundo que retém funções, o destino da perda, o Apresentador (leva gente desde antes da run). Aberto: o que houve com os doze passageiros. A resposta proposta é que o Apresentador os levou, e eles são parte da plateia do teatro (`docs/run.md`, seção 6).

**Produção:**
- imagens: 6 de corpo inteiro, 2 reencontros e 2 objetos;
- som: 2 vozes e 2 batidas;
- dados: 2 `VisitorDef`, com o simulador da porta conferindo se todo impostor ainda mostra N sinais.

**Dúvidas para os dois:**
- O cocheiro ouviu o aplauso antes da run. O Apresentador já existia antes de o jogador chegar à Feira?
- A cartola cabe na cabine e no banco? Conferir quando houver modelo.
- A carta "pra quem conduz a carruagem" existe mesmo na versão humana. Quem a escreveu? Sem uma resposta de vocês, ela não é aberta no jogo.

### Continuidade da segunda leva (card #192)

**Cânone usado:**
- o mundo que esqueceu como terminar; o destino da perda; as cópias que convivem — `docs/lore.md`
- só o impostor mente nos rumores, e mente sobre manias — `docs/brainstorm.md` (card #70). A acusação da coveira segue a mesma regra
- os retratos de referência de 14/12 — `arte/retratos/originais/`

**Novos elementos (Decidido, 23/12):** a vila que a coveira enterrou e a cova dela; a bilheteria da Feira e a fila da última noite; o rosto que ninguém guarda; os ofícios de desenterrar, marcar uma parada e escutar a porta.

**⚠️ Mudam uma regra:** a acusação de quem está no banco; o sinal novo da história que não bate; os sinais dos olhos fora do sorteio do encapuzado.

**Fios:** avançado: os doze passageiros, agora por dois lados (quem vendeu e quem conduziu). Nenhum aberto sem resposta.

**Produção:**
- imagens: 1 retrato refeito, 2 variantes de olhos fechados, 9 de corpo inteiro, 2 reencontros e 2 objetos;
- cenário: a fileira de covas, a cova ao lado da fogueira e o guichê aceso;
- som: 3 vozes e 3 batidas;
- dados: 3 `VisitorDef` e o simulador.

**Decidido pelos dois em 23/12:** foi o velho quem vendeu os lugares da diligência do cocheiro.
