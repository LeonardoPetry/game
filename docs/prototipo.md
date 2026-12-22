# A Carruagem — escopo do primeiro protótipo

Dec 14, 2026 · Leonardo e Matheus, com o Claude

## Status deste documento

**Decidido** pelos dois em 14/12/2026 (card #30). Ele junta a sugestão do esboço ("uma região, a mecânica da porta e a volta ao refúgio") e a proposta de protótipo da exploração no brainstorm. O plano card a card está no quadro do Trello, no checklist do card "Construir um protótipo jogável" (cards #30 a #59).

## O que o protótipo precisa provar

1. **A porta prende:** investigar com custo e decidir com sinais incertos dá tensão de verdade.
2. **O visual híbrido chega perto das pranchas:** shader, paleta, retratos e palco funcionam juntos.
3. **"Volto ou arrisco mais um ponto?" gera tensão:** o óleo acabando e o porão enchendo forçam a decisão.
4. **O ciclo fecha:** refúgio → mapa → estradas e paradas → volta, com uma consequência que aparece depois (o erro com atraso).

O playtest (card #53) responde essas quatro perguntas, e daí sai o próximo passo.

**Decidido (16/12, os dois, card #70):** além dos dois autores, amigos próximos, entre 10 e 12 pessoas, jogam os protótipos. Veio do parecer frio do card #70: quem escreveu as regras já sabe a tabela de sinais e não testa a descoberta deles.

## O que entra

| Peça | No protótipo |
| --- | --- |
| Região | **A Feira dos Sorridentes.** A mecânica dela é a porta sob pressão, num **cerco** numa das paradas, e não numa fila de batidas (**Decidido**, Leonardo, 18/12, card #95). O protótipo testa a porta sem um segundo sistema de habilidade nas estradas. |
| Visitantes | 3 a 4, com natureza sorteada por run, personalidade fixa e um **ofício**. No cerco, uma multidão de sorridentes anônimos, só silhuetas e mãos, cerca a carruagem, e os visitantes com nome batem no meio dela (**Proposta**). |
| A jornada da porta | **Entra inteira** (**Decidido**, Leonardo, 18/12, card #95): Abrir e Deixar subir, a cena do Segurar, o Ignorar com o rosto na janela, a janela coberta ou descoberta, quem viaja dentro ou fora, o clandestino e o cerco. Ver "A jornada da porta, dos visitantes e do refúgio" em `docs/brainstorm.md`. |
| Exploração | Mapa com **4 pontos**, estradas, paradas, o **gancho sem enxertos**, o **óleo** como relógio e o **porão**. |
| Run | **3 expedições pela Feira.** O mapa escolhe a rota. O impostor que entrou se revela no fim, e o protótipo acaba ali (**Decidido**, Leonardo, 18/12, card #95). |
| Refúgio | Uma fase entre as expedições, num **acampamento 3D em volta da carruagem parada**, onde o jogador desce e anda (**Decidido**, Leonardo e Matheus, 21/12, card #97; substitui a cena fixa na fogueira): os recrutados em volta do fogo, rumores, troca com os ofícios de quem entrou, a escolha de quem vai na próxima saída e da rota pelo mapa. Um impostor que entrou se revela depois. Sem construção (**Decidido**, Leonardo, 18/12, card #95; substitui o "refúgio mínimo"). |
| Início | Prólogo curto, com a primeira batida como tutorial. |
| Som | Fala sintética com a porta abafando a voz, e o ambiente mínimo (chuva no teto, rangido, vento). |

## O que fica de fora

- Enxertos e alimentar a carruagem. Na fogueira, a troca só dá o que já existe: óleo, cura da mão ferida, conserto do gancho, um rumor a mais (**Proposta**).
- A janela como entrada e a moeda com mercador, anotadas para depois (card #95).
- Sanidade (no gancho, o risco fica sem a perda de sanidade).
- Finais e diário, além do próprio mapa.
- O Vale Mudo e o Charco de Ossos.
- Save visível, menus e opções. (O estado da run já salva e volta por baixo, como manda a arquitetura.)

## Ordem

A fundação vem antes de qualquer conteúdo (`docs/arquitetura.md`): esqueleto do projeto (#33) e o fio condutor com um visitante de teste de ponta a ponta (#34). Os cards de arte e som (#35 a #38, #59) podem andar em paralelo desde já.

**Decidido (Leonardo, 18/12, card #95):** a jornada da porta se constrói em fatias pela ordem da jornada, cada uma jogável sozinha:
1. a porta;
2. dentro e fora;
3. a fogueira;
4. a janela;
5. o clandestino;
6. o cerco da Feira.

O detalhe de cada fatia está em `docs/brainstorm.md`.
