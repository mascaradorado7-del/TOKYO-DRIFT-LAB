# Aurora GT 3.2 · Relatório de teste

## Escopo

Esta entrega trabalha a apresentação gráfica do SERRA III. O jogo usa mecânicas de corrida arcade, com uma ilha e veículos próprios. O comparativo usa o HTML da versão 3.1. Não há medições em Galaxy M30, A14 ou placas de vídeo dedicadas.

## Validação da simulação

`ORIGINAL=/caminho/Aurora.html sh tests/compare.sh` compara a versão anterior com `dist/Aurora.html`. O roteiro calcula assinaturas dos pontos das três estradas e dos obstáculos. Para cada evento aplica o mesmo roteiro de teclado por até 15 s, a 120 passos por segundo, registrando um estado a cada cinco passos. O teste inclui velocidade, ângulo, marcha, deslizamento, turbo, progresso, posição dos adversários, ordem e pontuação. Os oito registros coincidiram. Os testes de repetição usam o motor comum em modo leve e não comparam pixels.

Para os testes de jogabilidade, `tests/test.cjs` simula gestos e envia teclas em uma tela de 854 × 480. O roteiro de provas usa a assistência de direção padrão, RS nas corridas e DX nos trechos de drift. O teste de exploração desliga a assistência e percorre as estradas em busca dos sete cristais. O controle físico é representado por um objeto Gamepad sintético.

Os testes dos modos 3D e leve retornaram o mesmo resultado para as seis provas e para os sete cristais em 3.887,03 m de exploração. Cada evento rendeu três estrelas no roteiro. Em Linha do Céu, o carro passou 94 passos fora do asfalto. A validação também cobriu três toques simultâneos, GPS, troca de prova, retorno à ilha, recarga das 18 estrelas, desbloqueio de pintura, controle simulado, rivais e uso único do recurso de voltar no tempo. O ensaio de perfil móvel no Chromium verificou FPS, persistência da qualidade e troca de 3D para 2D.

| Evento | Resultado do roteiro a 120 Hz | Tempo |
|---|---:|---:|
| Volta da Ilha | 1º | 52,3 s |
| Maré Alta | 1.206 pts | 14,2 s |
| Dois Vales | 1º | 17,7 s |
| Linha do Céu | 1.587 pts | 18,7 s |
| Serra Express | 1º | 15,9 s |
| Curvas do Oeste | 2.518 pts | 17,4 s |

O vídeo de 30 s foi capturado no Chromium a partir do jogo em execução. A sequência de entradas usa passos de 1/24 s, com cinco subpassos da simulação por quadro de condução. O roteiro de vídeo tem condições de largada diferentes das do teste a 120 Hz e marcou 1.685 pontos em Maré Alta. O áudio foi sintetizado com a rotina do jogo em OfflineAudioContext. O arquivo final foi decodificado e verificado com FFmpeg e FFprobe, com 720 quadros H.264 em 1280 × 720 e áudio AAC. A gravação mostra a revisão gráfica 3.2 antes do último ajuste de detecção de toque e armazenamento de preferência no Android.

Os logs e as assinaturas de repetição ficam em `tests/evidence/`. Para conferir a mesma situação de drift em duas versões, rode `W=1600 H=900 HTML=/caminho/para/o/jogo.html VIEWS=tests/snapshot.js OUT=/tmp/captura- node tests/bench.cjs`. A fumaça é estocástica.

## Geometria e níveis de detalhe

As quantidades abaixo são triângulos indexados da malha, sem placa e sombra.

| Carro | Garagem | Pilotagem | Curto | Médio | Longo |
|---|---:|---:|---:|---:|---:|
| GT | 26.016 | 14.532 | 6.228 | 1.896 | 348 |
| RS | 26.032 | 14.692 | 6.412 | 1.888 | 348 |
| DX | 26.132 | 14.848 | 6.552 | 2.188 | 360 |

O teste `tests/procedural.js` percorre as 15 malhas, verifica os índices, dimensões mínimas, posições e normais finitas, reutilização dos buffers e redução sucessiva de triângulos. Exercita a histerese nos limites dos perfis e verifica o esterçamento, a rotação das rodas, as marcas e a emissão de fumaça durante um drift. `tests/profiles.js` alterna os perfis, arrasta a câmera na garagem e procura botões visíveis fora das telas de 640 × 320, 360 × 740 e 1280 × 720. O gerador da ilha distribui 103 palmeiras, 500 pinheiros, 83 edifícios e 3.551 conjuntos de capim antes do descarte por visibilidade.

## Medição gráfica

Para reproduzir, execute `ORIGINAL=/caminho/Aurora.html sh tests/benchmark.sh`. O Chromium 156 em Linux usa SwiftShader, com CPU AMD EPYC 9V74 e cota de quatro CPUs. Não há GPU física no ensaio. Resolução interna de 800 × 450. A câmera e as entradas são repetidas. O roteiro avança a simulação e descarta os três primeiros quadros da sequência de medição. Depois registra 15 quadros por trecho, com leitura de um pixel para aguardar a GPU virtual. FPS equivale a 1000 dividido pelo tempo médio por quadro em ms. A resolução adaptativa fica parada no ensaio. As chamadas e os triângulos são médias arredondadas por quadro do renderizador WebGL.

O processo de medição e seus subprocessos foram fixados nos núcleos lógicos 0 a 2. O emulador, em execução em paralelo, ficou nos outros dois. São três rodadas, com inversão da ordem dos perfis na segunda rodada. A tabela usa a mediana das três médias de tempo por quadro. Os números de cada rodada estão em `tests/evidence/series.csv`.

| Perfil | Trecho | Chamadas | Triângulos | ms/quadro | FPS |
|---|---|---:|---:|---:|---:|
| 3.1 | Maré Alta | 76 | 121.527 | 158,32 | 6,32 |
| 3.1 | Volta da Ilha | 101 | 143.414 | 188,33 | 5,31 |
| 3.1 | Serra Express | 124 | 195.575 | 209,21 | 4,78 |
| Eco | Maré Alta | 30 | 39.000 | 143,28 | 6,98 |
| Eco | Volta da Ilha | 28 | 42.787 | 149,14 | 6,71 |
| Eco | Serra Express | 28 | 38.872 | 153,24 | 6,53 |
| Equilibrado | Maré Alta | 34 | 57.424 | 131,30 | 7,62 |
| Equilibrado | Volta da Ilha | 38 | 71.196 | 169,78 | 5,89 |
| Equilibrado | Serra Express | 41 | 72.214 | 148,36 | 6,74 |
| Ultra | Maré Alta | 40 | 69.916 | 153,85 | 6,50 |
| Ultra | Volta da Ilha | 41 | 88.502 | 176,00 | 5,68 |
| Ultra | Serra Express | 46 | 84.421 | 169,69 | 5,89 |

A queda nas chamadas de desenho não se traduz de maneira proporcional em FPS. A nova versão emprega shaders mais caros, inclusive para os reflexos e para as janelas. A edição 3.1 utilizava MSAA e o renderizador da 3.2 o desliga. Esta comparação mede o conjunto das mudanças. As amostras são curtas, em ambiente compartilhado e com rasterização por software. A ordem dos perfis pode variar entre execuções. Os dados não constituem previsão para o telefone.

## APK de teste

O APK foi construído com SDK Android 35 e verificado pelo apksigner nos esquemas v2 e v3. O HTML em assets/Serra3.html foi comparado byte a byte ao HTML entregue. Aplicativo de teste local, sem publicação em loja. O emulador Android 11 x86_64, 800 × 450, WebView 83 e CPU emulada sem KVM instalou o pacote final e iniciou o modo leve, com confirmação do primeiro quadro e capturas da garagem e da pista em Ilha Livre após os comandos de entrada. O velocímetro ainda marcava zero na captura. O ambiente usa tradução de CPU por software, com atraso de minutos em alguns comandos. A fluidez da direção no Android não foi validada. Houve travamento do System UI durante a inicialização da primeira instalação no emulador. Foi possível recuperar a interface. A validação 3D e os gestos simultâneos foram feitos no Chromium. Falta verificar o APK em aparelho físico, especialmente a criação do contexto WebGL, carregamento em partidas frias, toque simultâneo, aquecimento, retomada do app e consumo de memória após várias corridas.

## Limites visuais

A vegetação usa recortes texturizados. Partes distantes podem aparecer ao cruzar um limite de alcance. As reflexões são estimativas do céu e do horizonte, com ruído para as ondas. As sombras usam um atlas estático e projeções simplificadas junto aos carros. A geração de malhas tem um custo na primeira seleção de cada modelo. A carga dos shaders, o aquecimento, consumo em sessão prolongada e a estabilidade a 30 ou 60 FPS precisam ser medidos em aparelhos reais.
