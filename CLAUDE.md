# A Carruagem

Jogo de horror em primeira pessoa feito a dois, pelo Leonardo e pelo Matheus. O projeto Godot fica na raiz do repo, e os documentos de design em `docs/`. A engine é Godot 4.7.2 com GDScript, com o código em inglês (ver `docs/stack-tecnica.md` e `docs/arquitetura.md`).

## Trello: todo trabalho passa por um card

Quadro: [🎮 Desenvolvimento do jogo](https://trello.com/b/CJk8VNtw/%F0%9F%8E%AE-desenvolvimento-do-jogo), acessado pelo MCP oficial do Trello (servidor `trello` no `.mcp.json` do repo, `https://mcp.trello.com/v1`).

O quadro é como um sabe o que o outro está fazendo. Um card desatualizado leva os dois a pegar a mesma tarefa, ou faz uma tarefa parada parecer em andamento. Por isso, o card de cada tarefa acompanha o trabalho do começo ao fim.

Colunas do quadro, da esquerda para a direita (conferidas em 14/12/2026):

| Coluna | Quando o card fica nela |
| --- | --- |
| Backlog | Fases e temas de design ainda sem prioridade |
| A fazer | Próximas tarefas, prontas para alguém pegar |
| Em andamento | Alguém assumiu e está trabalhando |
| Em revisão | PR aberta, enquanto quem a abriu revisa o próprio diff |
| Pronto | PR mergeada |

Se o quadro mudar, vale o quadro: releia as colunas e atualize esta tabela na próxima PR.

Membros do quadro:

| Pessoa | `git config user.name` | Usuário no Trello |
| --- | --- | --- |
| Leonardo | Leonardo | `leopetry` (Leo Petry) |
| Matheus | Matheushwillms | `matheuswillms` (Matheus Willms) |

### Título e número do card

O título segue o formato `tipo: resultado esperado`, com o mesmo vocabulário das branches e dos commits. Assim card, branch e commit se reconhecem à primeira vista.

| Tipo | Quando usar | Branch |
| --- | --- | --- |
| `feat` | Algo novo no jogo ou nas ferramentas | `feat/...` |
| `fix` | Correção de algo que já existe | `fix/...` |
| `docs` | Documento de design ou de planejamento, regra do repo | `docs/...` |
| `arte` | Gerar, tratar ou integrar imagens | `arte/...`, se os arquivos entrarem no repo |
| `som` | Gravar, tratar ou integrar sons | `som/...`, se os arquivos entrarem no repo |
| `decisão` | Discutir e decidir, sem entregar arquivo | `docs/...`, se a decisão for escrita num documento |

Exemplos: `feat: porta com as três ações`, `decisão: o que é a carruagem viva`.

O número do card é o que o Trello dá sozinho e mostra no link (`trello.com/c/<código>/<número>-...`). Ele vai na branch e na PR (ver "Trabalho a dois no GitHub"). Não use contador próprio (`TASK-X`): com duas pessoas criando cards, ele colide, e o do Trello já é único.

Os cards que já existem com outro formato ("Design: …", "Decidir: …") são renomeados quando alguém os pega, não todos de uma vez.

### 1. Antes da primeira edição: assuma o card

1. Ache o card da tarefa. Se não existir, crie um em **A fazer**, com o título no formato acima, e conte a quem pediu. Se ele existir com título fora do formato, renomeie.
2. Se o card já tiver outra pessoa como membro, ou um comentário "Assumido por" dela sem um "Pausado:" depois, pergunte antes de seguir: alguém já está nele.
3. **Marque quem assumiu.** Quem assume é quem está rodando esta sessão: o autor do `git config user.name` da máquina (Leonardo ou Matheus), nunca a outra pessoa.
   - Comente no card "Assumido por <nome> (<usuário no Trello>)".
   - O MCP do Trello não consegue adicionar membro a um card. Peça à pessoa que clique em **Participar** no card.
4. Mova o card para **Em andamento**.

Este passo está feito quando o card está em **Em andamento** com o comentário de quem assumiu. Só então crie a branch e comece a editar, sem esperar o clique em Participar.

### 2. Durante: mantenha o card vivo

- Comente no card a cada marco: branch criada (com o nome), decisão tomada, bloqueio encontrado, PR aberta (com o link). Escreva um comentário curto por marco, que o outro entenda sem abrir o código.
- Se o escopo mudar, atualize a descrição ou o checklist do card no mesmo momento.

### 3. Ao fechar: o card conta como a tarefa terminou

- **PR aberta:** link no card e card em **Em revisão**.
- **PR mergeada:** card em **Pronto**, com um comentário final dizendo o que entrou e o que ficou de fora (e, se ficou algo, em qual card novo).
- **Tarefa pausada ou abandonada:** um comentário começando com "Pausado:", dizendo onde parou e qual seria o próximo passo, card de volta em **A fazer**, e a pessoa sai do card (o MCP também não remove membro), para o outro poder pegá-lo.

A tarefa está fechada quando quem abrir só o card sabe em que estado ela está, sem precisar perguntar.

### Sem acesso ao Trello

Quando as ferramentas do Trello não aparecem na sessão, avise logo no início e indique a causa provável:

- **Primeira vez nesta máquina:** o Claude Code pede para aprovar o servidor `trello` do `.mcp.json` ao abrir o projeto. Depois, a pessoa roda `/mcp`, escolhe `trello` e faz o login OAuth no navegador, autorizando o workspace do quadro.
- **Login expirado ou servidor recusado:** a pessoa roda `/mcp` de novo e reconecta.

Se a pessoa quiser seguir mesmo assim, peça que ela participe do card e o mova para **Em andamento** à mão. No fim, entregue os comentários dos marcos prontos para colar.

## Trabalho a dois no GitHub

- **Um não aprova o trabalho do outro.** O que o Leonardo faz não espera o OK do Matheus, nem o contrário: código, arte, som, texto e decisão de design. Não escreva "falta o OK" ou "à espera do" outro em card, PR, documento ou nota, e não peça a um a aprovação do que o outro fez. Os "à espera do OK" que ainda estão nos documentos não valem mais.
- Uma branch por tarefa a partir da `main`, com PR para a `main`. Quem abre a PR revisa o próprio diff na PR e faz o merge, sem esperar o outro. O outro pode comentar na linha da PR quando quiser, mesmo depois do merge.
- Nome da branch: `<tipo>/<número do card>-<descrição curta sem acento>`, com o tipo do card. Exemplo: `feat/27-porta-tres-acoes`.
- A descrição da PR cita o card: "Card #<número>" com o link. Assim quem está no GitHub chega ao card, e o comentário de PR aberta leva quem está no card à PR.
- Commits convencionais em português (`docs: ...`, `feat: ...`).
- Nos documentos de design, cada trecho é marcado como **Decidido** ou **Proposta**. Uma Proposta pode ser trocada sem custo. Um Decidido também pode ser mudado por qualquer um dos dois: quem muda diz na PR e no card o que mudou e por quê.

## Documentos de design

Ficam em `docs/`, com nomes curtos e sem espaço nem acento. Documento novo de design ou de planejamento entra lá e ganha uma linha nesta lista.

- `docs/esboco.md`: a ideia original do Leonardo.
- `docs/brainstorm.md`: as decisões e propostas sobre arte, escopo, exploração das regiões, finais, porta, som e ferramentas. Onde ele diverge do esboço, vale o brainstorm, porque é o mais recente.
- `docs/guia-prompts-arte.md`: como montar os prompts da arte gerada por IA, com a paleta medida nas pranchas. É a fonte da verdade do estilo.
- `docs/stack-tecnica.md`: a stack do primeiro protótipo (renderizador, regras e dados, som, pipeline de arte) e os pontos que eram abertos, decididos em 14/12.
- `docs/prototipo.md`: o escopo decidido do primeiro protótipo (região, exploração, o que ele precisa provar, o que fica de fora) e onde está o plano.
- `docs/run.md`: a run do protótipo depois da reforma [Pano]: o objetivo (encerrar o espetáculo da Feira), as três peças, o mapa de ramos, o Apresentador, a fome da carruagem, os finais e a ordem de construção. Vale sobre o brainstorm e o escopo do protótipo onde eles divergem.
- `docs/playtest.md`: o roteiro do playtest da run inteira com convidados: o que preparar, o que observar, as perguntas do fim e como decidir com o resultado.
- `docs/teste-de-papel.md`: o teste de mesa dos três mapas da run (card #166): os furos achados nos mapas de `docs/run.md`, a versão que se testa e como decidir se passa. As folhas para imprimir ficam em `docs/teste-de-papel-folhas.html`.
- `docs/arquitetura.md`: os contratos da fundação que todo código segue (regra separada da tela, estado da run, fatos, dados, sorteio, fluxo, save, imagem, tradução, entrada, áudio, pastas, qualidade). Vale sobre a stack onde os dois divergem.
- `docs/visitantes.md`: os visitantes da porta (segredo, personalidade, perguntas e abertura, falas, rumores) e os prompts dos retratos deles.
- `docs/lore.md`: a fundação da lore (o mundo que esqueceu como terminar as coisas, vestígios e essência, a carruagem e sua fome, os impostores, o ciclo entre as runs) e as perguntas que seguem em aberto para os autores.
- `docs/parecer.md`: o parecer de design e produção de 25/12 (escrito pelo Codex, aprovado pelo Leonardo): o que funciona, os riscos e o que testar primeiro.
- `docs/roteiro-claude.md`: a ordem das próximas PRs que saiu desse parecer, com o contrato e o aceite de cada uma. É o que seguir ao escolher a próxima tarefa de código; o que ele marca como proposta segue sendo Proposta.
- `docs/hud.md`: a HUD (card #103): o que cada tela mostra hoje, as regras (só o que serve agora, cada tipo num lugar fixo, a tecla do último aparelho), o que aparece em cada situação, as teclas e botões, e a fonte. O esboço visual fica em `arte/interface/referencia/esboco_hud_103.html`.

## Skills do projeto

Ficam em `.claude/skills/` e valem para quem abrir o repo no Claude Code. Elas leem os documentos de `docs/` a cada uso, em vez de guardar cópia deles.

- `critico`: crítico de game design. Critica ideias, decisões e documentos procurando primeiro o problema, gera ideias de expansão com custo e teste, e tem um "parecer frio" dado por um agente que não viu a conversa. Chame com `/critico` ou pedindo crítica ou parecer.
- `escrita-a-carruagem` (do Leonardo): escrita do mundo (lore, visitantes, rumores, achados, diário, finais), com continuidade ao cânone dos docs.

## Código

- Todo card de código segue `docs/arquitetura.md` e passa pela lista "Como um card novo encaixa" antes da PR.
- Se uma tarefa pedir para quebrar um contrato (texto fora das chaves de tradução, estado guardado numa cena, autoload novo), pare e proponha antes a mudança no documento, numa PR própria.
- O Godot 4.7.2 não está no PATH. No PC do Leonardo, o executável de console fica em `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*\Godot_v4.7.2-stable_win64_console.exe`. Com ele (`$G` abaixo):
  - rodar todos os testes (importa o projeto, roda o GUT, os testes de render do shader e os testes Python dos pipelines de arte e de som): `GODOT="$G" bash tools/test.sh`, pelo Git Bash. Os testes de render abrem uma janela por alguns segundos, porque sem janela o Godot não renderiza; `RENDER_TESTS=0` os pula numa máquina sem tela. Precisa de Python 3.12 ou mais novo (testado no 3.13; no 3.11 o `unittest` sai com 0 quando não acha nenhum teste) com os pacotes de `tools/requirements.txt` (`python -m pip install -r tools/requirements.txt`); se o Python não for o `python` do PATH, passe `PYTHON=<caminho>`.
  - Não rode o GUT direto como gate: quando um teste não compila, ele pula o arquivo e sai com 0. O `tools/test.sh` falha nesse caso.
  - O gate oficial é o local (card #63, os minutos do GitHub Actions estavam acabando): quem abre a PR roda o `tools/test.sh` no último commit e cola na descrição o commit e o resultado (testes passando e falhando).
  - A CI (`.github/workflows/ci.yml`) roda o mesmo `tools/test.sh`, mas só quando alguém a dispara à mão na aba Actions do GitHub. Ela não roda sozinha nas PRs nem na `main`.
  - O simulador da porta (card #52) roda um lote curto de 200 runs dentro do GUT, então já está no gate. O lote grande é à mão: `"$G" --headless --path . -s simulation/run_door_simulation.gd -- --runs=10000 --seed=1` (291 s no PC do Matheus desde o card #146; eram 436 s desde o #91, que faz cada impostor esperar o piso e os segundos de porta antes de cada ação e da resposta). Em quatro processos ao mesmo tempo, cada um com 2.500 runs e a sua `--seed` (1, 2501, 5001 e 7501), as mesmas 10.000 runs levam 78 s. Com sete visitantes (cards #192 a #194), 10.002 runs em seis processos levaram 164 s. Ele sai com 1 quando o catálogo tem erro ou quando um impostor mostra menos de N sinais na porta ou um humano mais de M manias, e a linha da violação traz a seed que a reproduz.
  - O simulador da jornada (card #183) joga a run inteira, do refúgio ao pano. O lote curto está no gate; o grande: `"$G" --headless --path . -s simulation/run_journey_simulation.gd -- --runs=48 --seed=2 --sample --policy=aceitar` (cerca de 1 min; sem `--sample`, cada semente joga as 24 rotas; `--looks=N` muda quantas vezes por estrada o jogador olha para trás). Rode as políticas em processos separados. Ele sai com 1 no primeiro defeito, com a semente e os comandos que o reproduzem.
  - O simulador da vigia (card #162) confere que os erros de quem vigia a estrada não entregam o impostor. O lote curto está no gate; o grande: `"$G" --headless --path . -s simulation/run_lookout_simulation.gd -- --runs=400 --seed=1` (uns 35 s).
- O executável do playtest (card #227): `GODOT="$G" bash tools/exportar.sh` gera `build/A-Carruagem/` (fora do git) com o `.exe`, o LEIA-ME do convidado e os créditos, e abre o `.exe` sem janela para conferir que ele chega à run e a continua. Precisa, uma vez por PC, dos modelos de exportação do Godot 4.7.2 (o cabeçalho do script diz quais arquivos e onde). Coisa que só existe por caminho montado no código quebra só no exportado: rode o script quando mexer nisso ou numa cena.
- Os modelos 3D da cabine (card #117) saem de scripts do Blender em `tools/blender/` (como gerar e as regras em `tools/blender/LEIAME.md`). O Blender também não está no PATH: no PC do Leonardo, `BLENDER="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" bash tools/blender/build.sh`. A mobília e a carruagem por fora (card #128) saem do mesmo `build.sh`. As paradas da Feira em 3D (card #184) saem de `stops.py`, `finds.py`, `carousel.py` e `theater.py`, à parte; para ver o resultado, `tools/captura/estrada.gd`. A mão que segura a lanterna (card #120) sai de `tools/blender/hand.py`, que trata um modelo do Tripo e roda à parte. Os testes leem os `.glb` já gerados, então o gate não precisa do Blender.

Quando a dúvida for uma decisão que ainda não chegou a nenhum documento, pergunte.
