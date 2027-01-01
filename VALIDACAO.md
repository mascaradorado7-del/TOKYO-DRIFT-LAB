# SERRA III · Aurora GT 3.4.1

Base 809ecaa da branch aurora-gt. O jogo continua offline em JavaScript, Three.js r160 e Web Audio, com o mesmo HTML no aplicativo Android. Testes em Linux x86-64, Chromium 156, Playwright, SwiftShader por CPU e Node 24.22.3. Os registros e capturas ficam em [tests/evidence](tests/evidence). As pastas evidence-v32 e evidence-v33 guardam medições de versões anteriores.

## Regiões e provas

| Medida | Ilha Aurora | Vale das Neves |
|---|---:|---:|
| Circuito | 2.353 m | 4.591 m |
| Estrada transversal | 847 m | 1.730 m |
| Estrada da serra | 770 m | 1.546 m |
| Rede total | 3.970 m | 7.868 m |
| Pontos amostrados nas vias | 1.895 | 3.751 |
| Pontos centrais submersos ou com obstáculo detectado | 0 | 0 |

O GPS conectou as 36 combinações de partida e destino de cada região, incluindo as seis rotas até o próprio ponto. Nenhuma ligação testada precisou de um salto superior a 11 m entre amostras. Os hashes da rede e do índice de obstáculos da ilha coincidiram com a 3.3. No Vale há dois lagos, quatro maciços internos, uma cadeia periférica e 496 instâncias do modelo de cerejeira. As inclinações longitudinais máximas amostradas foram 12,3%, 6,7% e 7,8%.

| Prova do Vale | Tempo | Resultado com assistência |
|---|---:|---:|
| Volta dos lagos | 113,5 s | 1º |
| Lago de vidro | 26,9 s | 2.171 pontos |
| Dois vales | 52,7 s | 1º |
| Linha do céu | 61,5 s | 4.224 pontos |
| Serra Express | 45,4 s | 1º |
| Curvas do oeste | 24,5 s | 1.240 pontos |

Os roteiros automatizados usaram o RS nas corridas e o DX nos trechos de drift. Obtiveram 18 estrelas no Vale em 3D e 2D e na Ilha em 2D. Na exploração do Vale, sem assistência, o RS coletou os sete cristais em 7,70 km. O roteiro de drift da serra usou pulsos de freio de mão de 0,37 s no Vale. Pulsos repetidos de 0,48 s provocaram rodadas e saídas da pista. O teste de toque em modo leve trocou as regiões, preservou registros independentes e iniciou a condução.

## Física

As medições a 120 Hz na mesma reta da ilha sem assistência de direção coincidiram com a 3.3. O GT acelerou de 0 a 100 km/h em 3,25 s e freou até 0,1 m/s em 33,68 m. RS e DX registraram 3,19 s e 30,77 m, e 4,87 s e 36,59 m. Os testes verificaram marcha a ré, esterçamento, câmbio, transferência de carga, bloqueio traseiro, aderência combinada e restauração das rodas no retrocesso.

Os adversários seguem a estrada por controle de direção e pedais, usando o mesmo integrador físico de quatro rodas do jogador. Na captura de corrida foram verificadas as velocidades e rotações de roda dos cinco rivais, inclusive a restauração dos cinco pelo retrocesso. O contato com o jogador ainda é uma aproximação e não há dinâmica estrutural de colisão entre rivais. Ao perder a via por mais de 17 m, um rival volta ao último ponto de referência. A simulação permanece planar com rolagem e arfagem amortecidas, sem curso vertical independente da suspensão.

## Renderização

- O terreno fino do Vale usa uma reserva de 25, 49 ou 81 setores de 128 m conforme o perfil. As células são geradas quando entram no entorno da câmera e os espaços são reutilizados. A malha distante ocupa os setores sem detalhe. A troca é síncrona e pode ter picos de CPU. A ilha conserva o terreno residente.
- O frustum e o alcance filtram setores e grupos de instâncias. As torres altas ocultam volumes pequenos quando a projeção cabe integralmente no bloqueador. A oclusão por prédios é parcial e não há pré-passe de oclusão de toda a paisagem.
- Os prédios distantes usam volumes agrupados com histerese. Na vegetação, a geometria próxima alterna com planos cruzados. A cobertura das folhas usa pontilhamento. Postes, vegetação e outros itens repetidos usam instâncias. Portais e peças estáticas compatíveis compartilham lotes. As sombras fixas usam um atlas e atenuação por distância. As sombras dos veículos usam planos simplificados.
- O GT usa cinco malhas derivadas do arquivo fornecido. O teste confirmou dimensões plausíveis, quatro regiões de roda em cada nível, índices válidos e três texturas de 2.048 pixels. [Procedência, redução e limitações](ASSETS.md).
- O céu do Vale é uma imagem de radiância sintética, com codificação logarítmica e disco solar calculado. Não foi usada uma fotografia HDR. A água recebe reflexos planares parciais em resolução reduzida no Ultra. O passe usa a seleção de objetos da câmera principal e omite o veículo do jogador.
- No Ultra WebGL 2, a oclusão ambiente usa profundidade em tela. A dispersão solar é uma aproximação radial em tela. O desfoque usa movimento de câmera e não calcula vetores por objeto. Correção de cor e difusão de realces são aplicadas antes da interface. O Eco dispensa as partículas atmosféricas. O modo leve continua com uma representação superior 2D.
- Os limites medidos da resolução adaptativa foram 68%, 48%, 48% e 100% da área após sequências de quadros lentos e recuperação. O teste de setores registrou 25 setores no Eco, 49 no Equilibrado e 81 no Ultra. A captura do lago usou o refletor e registrou 61 chamadas de desenho incluindo os passes extras. O trecho de neve registrou 24. A contagem de objetos do painel é aproximada e inclui instâncias.

## Android

O APK de teste br.ilhaaurora.serra3 tem código 5, versão 3.4.1, SDK de compilação 35 e mínimo 26. A assinatura foi verificada nos esquemas v2 e v3 e o certificado coincide com o da 3.3. O HTML extraído do APK foi comparado byte a byte com o build local. Não foi feita instalação em aparelho físico. Faltam medir tempo de inicialização, RAM, estabilidade térmica, FPS sustentado e atualização preservando o progresso em aparelhos Android reais.

## Como repetir

Com Node, Playwright, Chromium e as dependências do README, execute a partir da raiz.

```sh
sh build.sh
MODE=lite node tests/test.cjs
MODE='lite&coast' node tests/test.cjs
MODE=3d node tests/test.cjs
MODE=lite node tests/test.cjs tests/explorar.js
MODE=lite MOBILE=1 node tests/test.cjs tests/destinations.js
MODE=3d MOBILE=1 node tests/test.cjs tests/mobile.js
MODE=lite VIEWS=tests/network.js node tests/bench.cjs
MODE='lite&coast' VIEWS=tests/network.js node tests/bench.cjs
MODE=lite VIEWS=tests/physics.js node tests/bench.cjs
MODE=lite VIEWS=tests/adaptive.js node tests/bench.cjs
ORIGINAL=/caminho/AuroraGT33.html sh tests/compare.sh
OUT=dist/val- W=960 H=540 VIEWS=tests/valley.js node tests/bench.cjs
node tests/offline.cjs
W=640 H=360 VIEWS=tests/profile-cost.js node tests/bench.cjs
```

## Comparação de custo gráfico

GT parado no marco de 34 m do circuito, imagem de 640 × 360, três quadros de aquecimento e sete medidos por perfil. Cada célula mostra chamadas de desenho no último quadro e FPS equivalentes calculados a partir do tempo médio. O teste força leitura de um pixel após cada quadro para esperar a renderização. SwiftShader usa CPU. A amostra é curta e não representa a taxa de quadros em Android nem uma medição de condução contínua.

| Mapa e versão | Eco | Equilibrado | Ultra |
|---|---:|---:|---:|
| Ilha 3.3 | 36 / 8,32 | 37 / 8,57 | 39 / 8,26 |
| Ilha 3.4.1 | 35 / 9,13 | 36 / 8,47 | 39 / 7,48 |
| Vale 3.4.1 | 31 / 4,32 | 36 / 3,77 | 37 / 2,86 |

Na mesma vista da Ilha, o Eco registrou ganho, o Equilibrado ficou próximo da referência e o Ultra perdeu desempenho. No Vale, as chamadas ficaram iguais ou abaixo das da Ilha, mas o custo do quadro subiu. Em Equilibrado foram 187.820 triângulos no Vale contra 100.940 na Ilha atual e 51.480 na anterior. Os nove casos terminaram sem erro WebGL. Ainda é necessário medir separadamente o custo das árvores, do terreno e dos efeitos em GPU móvel antes de ajustar o perfil padrão.

## Toque, jogo offline e vídeo

A primeira execução 3D de toque excedeu o limite de 30 s ao iniciar a condução durante a gravação simultânea. Em execução isolada, o teste passou, incluindo telemetria, persistência da qualidade e troca de renderizador. A política de navegação do Chromium deste ambiente bloqueia file://. O teste offline entregou o HTML compilado diretamente da memória ao navegador com a rede desabilitada. Verificou WebGL, troca Vale → Ilha → Vale, restauração das estrelas e aceleração sem solicitar recursos externos. A abertura direta pelo gerenciador de arquivos do celular não foi verificada.

O vídeo da versão de teste mostra 16 s de jogo no Chromium a 960 × 540. A captura avançou a simulação quadro a quadro e renderizou o áudio Web Audio separadamente com os mesmos comandos, sem música. Os 24 quadros/s do arquivo são a cadência da montagem e não uma medição de FPS ao vivo.
