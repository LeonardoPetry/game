# Pipeline de som (cards #38, #46, #111, #138, #149, #182 e #186)

Tem sete trabalhos: o ambiente em loop (`loop`, card #38), os sons que tocam uma vez (`clip`, card #138), as frases de música (`phrase`, card #186), os sons montados de várias gravações (`foley`, card #182), a música do carrossel (`organ`, card #182), as vozes dos visitantes (`voice`, card #149) e as sílabas gravadas (`syllables` e `murmur`, cards #46 e #111, fora do jogo desde o #149).

## Ambiente em loop

Leva um som de banco (o original em `som/`) até o arquivo que o jogo toca em loop (`assets/audio/`). Faz quatro coisas:

- corta o trecho pedido;
- reduz a taxa para 48 kHz quando ela é um múltiplo inteiro disso (96 kHz), passando antes por um passa-baixa, para nada acima de 24 kHz dobrar para a faixa audível;
- dobra o fim sobre o começo com um crossfade de mesma potência, para o Godot repetir o arquivo sem estalo;
- grava WAV de 16 bits.

Não normaliza o volume: a mistura foi escolhida de ouvido sobre os originais, então o arquivo mantém o nível do original, e o volume fica na cena, em dB.

## Instalar

O mesmo do pipeline de arte (`tools/art_pipeline/LEIAME.md`): Python 3.12 ou mais novo, com `python -m pip install -r tools/requirements.txt`. Daqui, só são usados o numpy, o PyAV (`av`) e o Praat (`praat-parselmouth`, no murmúrio). O PyAV traz o próprio ffmpeg e só é carregado para ler o que não é WAV: os m4a das sílabas, que o Gravador de Som do Windows grava em AAC, e os MP3 do Freesound.

## Usar

Da raiz do repo:

```
python tools/audio_pipeline loop <original> <saida.wav> [--start S] [--end S] [--crossfade S] [--rate HZ]
```

- `--start` e `--end` cortam, em segundos (padrão: o arquivo inteiro).
- `--crossfade` é a duração da emenda, em segundos (padrão 2). O loop sai mais curto que o corte por essa duração.
- `--rate` é a taxa máxima (padrão 48000). Uma taxa maior que não seja múltipla inteira dela dá erro.

O caminho de saída é sempre quem roda que escolhe: virar som do jogo é uma decisão dos dois, registrada na coluna `situacao` do `som/registro.csv`.

No Godot, o `.import` de cada WAV de loop precisa de `edit/loop_mode=2` (repetir para a frente). Com o padrão (`0`), o som toca uma vez e para, porque os WAVs gerados aqui não trazem marcação de loop.

O original pode ser WAV ou qualquer formato que o PyAV leia, como o MP3 das prévias do Freesound.

## Sons que tocam uma vez

```
python tools/audio_pipeline clip <original> <saida.wav> --start S --end S [--dull HZ]
python tools/audio_pipeline clip <original> <saida.wav> --at S,S,... --length S [--dull HZ]
```

- Corta o trecho, junta os canais num só, faz fades curtos nas pontas e deixa todos no mesmo nível (os 50 ms mais altos em -14 dBFS, pico até -1 dBFS). Assim o volume em `game/sound/game_sounds.gd` diz quão alto é o som no jogo, e não como ele foi gravado.
- Com `--at`, acha a primeira batida depois de cada início, tira dali uma tomada de `--length` segundos e grava `<saida>_1.wav`, `<saida>_2.wav`...: é como uma caminhada vira passos soltos. Se uma tomada não couber no som, nenhuma é gravada.
- Com `--dull HZ`, tira os agudos acima dessa frequência antes de nivelar: é como a palma de mão nua do original vira a da luva do Apresentador (card #154).
- O comando de cada som do jogo está na coluna `alteracoes` do `creditos/sons.csv`.

## Frases de música

```
python tools/audio_pipeline phrase <original> <saida.wav> --start S --end S [--fade S]
```

- Corta uma frase que toca uma vez, em estéreo e no nível do original, para as frases fortes e as fracas guardarem a distância entre elas. O volume fica em `game/sound/piano.gd`.
- `--fade` é quanto a última nota leva para sumir, em segundos (padrão 2).

## Sons montados

```
python tools/audio_pipeline foley <nome> <saida.wav> [--originais PASTA]
```

- `<nome>` é uma das receitas de `foley.py` (`RECIPES`): `floor_opens`, `eats`, `graft_grows`, `pulled`, `carousel_stops`, `curtain_falls`, `curtain_lands`, `curtain_hauled`, `rope_runs`, `piece_placed`, `applause_few`, `applause_many`, `applause_stops`.
- Junta trechos de vários originais de `som/efeitos`: cada camada diz de onde sai, em que instante entra, quanto mais baixa que a mais forte, em que velocidade e com quais agudos ou graves. Para mudar um som, mude a receita e rode de novo.
- Os que tocam uma vez saem no nível do `clip`. Os que duram o quanto a cena precisar (`curtain_falls`, `rope_runs`, `applause_few`, `applause_many`) saem em loop sem emenda, porque o fim é escrito por cima do começo. O `.import` deles precisa de `edit/loop_mode=2`.
- A mesma receita dá sempre o mesmo arquivo. A saída é substituída.
- Se entrar um original novo numa receita, ele ganha a linha dele no `creditos/sons.csv`.

## Música do carrossel

```
python tools/audio_pipeline organ <saida.wav>
```

- É uma valsa nossa, escrita nota por nota em `organ.py`, sem gravação nem melodia de ninguém. Dura uma volta do carrossel (12 s, `turn_seconds` da parada): oito compassos, e a segunda frase entra na metade, com sino e prato, quando a máscara passa pela frente. O compasso antes dela sobe até lá.
- Se o `turn_seconds` do carrossel mudar, mude `BEAT_S` junto. Um teste do jogo acusa a diferença (`tests/game/test_carousel_scene.gd`).
- O `.import` precisa de `edit/loop_mode=2`.

## Vozes dos visitantes

```
python tools/audio_pipeline voice <quem> <saida.wav> [--originais PASTA] [--slow R] [--seconds S]
```

- `<quem>` é `lamplighter`, `mother`, `bride`, `courier`, `ticket_seller`, `gravedigger` ou `masked_boy`. A receita de cada um (original, garganta, tamanho dos pedaços) está em `bank_voice.py`, em `VOICES`.
- Estica a gravação sem mudar o tom, corta onde há som, embaralha os pedaços, inverte parte deles e emenda sem pausa. É para não se entender nenhuma palavra: os pedaços têm até uns 0,4 s da gravação. Nivela pelo que passa na porta fechada, corta os agudos (1,8 kHz) e segura os picos.
- `--slow` experimenta outro ritmo (o da receita é 1,7; um número maior é mais lento). Para valer no jogo, mude o `slow` na receita.
- Os originais ficam em `som/vozes/`. A mesma receita dá sempre o mesmo arquivo. Se a saída já existir, nada é gravado.
- O `.import` precisa de `edit/loop_mode=2`, como o do ambiente.

## Sílabas das vozes

Cada gravação bruta de `som/silabas/` (card #37) tem as 30 sílabas do roteiro, 3 vezes cada, com silêncio entre elas. O `syllables` acha cada sílaba pela energia (o silêncio das gravações é zero digital), corta com uma margem e fades curtos, deixa todas no mesmo nível (-20 dBFS RMS, pico até -1 dBFS) e grava um WAV mono por sílaba:

```
python tools/audio_pipeline syllables <bruto.wav|bruto.m4a> <pasta> [--start S] [--end S] [--first-take N] [--rate HZ] [--whisper]
```

- `--start` e `--end` limitam o trecho, em segundos: o falado, ou os sussurros, que ficam no fim de cada gravação.
- Os arquivos saem como `<sílaba>_<n>.wav`, com `n` de `--first-take` (padrão 1) a `--first-take + 2`. Uma segunda tomada da mesma pessoa começa em 4, para não sobrescrever a primeira.
- `--rate` é a taxa de saída (padrão 24000): a voz passa pelo passa-baixa da porta, e 24 kHz cobre até 12 kHz.
- Se o trecho não tiver exatamente 90 sílabas, nada é gravado, e o erro diz quantas achou: uma sílaba a mais ou a menos trocaria o nome de todas as seguintes.
- Se algum arquivo do corte já existir na pasta, nada é gravado: para cortar de novo, apague o corte antigo antes. Assim uma segunda tomada com `--first-take` errado não sobrescreve a primeira, e um corte de sussurros que acha menos não deixa sobra antiga na pasta.
- Com `--whisper`, o trecho é o dos sussurros: vale qualquer contagem, porque alguns são fracos demais para o volume separar e o murmúrio os sorteia, e os arquivos saem como `whisper_<n>.wav`, de `--first-take` em diante.

## Murmúrio das vozes

O `murmur` junta as sílabas suaves de uma pasta cortada (m, n, l e h) num som só, sem pausas, feito para se repetir enquanto a fala aparece. Desde o #149 o jogo não toca nenhum. Os sussurros da mesma pasta entram por baixo, como sopro:

```
python tools/audio_pipeline murmur <pasta> <saida.wav> --pitch HZ --formant R --melody SEMITONS --drift VEZES --breath 0..1 [--slow R] [--seconds S] [--seed N]
```

- `--pitch`: o tom médio. `--formant`: a ressonância da garganta contra a gravação (1,15 para uma mulher, abaixo de 1 para uma voz mais escura). Subir só o tom soa como desenho animado.
- `--melody` e `--drift`: quantos semitons o tom passeia para cada lado, e quantas voltas dá por segundo.
- `--breath`: a parte de sussurro. `--slow` (padrão 1.3): quantas vezes cada som fica mais longo.
- A mesma `--seed` (padrão 1) dá sempre o mesmo arquivo. Se a saída já existir, nada é gravado.

No Godot, o `.import` do murmúrio precisa de `edit/loop_mode=2`, como o do ambiente. O catálogo recusa um murmúrio em WAV que não se repete.

Os comandos usados em cada gravação estão em `som/silabas/LEIAME.md`.

## Testes

`python -m unittest discover -s tools/audio_pipeline -p "test_*.py"`, também rodado pelo `tools/test.sh`.
