# Créditos

Origem e licença de cada recurso de terceiros, registradas no momento em que ele entra no projeto (`docs/brainstorm.md`, "Ferramentas"). Só entram licenças CC0, CC BY ou OFL: uma licença não comercial (NC) bloquearia vender a versão completa.

- `sons.csv`: os sons de banco (cards #38, #138, #149 e #187, entre outros). Um som montado de vários originais (card #182) tem uma linha para cada um. Cada linha liga o arquivo que o jogo toca (`assets/audio/`) ao original guardado em `som/`, com o autor, o link, a licença e o que foi alterado.
- `fontes.csv`: as fontes (card #103). A Pixelify Sans é OFL: a licença viaja junto do arquivo (`assets/fonts/OFL.txt`) e, como o jogo exportado leva a fonte embutida, o aviso de licença vai também na tela de créditos (texto abaixo).

## Pendente: as mãos do jogador (cards #120 e #121)

O punho de luva e a luva aberta (`arte/mao/`) vieram do plano gratuito do Tripo, e a licença das saídas desse plano não foi confirmada: há páginas do Tripo que dizem CC BY 4.0, e outras que dizem uso não comercial (`arte/carruagem/LEIAME.md`, "Licença"). Eles já estão no jogo, nos nós `Fist` e `ReachingHand` da cabine. A carruagem por fora, que tinha a mesma pendência, foi refeita sem o Tripo no card #128. Se for CC BY, cada um ganha uma linha aqui com atribuição ao Tripo; se não, são gerados de novo num plano pago (`arte/mao/LEIAME.md`, "Licença").

## Pendente: o cavalo e as máscaras da Feira (card #184)

O cavalo do carrossel e a máscara do teatro (`arte/cenarios/feira/originais/carrossel_cavalo_tripo.glb` e `teatro_mascara_tripo.glb`) têm a mesma pendência das mãos. Eles estão no jogo em `carousel.glb`, `mask_theater.glb`, `lost_mask.glb` e no achado `mask.glb`. Se for preciso trocá-los, o `tools/blender/stops.py` ainda tem o cavalo e a máscara por script, dos quais os do Tripo tomam o lugar.

## Pendente: o gancho e o sarilho (card #214)

O gancho e o sarilho da escotilha (`arte/gancho/originais/gancho.glb` e `sarilho.glb`) foram gerados em 22/12/2026, antes da assinatura Pro (25/12), e têm a mesma pendência das mãos. Eles estão no jogo em `assets/graphics/hook/`. Se for preciso, são gerados de novo no Pro, das mesmas imagens (`arte/gancho/referencia/`), e tratados pelo `tools/blender/hook.py`.

## Os corpos do Tripo Pro (card #213)

Os corpos dos sete visitantes e do Apresentador (`arte/visitantes/originais/*_tripo.glb`) foram gerados em 25/12/2026 com a assinatura Pro do Matheus. Segundo a ajuda do Tripo, os planos pagos dão uso comercial; o texto dos Termos ainda precisa ser lido por um de nós no navegador (`https://www.tripo3d.ai/terms`, seção 5.2.2).


## Os enxertos do Tripo Pro (card #165)

A órbita do olho e o braço da carruagem (`arte/enxertos/originais/*_tripo.glb`) foram gerados em 26/12/2026 com a mesma assinatura Pro, e dependem da mesma leitura dos Termos.

## A boca do Tripo Pro (card #218)

A boca no chão da carruagem (`arte/boca/originais/boca_tripo.glb`) foi gerada em 26/12/2026 com a mesma assinatura Pro, e depende da mesma leitura dos Termos.

## A casa do teatro do Tripo Pro (card #220)

A casa do teatro de máscaras (`arte/cenarios/feira/originais/teatro_casa_pro_tripo.glb`) foi gerada em 26/12/2026 com a mesma assinatura Pro, e depende da mesma leitura dos Termos.

## O que vai na tela de créditos do jogo

Toda linha com `credito_exigido` = `sim` (CC BY) precisa aparecer na tela de créditos, com título, autor, link e licença, e dizendo que o som foi alterado. CC0 não exige crédito, mas a linha fica registrada do mesmo jeito.

Texto pronto, para quando a tela de créditos existir:

- "Rain on Roof", de TheBoatman (freesound.org/s/347703), CC BY 4.0. Cortado em loop.
- "Wind_blowing_gusting_through_french_castle_tower.wav", de Astounded (freesound.org/s/483479), CC BY 4.0. Convertido e cortado em loop.
- "Tension and Chase! - Disturbed Horror Loop", de JessKawaiiXxX (freesound.org/s/421606), CC BY 3.0. Cortado em loop, e o jogo muda a velocidade.
- "Neck Bone Snap", de Clearwavsound (freesound.org/s/524612), CC BY 3.0. Cortado, e juntado a outros sons quando a carruagem come e quando um enxerto cresce.
- "Hand Winch, Double Ratchet.wav", de Benboncan (freesound.org/s/69158), CC BY 4.0. Cortado em quatro cliques, e juntado a outros sons quando o carrossel para e quando o pano é puxado de volta.
- "Wood Creak", de claretcanelon (freesound.org/s/346140), CC0.
- Fonte Pixelify Sans, de The Pixelify Sans Project Authors (github.com/eifetx/Pixelify-Sans), SIL Open Font License 1.1.
