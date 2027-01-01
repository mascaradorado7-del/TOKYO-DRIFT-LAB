# Aurora GT 3.3 · Relatório de validação

O checkpoint parte de be3b4be (3.2) na branch aurora-gt. Ambiente Linux na nuvem, Node 24.22.3, Chromium 156, Playwright e SwiftShader. Os registros e capturas estão em [tests/evidence](tests/evidence). A pasta tests/evidence-v32 preserva apenas o histórico da versão anterior.

## Condução

Na mesma reta da ilha, sem assistência de direção, a largada vai do repouso até o primeiro passo acima de 100 km/h. A frenagem começa nesse passo e termina a 0,1 m/s ou menos. Distância estimada pela integração da velocidade a 120 Hz. O teste aborta se detectar impacto ou saída da pista.

| Carro | 0–100 na 3.2 | 0–100 na 3.3 | Frenagem na 3.2 | Frenagem na 3.3 |
|---|---:|---:|---:|---:|
| GT | 2,35 s | 3,25 s | 12,52 m | 33,68 m |
| RS | 2,22 s | 3,19 s | 12,46 m | 30,77 m |
| DX | 2,32 s | 4,87 s | 12,47 m | 36,59 m |

- Os três carros passaram nas verificações de repouso, ré, retorno à frente, subida de marcha, transferência longitudinal e lateral, inclinação, limites das forças e bloqueio traseiro. O teste em curva compara as velocidades das rodas com o acelerador solto. A viagem com duas rodas fora do asfalto foi verificada por classificação individual do piso.
- O teste de retrocesso recuperou marcha, rotações, estado das rodas e velocidades de inclinação. Após três segundos de aceleração do GT, a diferença entre simulações com passos de quadro de 30 a 144 Hz ficou abaixo de 0,03 km/h. Esses passos são simulados.
- Os hashes do traçado amostrado e dos obstáculos coincidiram. Os rivais tiveram aceleração e velocidade recalibradas. As marcas antigas continuam salvas e podem ser mais difíceis de superar.
- Com assistência, o roteiro em 2D e 3D venceu as três corridas com o RS e marcou 1.349, 2.937 e 1.448 pontos com o DX, somando 18 estrelas. Sem assistência, o roteiro de exploração coletou os sete cristais em 3,94 km.
- Passaram os testes de navegação, toque simultâneo, controle simulado, gravação local, recompensas e retorno no tempo. A emulação de navegador móvel verificou perfil, telemetria e troca entre renderizadores.

## Renderização

As 15 malhas passaram nas verificações de índices, dimensões e normais. A captura do DX registrou fumaça e 18 marcas, com os quatro ângulos de rotação e os dois esterçamentos iguais aos da simulação nos parâmetros do shader. O vídeo usa os comandos de tests/film, 288 quadros a 960 × 540 e áudio sintetizado pelo jogo. A reprodução a 24 quadros por segundo é uma montagem quadro a quadro.

Teste com câmera fixa, perfil Ultra, quatro quadros de aquecimento e dez medidos por cena. O tempo inclui leitura síncrona de um pixel para aguardar o processamento da GPU virtual. Uma execução por versão.

| Cena e resolução interna | Chamadas 3.2 e 3.3 | FPS 3.2 | FPS 3.3 | Tempo 3.3 |
|---|---:|---:|---:|---:|
| Garagem 1200 × 675 | 26 | 4,11 | 2,94 | 339,86 ms |
| Pista 800 × 450 | 39 | 8,25 | 6,77 | 147,67 ms |
| Noite 800 × 450 | 39 | 7,99 | 6,82 | 146,57 ms |

Houve regressão no tempo de renderização por software nas três cenas. A contagem de triângulos também ficou igual entre versões. É preciso medir o custo dos shaders em GPU móvel, principalmente o verniz e os reflexos na garagem. Os resultados acima não estimam o desempenho de um celular.

## Limites e próximo checkpoint

O modelo do jogador é planar com rolagem e arfagem amortecidas. Não há curso vertical independente de suspensão, voo ou colisão estrutural. Os rivais seguem trajetórias. A transmissão automática e o controle de aderência são simplificados. A iluminação indireta usa panorama aproximado. O modo 2D compartilha a física e dispensa os materiais 3D.

O APK de teste br.ilhaaurora.serra3, código 4, foi verificado com apksigner v2 e v3. O certificado é o mesmo da 3.2. O HTML reconstruído coincide byte a byte com o do APK. Faltam instalação sobre a 3.2, persistência após atualização, aquecimento, estabilidade e desempenho nos perfis Eco, Equilibrado e Ultra em Android físico.

## Reprodução

Rode na raiz com as dependências do README. ORIGINAL aponta para o HTML da 3.2.

```sh
sh build.sh
ORIGINAL=/caminho/AuroraGT.html sh tests/compare.sh
MODE=lite VIEWS=tests/physics.js node tests/bench.cjs
MODE=lite node tests/test.cjs
MODE=3d node tests/test.cjs
MODE=3d node tests/test.cjs tests/explorar.js
MOBILE=1 MODE=3d node tests/test.cjs tests/mobile.js
OUT=dist/check- W=1280 H=720 VIEWS=tests/procedural.js node tests/bench.cjs
OUT=dist/v33- VIEWS=tests/materials.js node tests/bench.cjs
HTML=/caminho/AuroraGT.html OUT=dist/v32- VIEWS=tests/materials.js node tests/bench.cjs
```
