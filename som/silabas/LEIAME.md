# Sílabas das vozes (card #37)

**Fora do jogo desde o card #149:** as vozes de hoje vêm de `som/vozes/`, e estas ficam guardadas para os sussurros da sanidade baixa. O texto abaixo conta como eram usadas.

Gravações brutas das sílabas que viraram as primeiras vozes dos visitantes. A ferramenta de som muda o tom e a ressonância delas para tirar uma dúzia de vozes de duas pessoas, sem licença para checar (`docs/brainstorm.md`, "Som e vozes"). O card #46 cortou as sílabas em arquivos separados ("Corte") e o #111 as juntou num murmúrio por personagem ("Vozes"). O registro de cada arquivo está em `som/registro.csv`.

## Roteiro (Proposta, 15/12; os dois gravam igual)

- **Sílabas, nesta ordem:** `ma mo mu me · na no nu ne · la lo lu le · ha ho hu he · ba bo · da do · ga go · ka ko · ta to · sa · sho · fa · fu`. O "h" é um sopro (como no "hello" do inglês), e o "e" e o "o" são fechados.
- **Voz:** a natural, um pouco mais grave que numa conversa, com o tom reto e sem atuar.
- **Tempo:** cada sílaba curta (uns 0,2 s), com cerca de 1 s de silêncio entre uma e outra.
- **Um arquivo por pessoa:** 5 s de silêncio; cada sílaba falada 3 vezes seguidas; a lista inteira sussurrada, 1 vez cada (para os sussurros da sanidade baixa). Um erro é seguido de 3 s de silêncio e da sílaba de novo, e vale a última.
- **Formato:** WAV ou FLAC (m4a se for o que o celular grava), mono, sem efeito nenhum. Nome: `<nome>_bruto.<ext>`.

## `leonardo_bruto.wav`

Medido em 15/12: 164,4 s, pico de -10,7 dBFS, nada saturado.

- **Falado, de 5,7 s a 119,6 s:** 90 sílabas, as 30 da lista, 3 vezes cada, a cada ~1,2 s. Cada trinca começa em: ma 5,7 · mo 9,3 · mu 12,8 · me 16,5 · na 20,0 · no 23,5 · nu 27,1 · ne 30,9 · la 34,4 · lo 38,0 · lu 41,7 · le 45,3 · ha 48,9 · ho 52,5 · hu 56,2 · he 60,2 · ba 64,3 · bo 68,4 · da 72,3 · do 76,3 · ga 80,1 · go 84,2 · ka 88,0 · ko 92,0 · ta 95,5 · to 99,2 · sa 103,5 · sho 107,5 · fa 112,1 · fu 116,5.
- **Sussurro, de 121,9 s ao fim:** a lista inteira na mesma ordem, cerca de 30 sílabas. Alguns sussurros são fracos demais para separar pelo volume, então a contagem exata fica para o corte.
- **O silêncio é zero digital:** algum filtro no caminho (Windows ou driver) zera o ruído de fundo entre as sílabas. Ele não cortou a voz: nenhuma sílaba começa direto do zero e nenhuma tem zero no meio. Por isso não há perfil de ruído para tirar no corte.
- **Estalos no sussurro:** o "t" do `to` (perto de 156,9 s) e o "f" do `fa` e do `fu` (perto de 161,5 s e 162,9 s) têm um sopro forte no microfone. Aparar no corte.

## `matheus_bruto_1.m4a` e `matheus_bruto_2.m4a`

O Matheus gravou o roteiro duas vezes, por garantia, no PC, com um microfone Fifine e o Gravador de Som do Windows; as duas tomadas valem. Medido em 15/12: AAC de 48 kHz em estéreo com os dois canais iguais (é mono gravado em dois canais: o corte usa um só), nada saturado. Em cada tomada, as 90 sílabas faladas formam 30 trincas cujas três repetições se parecem mais entre si que com as vizinhas (30 de 30, pelo espectro), e a ordem das trincas é a mesma nas duas tomadas.

- **Tomada 1 (`_1`, 198,7 s, pico de -5,3 dBFS).** Falado, de 6,0 s a 102,6 s; cada trinca começa em: ma 6,0 · mo 9,7 · mu 13,1 · me 16,4 · na 19,7 · no 23,2 · nu 26,5 · ne 29,7 · la 33,0 · lo 36,2 · lu 39,3 · le 42,4 · ha 45,4 · ho 48,7 · hu 51,7 · he 54,9 · ba 58,6 · bo 61,7 · da 64,8 · do 68,1 · ga 71,3 · go 74,4 · ka 77,5 · ko 80,8 · ta 84,0 · to 87,5 · sa 90,8 · sho 94,0 · fa 97,2 · fu 100,4. Sussurro, de 104,3 s ao fim: a lista inteira 3 vezes cada (90 sussurros, também em trincas coerentes), e não 1 vez como pede o roteiro; o corte ganha mais variação.
- **Tomada 2 (`_2`, 136,3 s, pico de -12,8 dBFS).** Começa quase sem o silêncio do início (a primeira sílaba sai em 0,9 s). Falado, de 0,9 s a 94,0 s; cada trinca começa em: ma 0,9 · mo 4,0 · mu 7,1 · me 10,2 · na 13,3 · no 16,4 · nu 19,6 · ne 22,6 · la 25,7 · lo 28,8 · lu 31,9 · le 35,3 · ha 38,7 · ho 42,1 · hu 45,4 · he 48,6 · ba 51,7 · bo 54,4 · da 57,6 · do 60,8 · ga 63,8 · go 66,8 · ka 69,9 · ko 72,9 · ta 76,1 · to 79,3 · sa 82,4 · sho 85,4 · fa 88,7 · fu 91,8. Em 95,1 s há um som com voz a mais (0,3 s), que não é sílaba do roteiro: ignorar no corte. Sussurro, de 99,9 s ao fim: a lista 1 vez cada; o volume separa 27 dos 30, e os fracos ficam para o corte achar.
- **O silêncio também é quase zero digital** nas duas, como no do Leonardo, que também gravou no PC: algum filtro do Windows ou do driver zera o fundo, então não há perfil de ruído para tirar.

## Corte (card #46)

Cada tomada passou pelo `syllables` da ferramenta de som (`tools/audio_pipeline/LEIAME.md`), só no trecho falado, e cada pasta é a matéria-prima das vozes (veja "Vozes", no fim). Da raiz do repo:

```
python tools/audio_pipeline syllables som/silabas/leonardo_bruto.wav som/silabas/cortes/leonardo --start 5.0 --end 121.0
python tools/audio_pipeline syllables som/silabas/matheus_bruto_1.m4a som/silabas/cortes/matheus --start 5.0 --end 103.8 --first-take 1
python tools/audio_pipeline syllables som/silabas/matheus_bruto_2.m4a som/silabas/cortes/matheus --start 0 --end 94.8 --first-take 4
python tools/audio_pipeline syllables som/silabas/leonardo_bruto.wav som/silabas/cortes/leonardo --start 121.5 --whisper
python tools/audio_pipeline syllables som/silabas/matheus_bruto_1.m4a som/silabas/cortes/matheus --start 104.0 --whisper --first-take 1
python tools/audio_pipeline syllables som/silabas/matheus_bruto_2.m4a som/silabas/cortes/matheus --start 99.5 --whisper --first-take 92
```

- As três acharam as 90 sílabas do roteiro, nos inícios marcados acima. O `--end` da tomada 2 do Matheus para antes do som a mais em 95,1 s.
- Os nomes seguem o roteiro: `ma_1` a `ma_3` são a trinca do "ma". Na pasta do Matheus, `ma_4` a `ma_6` vêm da segunda tomada.
- Os sussurros também foram cortados, como `whisper_<n>`, sem contar sílaba por sílaba: o volume separou 32 do Leonardo, 91 da tomada 1 do Matheus e 27 da tomada 2. O primeiro timbre, sem eles, soou como brinquedo (card #46), e os sussurros entram nas vozes da porta como sopro. Algum sopro forte (o "t" e o "f" do Leonardo) ficou junto do sussurro.
- Cada sílaba saiu no mesmo nível (-20 dBFS RMS), a 24 kHz, mono. O jogo nunca tocou estes arquivos, só os murmúrios feitos deles, até o #149.

## Vozes (card #111, fora do jogo desde o #149)

O jogo toca hoje as vozes de `som/vozes/`. Estas ficam guardadas: cada visitante tinha um murmúrio de 16 s, feito assim (escolha outra saída, para não gravar sobre as de hoje):

```
python tools/audio_pipeline murmur som/silabas/cortes/matheus assets/audio/voices/mother.wav --pitch 165 --formant 1.12 --melody 2 --drift 0.92 --breath 0.55 --seed 20
python tools/audio_pipeline murmur som/silabas/cortes/leonardo assets/audio/voices/bride.wav --pitch 205 --formant 1.17 --melody 3.5 --drift 0.54 --breath 0.3 --seed 21
python tools/audio_pipeline murmur som/silabas/cortes/matheus assets/audio/voices/masked_boy.wav --pitch 215 --formant 1.22 --melody 3.5 --drift 2 --breath 0.25 --seed 22
python tools/audio_pipeline murmur som/silabas/cortes/leonardo assets/audio/voices/lamplighter.wav --pitch 84 --formant 0.9 --melody 2 --drift 1.4 --breath 0.3 --seed 23
```
