# Catálogo e procedência

| Recurso | Situação | Origem |
|---|---|---|
| Silvia branco | Base própria de validação | Malha paramétrica de tools/build_silvia.py no Blender 4.3.2, guiada pela fotografia fornecida. Sem reprodução de emblemas oficiais. Ver docs/referencias.md. |
| Corvette Stingray | Preservado fora do build | [Harri3D](https://sketchfab.com/harrisondorn), [original](https://sketchfab.com/3d-models/corvette-stingray-edabade6d6074197ba73a52809e398a4), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) conforme extras do GLB. Sem alterações. |
| citytokio.glb | Ausente e em quarentena se recebido | A licença informada isoladamente não resolve a dúvida sobre a cadeia de direitos. Não usar malhas até verificar. |
| 18 capturas e foto do S15 | Referência visual | Materiais recebidos no chat. Não distribuídos como gráficos do jogo. |
| Inter | Interface | SIL OFL, ui/Inter-license.txt |
| Godot | Motor | MIT, ui/Godot-license.txt e [créditos de terceiros](https://godotengine.org/license/) |

O GLB do Corvette tem SHA-256 f6a1b32eb0ed61e704065ee2dc33419a6100fa2cfcdb08d3b2281ed68a6dfd60, 21.385.476 bytes, glTF 2.0, 241 nós, 128 malhas, 18 materiais e 3 imagens. A soma de índices/3 das primitivas é 626.118. Os nomes sugerem quatro rodas e quatro freios. Escala e pivôs exigem verificação antes do uso. Não há permissão presumida sobre marcas. Não publicar como veículo jogável nesta etapa.

Apenas o táxi pode ser modelado de novo. Modelos de viaturas, bombeiros, guinchos, ambulâncias, carros comuns e de luxo aguardam o proprietário. Os fluxos de atendimento podem existir sem representações automotivas provisórias.

A cidade de work é construída por tools/bake_city.py. A semente fixa gera dados de MultiMesh, malha viária, endereços e caixas de colisão. O atlas é tipografia original de tools/city_art.py com glifos rasterizados de Noto Sans CJK JP Bold (Google e Adobe, [SIL OFL 1.1](https://github.com/notofonts/noto-cjk)). A fonte CJK não é redistribuída. Nomes de fantasia, sem reprodução cartográfica.

O táxi de vehicles/taxi/cab.gd e as figuras articuladas de characters/avatar.gd usam geometria original gerada em execução. O sistema de personagens usa segmentos rígidos na versão 0.4, sem esqueleto com pesos contínuos.

## Mostruário Yokaze • 0.7

Geometria gerada no projeto em maps/tokyo/retail_display.gd, maps/tokyo/storefront.gd e tools/venue_art.py. As jaquetas usam a paleta de economy/account.gd e uma única malha por instanciamento. Portas e balcões são originais. O letreiro usa o atlas de sinais da cidade. O sombreamento de contato usa um gradiente calculado pelo Godot. Os modelos de personagem existentes foram preservados. Nenhum arquivo da biblioteca externa foi incorporado.

## 0.8 • síntese automotiva

Os 31 arquivos WAV em Audio/Vehicles foram gerados por tools/synthesize_vehicle.py, com sementes reproduzíveis. O primeiro banco I4 é uma interpretação sintética do funcionamento do SR20DET. Não contém gravações do modelo de referência nem de terceiros. [Parâmetros e procedimento](docs/audio.md).
