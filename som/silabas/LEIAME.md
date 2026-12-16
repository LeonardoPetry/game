# Sílabas das vozes (card #37)

Gravações brutas das sílabas que viram as vozes dos visitantes. O jogo muda o tom e a velocidade de cada uma para tirar uma dúzia de vozes de duas pessoas, sem licença para checar (`docs/brainstorm.md`, "Som e vozes"). Cortar as sílabas em arquivos separados e montar os timbres fica com o card #46. O registro de cada arquivo está em `som/registro.csv`.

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
