# Modelos do Vale das Neves

Os arquivos 7z foram fornecidos pelo proprietário para uso no jogo. Os GLBs originais não foram modificados. O projeto inclui os dados derivados necessários ao funcionamento offline. A autoria e a licença comercial externa não foram verificadas. Confirmar os direitos antes de distribuir comercialmente. Nenhum serviço de geração foi utilizado.

| Arquivo de origem | Tratamento aplicado |
|---|---|
| white sports car 3d model.glb | Uma malha, 2.567.791 vértices, 4.953.652 triângulos, um material, mapas de cor, ORM e normal de 4096 × 4096. Decodificação de EXT_meshopt_compression e KHR_mesh_quantization. Simplificação com preservação das UVs e limite de erro. |
| cherry blossom 3d model.glb | Uma malha de 6.290 vértices e 7.126 triângulos com material cinza e sem imagens. Os buffers originais de posição, normal e índices são reutilizados. Cores procedurais para madeira e flores. Vista lateral pré-calculada para as árvores distantes. |

## GT

Os cinco níveis de detalhe têm 137.996, 63.994, 34.000, 14.496 e 6.288 triângulos. A malha em uso compartilha geometria e texturas entre instâncias. A garagem usa o nível 0 ou 1, a condução usa 1 ou 2 e os rivais usam 2 a 4 com histerese. As texturas foram reamostradas para 2048 × 2048 com Lanczos e codificadas como JPEG para reduzir o pacote e o consumo de memória. A normal é renormalizada no shader.

O arquivo não contém rodas ou discos independentes. A conversão identifica os triângulos das quatro regiões circulares e separa os vértices das fronteiras para o shader animar rotação e esterçamento. O pivô acompanha o entre-eixos de 2,76 m. O pneu, o aro e o que foi modelado dentro dele giram juntos. A separação por região pode deixar pequenas frestas quando o esterçamento é grande. O vidro e o interior conservam o aspecto do arquivo original. A máscara de repintura usa a cor da textura e pode incluir detalhes claros.

## Reprodução opcional

A compilação normal usa os dados já empacotados em assets. Para regenerá-los, copie os dois scripts de tools/valley para uma pasta temporária junto aos GLBs com os nomes acima. Instale meshoptimizer 1.3.0 pelo npm nessa pasta e disponibilize Python com NumPy e Pillow. Execute node prepare.mjs e depois python pack.py. O primeiro script verifica os hashes SHA-256 dos GLBs antes de interpretar o layout específico dos buffers. Copie apenas gt0.bin até gt4.bin, gt-paint.jpg, gt-normal.jpg, gt-orm.jpg, sakura.png e sakura.bin para assets. Use python tools/skylight.py na raiz para gerar o céu de radiância logarítmica com base no panorama procedural do projeto.

A biblioteca Three.js r160 é distribuída sob licença MIT, incluída no HTML e em vendor/LICENSE. O programa meshoptimizer é ferramenta de preparação offline e não é necessário para jogar.
