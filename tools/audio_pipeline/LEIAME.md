# Pipeline de som (cards #38 e #46)

Tem dois trabalhos: o ambiente em loop (`loop`, card #38) e as sílabas das vozes (`syllables` e `bank`, card #46).

## Ambiente em loop

Leva um som de banco (o original em `som/`) até o arquivo que o jogo toca em loop (`assets/audio/`). Faz quatro coisas:

- corta o trecho pedido;
- reduz a taxa para 48 kHz quando ela é um múltiplo inteiro disso (96 kHz), passando antes por um passa-baixa, para nada acima de 24 kHz dobrar para a faixa audível;
- dobra o fim sobre o começo com um crossfade de mesma potência, para o Godot repetir o arquivo sem estalo;
- grava WAV de 16 bits.

Não normaliza o volume: a mistura foi escolhida de ouvido sobre os originais, então o arquivo mantém o nível do original, e o volume fica na cena, em dB.

## Instalar

O mesmo do pipeline de arte (`tools/art_pipeline/LEIAME.md`): Python 3.12 ou mais novo, com `python -m pip install -r tools/requirements.txt`. Daqui, só o numpy e o PyAV (`av`) são usados. O PyAV traz o próprio ffmpeg e só é carregado para ler os m4a das sílabas, que o Gravador de Som do Windows grava em AAC.

## Usar

Da raiz do repo:

```
python tools/audio_pipeline loop <original.wav> <saida.wav> [--start S] [--end S] [--crossfade S] [--rate HZ]
```

- `--start` e `--end` cortam, em segundos (padrão: o arquivo inteiro).
- `--crossfade` é a duração da emenda, em segundos (padrão 2). O loop sai mais curto que o corte por essa duração.
- `--rate` é a taxa máxima (padrão 48000). Uma taxa maior que não seja múltipla inteira dela dá erro.

O caminho de saída é sempre quem roda que escolhe: virar som do jogo é uma decisão dos dois, registrada na coluna `situacao` do `som/registro.csv`.

No Godot, o `.import` de cada WAV de loop precisa de `edit/loop_mode=2` (repetir para a frente). Com o padrão (`0`), o som toca uma vez e para, porque os WAVs gerados aqui não trazem marcação de loop.

## Sílabas das vozes

Cada gravação bruta de `som/silabas/` (card #37) tem as 30 sílabas do roteiro, 3 vezes cada, com silêncio entre elas. O `syllables` acha cada sílaba pela energia (o silêncio das gravações é zero digital), corta com uma margem e fades curtos, deixa todas no mesmo nível (-20 dBFS RMS, pico até -1 dBFS) e grava um WAV mono por sílaba:

```
python tools/audio_pipeline syllables <bruto.wav|bruto.m4a> <pasta> [--start S] [--end S] [--first-take N] [--rate HZ] [--whisper]
```

- `--start` e `--end` limitam o trecho, em segundos: o falado, ou os sussurros, que ficam no fim de cada gravação.
- Os arquivos saem como `<sílaba>_<n>.wav`, com `n` de `--first-take` (padrão 1) a `--first-take + 2`. Uma segunda tomada da mesma pessoa começa em 4, para não sobrescrever a primeira.
- `--rate` é a taxa de saída (padrão 24000): a voz passa pelo passa-baixa da porta, e 24 kHz cobre até 12 kHz.
- Se o trecho não tiver exatamente 90 sílabas, nada é gravado, e o erro diz quantas achou: uma sílaba a mais ou a menos trocaria o nome de todas as seguintes.
- Se algum arquivo do corte já existir na pasta, nada é gravado: para cortar de novo, apague o corte antigo antes. Assim uma segunda tomada com `--first-take` errado não sobrescreve a primeira, e um corte de sussurros que acha menos não deixa sobra antiga para o banco.
- Com `--whisper`, o trecho é o dos sussurros: vale qualquer contagem, porque alguns são fracos demais para o volume separar e a voz os sorteia, e os arquivos saem como `whisper_<n>.wav`, de `--first-take` em diante.

Depois, o `bank` escreve o banco que o jogo lê (`SyllableBankDef`), com cada WAV da pasta pelo caminho `res://`, e os `whisper_*` numa lista à parte. Rode da raiz do repo, que é de onde o caminho é contado:

```
python tools/audio_pipeline bank <pasta> <saida.tres> --id syllables.<nome>
```

Os comandos usados em cada gravação estão em `som/silabas/LEIAME.md`.

## Testes

`python -m unittest discover -s tools/audio_pipeline -p "test_*.py"`, também rodado pelo `tools/test.sh`.
