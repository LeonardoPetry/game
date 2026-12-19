# Modelos do Blender (card #117)

Os modelos 3D da cabine são feitos por script no Blender, sem abrir a janela dele. O script é a fonte de cada modelo: fica no git, é revisado como código e gera a mesma geometria a cada execução (o que é sorteado, como a largura das tábuas, sai de uma seed fixa). Os vértices saem iguais, mas o arquivo não: o Blender muda a ordem dos triângulos de uma execução para outra (conferido em 19/12). Por isso, gerar de novo sem mudar o script ainda muda o `.glb` no git; faça commit só dos modelos que você mudou.

| Script | Gera | Origem do modelo (onde a cena o põe) |
| --- | --- | --- |
| `lantern.py` | `lantern.glb` | o meio da chama, onde fica o `LanternFlame` |
| `bench.py` | `bench.glb` | o chão, no meio da pegada do banco |
| `cabin.py` | `walls.glb`, `door.glb`, `hatch.glb` | o centro do chão da cabine; a dobradiça da porta (`DoorHinge`); o meio da escotilha (`Hatch`) |

`common.py` tem o que os três dividem: a paleta, os materiais, as caixas em coordenadas do jogo e a exportação.

## Como gerar

O Blender (5.3 ou mais novo) não está no PATH. No PC do Leonardo, pelo Git Bash, na raiz do repo:

```bash
BLENDER="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" bash tools/blender/build.sh
```

Os `.glb` vão para `assets/graphics/cabin/` (no Git LFS). Para gerar um só, ou em outra pasta para comparar:

```bash
"$BLENDER" --background --factory-startup --python tools/blender/bench.py -- /c/temp/modelos
```

Depois de gerar, o Godot reimporta os `.glb` ao abrir o projeto (ou com `--import`). Rode `tests/game/test_cabin_models.gd`: ele confere que o relevo não fecha o vão da porta nem as janelas, que o pano da janela desce sem atravessar o marco, que o banco não entra na parede, que a porta gira na dobradiça e que a lanterna não faz sombra na própria luz.

## Regras

- **Cores só da paleta.** Cada material pede um tom pelo hexadecimal, e `common.py` confere o tom na tabela "Paleta medida nas pranchas" de `docs/guia-prompts-arte.md`, pelo mesmo leitor do pipeline de arte. Um tom fora da paleta para o script com erro.
- **Sem textura.** Os modelos usam tons chapados: o relevo pega a luz e a sombra da lanterna, e o shader final dá o grão e o pontilhado.
- **Coordenadas do jogo.** `common.G(x, y, z)` recebe um ponto do Godot (Y para cima) e devolve o do Blender (Z para cima). A exportação para glTF desfaz a troca, e o modelo cai onde a cena espera.
- **Sem chama nem luz na lanterna.** A chama e a luz são do jogo (card #57: a chama mostra o óleo, e só ela tem a marca de vermelho). A cena desliga a sombra das peças da lanterna, senão o vidro e a cúpula prenderiam a luz.
- **A colisão é da cena.** Os modelos são só imagem; as caixas de colisão continuam em `Walls`, no `game/carriage/carriage.tscn`.

## Fora de propósito

- Piso e teto, que seguem como caixas com a arte do card #76.
- Texturas pintadas sobre o relevo, e a face de fora da porta.
- Modelos orgânicos complexos (a carruagem com raízes, `docs/brainstorm.md`, "Limitações"): saem toscos por script.
- O Blender no gate: os testes leem os `.glb` já gerados, e nem todo PC tem o Blender.
