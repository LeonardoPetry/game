# Pipeline de som (card #38)

Leva um som de banco (o original em `som/`) até o arquivo que o jogo toca em loop (`assets/audio/`). Faz quatro coisas:

- corta o trecho pedido;
- reduz a taxa para 48 kHz quando ela é um múltiplo inteiro disso (96 kHz), passando antes por um passa-baixa, para nada acima de 24 kHz dobrar para a faixa audível;
- dobra o fim sobre o começo com um crossfade de mesma potência, para o Godot repetir o arquivo sem estalo;
- grava WAV de 16 bits.

Não normaliza o volume: a mistura foi escolhida de ouvido sobre os originais, então o arquivo mantém o nível do original, e o volume fica na cena, em dB.

## Instalar

O mesmo do pipeline de arte (`tools/art_pipeline/LEIAME.md`): Python 3.12 ou mais novo, com `python -m pip install -r tools/requirements.txt`. Daqui, só o numpy é usado.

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

## Testes

`python -m unittest discover -s tools/audio_pipeline -p "test_*.py"`, também rodado pelo `tools/test.sh`.
