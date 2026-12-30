# Catálogo e procedência

| Recurso | Situação | Origem |
|---|---|---|
| Silvia branco | Base própria de validação | Malha paramétrica de tools/build_silvia.py no Blender 4.3.2, guiada pela fotografia fornecida. Sem reprodução de emblemas oficiais. Ver docs/referencias.md. |
| Corvette Stingray | Versão reduzida em AssenstV1 | [Harri3D](https://sketchfab.com/harrisondorn), [original](https://sketchfab.com/3d-models/corvette-stingray-edabade6d6074197ba73a52809e398a4), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) conforme metadados do GLB. |
| citytokio.glb | Ausente e em quarentena se recebido | A licença informada isoladamente não resolve a dúvida sobre a cadeia de direitos. Não usar malhas até verificar. |
| 18 capturas e foto do S15 | Referência visual | Materiais recebidos no chat. Não distribuídos como gráficos do jogo. |
| Inter | Interface | SIL OFL, ui/Inter-license.txt |
| Godot | Motor | MIT, ui/Godot-license.txt e [créditos de terceiros](https://godotengine.org/license/) |

O GLB do Corvette tem SHA-256 f6a1b32eb0ed61e704065ee2dc33419a6100fa2cfcdb08d3b2281ed68a6dfd60, 21.385.476 bytes, glTF 2.0, 241 nós, 128 malhas, 18 materiais e 3 imagens. A soma de índices/3 das primitivas é 626.118. O arquivo bruto continua fora do projeto. A versão adaptada da entrega AssenstV1 usa rodas e painéis separados. A troca de visual foi autorizada pelo proprietário do projeto. Não há permissão presumida sobre marcas.

A modelagem de veículos a partir do zero continua restrita ao táxi. Viaturas, o E30, o Stingray e o segundo visual do Silvia derivam de arquivos fornecidos. Ambulâncias, guinchos e bombeiros ainda não têm modelos aprovados.

A cidade de work é construída por tools/bake_city.py. A semente fixa gera dados de MultiMesh, malha viária, endereços e caixas de colisão. O atlas é tipografia original de tools/city_art.py com glifos rasterizados de Noto Sans CJK JP Bold (Google e Adobe, [SIL OFL 1.1](https://github.com/notofonts/noto-cjk)). A fonte CJK não é redistribuída. Nomes de fantasia, sem reprodução cartográfica.

O táxi de vehicles/taxi/cab.gd e as figuras articuladas de characters/avatar.gd usam geometria original gerada em execução. O sistema de personagens usa segmentos rígidos na versão 0.4, sem esqueleto com pesos contínuos.

## Mostruário Yokaze • 0.7

Geometria gerada no projeto em maps/tokyo/retail_display.gd, maps/tokyo/storefront.gd e tools/venue_art.py. As jaquetas usam a paleta de economy/account.gd e uma única malha por instanciamento. Portas e balcões são originais. O letreiro usa o atlas de sinais da cidade. O sombreamento de contato usa um gradiente calculado pelo Godot. Os modelos de personagem existentes foram preservados. Nenhum arquivo da biblioteca externa foi incorporado.

## 0.8 • síntese automotiva

Os 31 arquivos WAV em Audio/Vehicles foram gerados por tools/synthesize_vehicle.py, com sementes reproduzíveis. O primeiro banco I4 é uma interpretação sintética do funcionamento do SR20DET. Não contém gravações do modelo de referência nem de terceiros. [Parâmetros e procedimento](docs/audio.md).

## AssenstV1 • catálogo autorizado

O anexo da [entrega do proprietário](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/AssenstV1) chegou com licenças declaradas nos próprios arquivos. [Créditos, links e adaptações incluídos nos pacotes](ui/AssenstV1-license.txt). [Registro de origem, SHA-256 e contagem das malhas](docs/AssenstV1.json). O registro contém também os metadados dos dois modelos recusados para permitir a conferência dos arquivos originais. O Alfa 155 e o conjunto identificado como Fortnite ficam fora das versões por decisão do proprietário. As armas não fazem parte da integração.

Os GLBs originais permanecem fora da árvore do jogo. O conversor valida as somas de verificação da entrega, CRC dos ZIPs, metadados e referências internas. A licença indicada pelos criadores cobre os direitos que eles podem conceder. Esta verificação não comprova por si só autorização comercial de todas as marcas ou personagens. [Reprodução e limitações](docs/frota.md).

## Derrapagem V7

O proprietário forneceu o WAV estéreo de 16 s com o motor e o atrito já misturados. SHA-256 do original be076e9126596b4138e9a5713fdc5574f7c66e969ac022c650ecb3cd91f51397. O projeto inclui apenas a adaptação de 6,167 s em Audio/Vehicles/Tires/slide_v7.wav. Separação espectral com referência sincronizada, corte, união com fades e conversão para mono PCM16 de 22.050 Hz. [Método](docs/audio.md). Procedência declarada pelo fornecimento do arquivo para o jogo. Sem declaração de gravação de fábrica.

### HUMAN e vestuário

As seis adaptações de personagem, roupas e acessórios de AssenstV1 usam o catálogo de origem e os créditos distribuídos com o jogo. [Uso e transformações](docs/human.md). Somente as versões adaptadas e cobertas das bases foram exportadas. Os dois arquivos indicados pelo proprietário permanecem fora da distribuição.
