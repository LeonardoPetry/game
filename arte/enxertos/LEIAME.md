# Os enxertos da carruagem (card #165)

O olho na parede da porta e o braço junto da escotilha. Em 26/12/2026, o Matheus gerou as três imagens no Gemini, com prompts montados pelo Claude, e os dois modelos no Tripo Pro. O prompt de cada imagem está em `arte/registro.csv`.

- `referencia/orbita.jpg`: a órbita vazia, com o aro do lampião engolido pela madeira. Virou modelo, e a pálpebra pintada nela virou a textura das pálpebras.
- `referencia/globo.jpg`: o globo do olho. Não passou pelo Tripo: é a pintura de uma esfera feita por script.
- `referencia/braco.jpg`: o braço com a luva de couro.
- `originais/orbita_tripo.glb`: 999.628 triângulos. O Tripo espelhou a frente nas costas, e o script corta a metade de trás.
- `originais/braco_tripo.glb`: 557.096 triângulos, sem ossos.

`tools/blender/grafts.py` trata os dois e grava `assets/graphics/grafts/`. As medidas do script valem só para estes modelos: gerar de novo pede medir de novo. Para ver os estados na cabine, `tools/captura/enxertos.gd`.
