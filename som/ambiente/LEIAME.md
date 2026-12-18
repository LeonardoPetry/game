# Ambiente da cabine (card #38)

Originais de banco do som ambiente: a chuva no teto, o rangido da carruagem e o vento. Foram escolhidos pelo Matheus em 18/12, ouvindo os três juntos entre 19 candidatos do Freesound, todos CC0 ou CC BY. A origem e a licença de cada um estão em `creditos/sons.csv`, e o registro em `som/registro.csv`.

A carruagem não tem cavalos (Matheus, 18/12), então ficou de fora qualquer gravação com cascos.

## Os arquivos e o loop que o jogo toca

Medido em 18/12, nível RMS do arquivo inteiro:

| Original | Formato | Nível | Loop no jogo | Comando |
| --- | --- | --- | --- | --- |
| `347703__theboatman__rain-on-roof.wav` | 59,6 s, 44,1 kHz, 16 bits | -40 dBFS | `assets/audio/ambience/rain.wav`, 58,6 s | `--crossfade 1` (o autor já o fez para repetir) |
| `346140__claretcanelon__wood-creak.wav` | 33,8 s, 48 kHz, 24 bits | -52 dBFS | `assets/audio/ambience/creak.wav`, 31,8 s | `--crossfade 2` |
| `483479__astounded__wind_blowing_gusting_through_french_castle_tower.wav` | 80,2 s, 96 kHz, 24 bits | -20 dBFS | `assets/audio/ambience/wind.wav`, 77,2 s, 48 kHz | `--crossfade 3` |

Cada loop sai de `python tools/audio_pipeline loop som/ambiente/<original> assets/audio/ambience/<nome>.wav <opção>`, com o arquivo inteiro e sem silêncio nas pontas. Na emenda, o salto entre a última amostra e a primeira ficou abaixo do passo que 99% das amostras vizinhas dão dentro do próprio arquivo. O nível de cada loop é o do original, com diferença de até 0,2 dB.

## A mistura

O volume de cada som está em `game/carriage/ambience.tscn`, tirado da posição dos controles no print que o Matheus mandou depois de ouvir a mistura (lida a olho, por isso arredondada): chuva a 74% (-2,5 dB), rangido a 92% (-0,7 dB) e vento a 22% (-13 dB). Os originais têm níveis muito diferentes, então o rangido, mesmo perto do máximo, fica bem abaixo do vento.

A chuva e o vento tocam no barramento `Exterior`, e o rangido no `Interior` (`docs/arquitetura.md`, seção 12).
