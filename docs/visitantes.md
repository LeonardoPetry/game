# A Carruagem — visitantes da porta

Dec 17, 2026 · Matheus, com o Claude

## Status deste documento

**Dois visitantes novos** (card #192, 23/12): o homem de chapéu e a moça do capuz vermelho. Os dois autores decidiram passar de quatro visitantes (card #191), mas as fichas são **Proposta** do Claude, à espera do Matheus e do Leonardo, e **nada delas está no jogo**. Só os retratos já existem, aprovados pelos dois em 16/12. Onde este documento diz "os quatro", fala dos que estão no jogo.

Tudo aqui é **Proposta** (card #47), à espera do Leonardo, menos o trecho **Decidido** sobre o olho da boneca, na ficha da mãe. A ideia da mãe com a boneca é do Matheus; o acendedor, a noiva e o menino são do Claude, aprovados pelo Matheus na conversa.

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

Os quatro pontos sensíveis são ações diferentes, e as quatro manias imitam sinais diferentes. Assim, nenhuma ação vira a resposta certa para todo mundo.

Isso vale para os quatro que estão no jogo. Com os dois novos, dois pontos sensíveis se repetem, porque só há cinco ações na porta. É de propósito: quem decora "lanterna é a mãe" erra com o homem de chapéu. A moça divide o sinal da noiva, mas por outro caminho: uma repete, a outra sabe demais.

## Como ler cada ficha

- **Segredo:** a verdade que só os autores sabem. O jogo nunca a explica; ela orienta as falas e as pistas.
- **Perguntas:** as opções da conversa com o visitante, com o tom escondido de cada uma. A pergunta destravada aparece entre as outras quando a condição da abertura é cumprida, sem nenhum indicativo. Desde 18/12 a conversa é uma árvore de falas e opções (`docs/brainstorm.md`, "O diálogo com os visitantes"). As perguntas abaixo estão espalhadas por ela, cada uma no ramo que faz sentido, e a árvore inteira, escrita pelo Claude no card #89 como Proposta, está em "A conversa na porta", depois das fichas.
- **Rumores:** o que quem está no fogo do refúgio conta sobre ele (`docs/brainstorm.md`, "Rumores do refúgio"). Cada um diz de quem fala, porque na tela só aparece o nome de quem conta, e porque um nome só na versão verdadeira denunciaria a mentira. Quem conta o quê vai pela volta ao refúgio; os temas próprios de cada um, em "Se entra", ainda não estão no jogo.
- **Impostor:** só distorções que já estão na tabela de sinais. Nenhum sinal novo.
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
- **O que muda no jogo (⚠️ regra nova):** hoje a conversa é igual para humano e impostor. Aqui, uma ou duas falas mudam com a natureza. É texto, então funciona para quem joga sem som e não espera os sinais de voz do card #190.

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

**As dos dois novos** (**Proposta** do card #192) ainda não têm `.tres`: por enquanto, a fonte é este texto.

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
- "Pra quem é essa?" [livre] → a fala da mania, que muda com a natureza: "Aqui diz: pra quem conduz a carruagem. Está escrito aqui." ou "É pra quem conduz a carruagem. É pra você." → "Quem é você?", "Quer parar um pouco?"
- A abertura: "Uma. No fundo da bolsa. Ninguém conhece essa moça." / "A letra parece com a minha."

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

### Corpo inteiro, para o modelo 3D (card #192)

Os retratos do homem de chapéu e da moça do capuz já existem e estão aprovados: `arte/retratos/originais/homem_chapeu_pintado.jpg` e `moca_capuz_vermelho_pintado.jpg`, com as variantes de olhos fechados. O que falta é o corpo, para o banco e a fogueira: três imagens de cada um, na mesma conversa. Os prompts seguem os do menino (card #148, `arte/registro.csv`).

- **Anexos do primeiro prompt, nesta ordem:** o retrato e as pranchas 1 e 2 de `arte/referencia/`.
- **Confira antes de aceitar:** as três na mesma altura, mãos vazias, e o perfil com o corpo todo de lado. No menino, só a cabeça virou.
- **Uma diferença acidental entre o corpo e o retrato vira pista falsa de impostor.** Compare o chapéu, a barba, a cicatriz e o lado da bolsa.
- **Nomes:** `arte/visitantes/originais/chapeu_frente.jpg`, `chapeu_perfil.jpg` e `chapeu_costas.jpg`, e o mesmo com `capuz_`.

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

**Novos elementos (Proposta):** a diligência da linha da Feira e os doze passageiros; as cartas sem destinatário e a carta que ela escreveu para si mesma; os ofícios de consertar o gancho e de trazer um rumor a mais.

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
