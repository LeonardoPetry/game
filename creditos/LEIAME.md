# Créditos

Origem e licença de cada recurso de terceiros, registradas no momento em que ele entra no projeto (`docs/brainstorm.md`, "Ferramentas"). Só entram licenças CC0, CC BY ou OFL: uma licença não comercial (NC) bloquearia vender a versão completa.

- `sons.csv`: os sons de banco (card #38). Cada linha liga o arquivo que o jogo toca (`assets/audio/`) ao original guardado em `som/`, com o autor, o link, a licença e o que foi alterado.
- `fontes.csv`: as fontes (card #103). A Pixelify Sans é OFL: a licença viaja junto do arquivo (`assets/fonts/OFL.txt`) e, como o jogo exportado leva a fonte embutida, o aviso de licença vai também na tela de créditos (texto abaixo).

## Pendente: a carruagem por fora (card #118)

O modelo 3D da carruagem por fora (`arte/carruagem/`) foi gerado no plano gratuito do Tripo, e a licença das saídas desse plano não foi confirmada: há páginas do Tripo que dizem CC BY 4.0, e outras que dizem uso não comercial. Ele não entra na `main` antes de alguém conferir no navegador (`arte/carruagem/LEIAME.md`, "Licença"). Se for CC BY, ganha uma linha aqui, com atribuição ao Tripo, e um texto na lista abaixo.

## Pendente: as mãos do jogador (cards #120 e #121)

O punho de luva e a luva aberta (`arte/mao/`) também vieram do Tripo, com a mesma licença a confirmar. Diferente da carruagem, eles já estão no jogo, nos nós `Fist` e `ReachingHand` da cabine. O que valer para a carruagem vale para eles: se for CC BY, cada um ganha uma linha aqui com atribuição ao Tripo; se não, são gerados de novo num plano pago (`arte/mao/LEIAME.md`, "Licença").

## O que vai na tela de créditos do jogo

Toda linha com `credito_exigido` = `sim` (CC BY) precisa aparecer na tela de créditos, com título, autor, link e licença, e dizendo que o som foi alterado. CC0 não exige crédito, mas a linha fica registrada do mesmo jeito.

Texto pronto, para quando a tela de créditos existir:

- "Rain on Roof", de TheBoatman (freesound.org/s/347703), CC BY 4.0. Cortado em loop.
- "Wind_blowing_gusting_through_french_castle_tower.wav", de Astounded (freesound.org/s/483479), CC BY 4.0. Convertido e cortado em loop.
- "Wood Creak", de claretcanelon (freesound.org/s/346140), CC0.
- Fonte Pixelify Sans, de The Pixelify Sans Project Authors (github.com/eifetx/Pixelify-Sans), SIL Open Font License 1.1.
