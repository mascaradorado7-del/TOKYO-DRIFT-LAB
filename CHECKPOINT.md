# Retomada • após 0.6

O código da branch [work](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/tree/work) evolui a partir da física de 90ab4d9. A [versão 0.6](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/v0.6.0-city) usa o código 659ea8f. Os três pacotes estão em Git LFS no commit 27b5988 de builds. Uma cópia limpa confirmou os SHA-256 dos downloads. Linux e Windows sob Wine abriram a cidade. A execução de diagnóstico em Android x86-64 chegou à exploração a pé com áudio desativado. [Evidências](screenshots/v06/android/README.md). Ainda falta executar o APK ARM64 em aparelho.

O protocolo 6 integra net/social.gd, net/phone.gd, Audio/voice.gd e world/catalog.gd à cidade e à sessão local. [Ensaios](TEST_RESULTS.md) e [instruções](docs/multiplayer.md). Em andamento o acompanhamento de carga prolongada e da inicialização Android por emulação. A validação do caminho de áudio cobre dados sintéticos. O único mapa segue sendo tokyo.tscn.

## Registro de negociação e colisões

A negociação foi integrada e testada na cidade. Ver [procedimento](docs/negociacao.md), [ensaios](TEST_RESULTS.md) e [relatos](BUGS.md). A carga de 300 s com 100 conexões a pé terminou. A regressão de postes foi reproduzida em bed2afa e corrigida. A última rodada passou em 387 verificações, incluindo os três tipos de suporte. Nenhum parâmetro do S15 mudou.

O ensaio em tests/motoring_suite.gd passou com dois condutores no mesmo terminal. Os dados de energia evidenciaram dupla contagem de danos, corrigida sem alterar a resolução dos impulsos. A nova rodada passou em 405 verificações. Após a exportação de 0.6, medir a carga progressiva com motoristas em tests/load_city.gd, revisar assistência a pedestres e completar as visitas às lojas. Manter as malhas atuais dos personagens, o servidor em 127.0.0.1, o táxi como único modelo novo de veículo e a abertura comercial adiada.

## 0.7 • rede e próximos sistemas

Os testes de condução em grupo em tests/driver_city.gd e tests/port_driver.gd usam os quatro setores. 419 verificações e o teste com três processos passaram. Servidor de teste sem emulador sustentou o patamar de 40 carros na rodada curta. O de 70 precisa de otimização. Usar os [procedimentos de reprodução](docs/multiplayer.md). Essa versão de rede exige protocolo 7 de ambos os lados.

Próximo trabalho em world/crowd.gd e world/dispatch.gd. Tornar o percurso de compra observável até a saída, acompanhar o atendimento de pedestres, manter compatibilidade com os clientes remotos e preservar os resultados de condução do S15. O [vídeo de drift em qualidade alta](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/blob/e345919/TOKYO-DRIFT-S15-Alto.mp4?raw=true) foi gravado com a versão de trabalho do protocolo 7, antes dessas alterações urbanas.

### 0.7 • visitas e fechamento

URB-03 foi reproduzido e passou após a alteração em world/shop_visit.gd, world/crowd.gd e maps/tokyo/storefront.gd. As 458 verificações passaram. [Dados](docs/qa-v07/lojas/). O próximo arquivo é tools/venue_art.py, para melhorar balcões e expositores mantendo os percursos testados. Em seguida integrar o atendimento de pedestres de URB-02 ao despacho em world/dispatch.gd.

### 0.7 • expositores e próxima integração

Visitas, expositores e provador registrados em docs/qa-v07/lojas. A pasta de áudio passou a usar Audio em todas as plataformas. O próximo trabalho envolve o catálogo do [manifesto de importação](docs/ASSETS_IMPORT_V1.md), o áudio modular, a opção Suave e a integração dos modelos com a simulação. A nova instrução do proprietário libera a substituição dos personagens e a adição dos veículos enviados. A física do S15 continua como referência de regressão.

### 0.8 • áudio

Audio/soundscape.gd liga a oficina à biblioteca modular. Ver docs/audio.md para reproduzir. O ensaio em tests/audio_run.gd tem o mesmo CSV antes e depois. Próximo arquivo de interface em world/catalog.gd para acrescentar Suave. Modelos da publicação GAME DESING seguem em avaliação de origem, escala e adaptação.

Suave integrado na tela de gráficos. A comparação parte do código 84058c8, com capturas e teste em tests/smooth_suite.gd. A próxima integração começa pela conversão das malhas de AssenstV1, com fontes mantidas na publicação de origem.

## 0.8 • carrocerias e salão Tōto

[Guia do salão](docs/frota.md). O documento do proprietário apontou para a entrega AssenstV1, com sete anexos verificados. Três novos visuais civis ficaram disponíveis. O S15 original continua como padrão. O quarto visual importado é a viatura reservada para a IA. O servidor passou ao protocolo 8. Próximo trabalho em tools/import_v1 e characters/avatar.gd, usando HUMAN para pedestres e ocupantes. Depois, integrar condução da patrulha com as ocorrências da cidade. O Alfa e o conjunto de Fortnite estão fora dos builds por escolha do proprietário.

## 0.8 • correções de áudio e câmera

A partir de 0cc79d1, as [issues 2 e 3](TEST_RESULTS.md) foram reproduzidas. O recurso slide_v7.wav é uma adaptação da gravação enviada. O motor aprovado e a simulação não mudaram. Próximos arquivos em tools/import_v1 e characters. Na inspeção real, reto_tokio.glb mostrou um automóvel vermelho em uma malha única, apesar da classificação inicial entre máscaras. Separar e testar o conjunto de rodagem antes de adicionar ao catálogo. Manter as duas exclusões indicadas.

### 0.8 • Reto Tokio

A quinta opção civil do salão passou pela mesma comparação de 650 passos do S15. As rodas da digitalização foram separadas. [Conversão e limitações](docs/frota.md). Próxima integração em tools/import_v1/people.py e characters/avatar.gd para os modelos HUMAN, vestuário e máscaras.

O [vídeo V7 no GitHub](docs/audio.md#vídeo-com-a-nova-derrapagem) foi recuperado em uma cópia limpa, decodificado e verificado por SHA-256. As duas faixas de 16 s usam o mesmo trajeto, registrado antes da integração de HUMAN. Ver docs/qa-v08/v7/video.log.

## 0.8 • HUMAN

As duas bases, as roupas, as máscaras e a ocupação visual do carro são reproduzíveis pelo [guia HUMAN](docs/human.md). Os arquivos pertinentes estão em characters, world/boutique.gd, vehicles/silvia_s15/rig.gd, maps/tokyo/retail_display.gd e tools/import_v1. Próxima correção em world/crowd.gd e world/dispatch.gd para URB-02. Depois conectar a patrulha aos veículos com o mesmo controlador físico do jogador.

## 0.8 • manutenção prioritária, issue 4

URB-02 e os desvios já em desenvolvimento foram preservados com [ensaios locais e de rede](docs/qa-v08/urb02). A ordem do responsável na [issue 4](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/issues/4) suspende a expansão, inclusive a patrulha indicada acima. Preservar o motor e os sistemas existentes. Reproduzir falhas dos carros na cidade, medir colisões, suspensão, rodas, câmera, fumaça, som e custo de renderização. Registrar correções, vídeo e APK de teste. Comparar a direção visual em uma cena piloto isolada e esperar aprovação explícita antes de estender a revisão artística.

[CAM-01](docs/qa-v08/camera) reproduzido e corrigido em controls/camera.gd e controls/view_clearance.gd. Próximo diagnóstico em vehicles/silvia_s15/rig.gd e vehicles/fleet.gd. Medir os pontos reais da banda dos pneus e o sincronismo entre pose e suspensão durante as irregularidades da cidade. Preservar a dinâmica aprovada.

ROD-01 e ROD-02 em vehicles/silvia_s15/rig.gd, tread.gd, tread.gdshader e contact.gdshader. [Medições em seis carrocerias](docs/qa-v08/rodas) e 738 verificações passaram. Aros maiores ainda entram parcialmente na quina extrema. Verificar a continuidade e o custo das partículas de derrapagem em vfx/effects.gd e a mixagem V7 sem alterar o motor. Manter o bloqueio de expansão da issue 4.

## 0.8 • recuperação antes da integração de personagens

Preservados os [resultados da fumaça](docs/qa-v08/derrapagem) que já estavam na área de trabalho, incluindo o controle de áudio V7. O ensaio de desempenho com relógio real está em tests/frame_review.gd. A solicitação seguinte autoriza os personagens jogáveis, a locomoção, a interação com carros e o ajuste exclusivo do som de pneus. Manter o restante da expansão suspensa.

O joystick de 360 graus e a locomoção da cápsula estão em controls/foot_stick.gd, characters/walker.gd e telemetry/hud.gd. O salto é exclusivo do pedestre. Os ensaios de entrada em tests/foot_controls_suite.gd e tests/foot_net_suite.gd passaram. Próximo passo em tools/actors e characters, com os 14 GLBs dos dois ZIPs enviados pelo proprietário. Cada conjunto tem 65 juntas da mesma hierarquia. Nenhum recurso de outro jogo será usado.
