# Música (cards #186 e #185)

Originais de banco da música. O Matheus escolheu em 22/12, ouvindo 8 pianos e 6 músicas de perseguição com a chuva e o vento do jogo por baixo. Falta o Leonardo ouvir. Os arquivos são a prévia de alta qualidade do Freesound (MP3), que se baixa sem conta.

A referência do Leonardo, "1 Hour of Dark Piano", de Lucas King, não está aqui: tem dono, e o projeto só usa CC0, CC BY ou OFL.

| Original | Licença | Uso |
| --- | --- | --- |
| `415162` Nightmare, de Infinita08 | CC0 | A estrada: três frases, cortadas nas pausas da música. O fim, a partir de 79,6 s, ficou de fora por ser uns 10 dB mais fraco |
| `859607` Sleepy Upright Piano Seamless Loop, de blankie.rest | CC0 | O refúgio, inteira e em loop |
| `421606` Tension and Chase! - Disturbed Horror Loop, de JessKawaiiXxX | CC BY 3.0 (pede crédito) | A perseguição do Apresentador (#185), `assets/audio/music/chase.wav` |

Os comandos dos dois pianos estão na coluna `alteracoes` do `creditos/sons.csv`.

## O corte da perseguição, para o #185

O Matheus pediu para cortar bastante do começo: são 35 s de tensão antes de a parte forte entrar.

- A parte forte entra em 35,028 s. A música tem 110 batidas por minuto, então um compasso dura 2,1818 s.
- O corte começa 2 compassos antes da entrada (30,66 s), com fade de 0,4 s, e vai até o fim do arquivo.
- O loop repete só a parte forte: de 4,3636 s do corte até o fim, uns 16 compassos.

O volume no jogo foi medido em 25/12, em janelas de 100 ms, com a palma passada pelos filtros da distância e da porta fechada (−29 dB longe e −22,7 dB na porta). A trilha, que chega a −9,8 dB no arquivo, toca a −26 dB longe e a −17 dB na porta (`game/sound/chase_music.gd`), então fica uns 4 dB ou mais abaixo da palma nas duas pontas. No trecho de teste ela chegava a −9 dB, acima das palmas.
