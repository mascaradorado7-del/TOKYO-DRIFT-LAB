# Evidências técnicas

Os arquivos de docs/baseline registram medições anteriores à especificação mestre. Não contam como validação da cidade. A série antiga marcou 66 verificações físicas e 9.591 passos. Os 7,275 s de 0–100 km/h são tempo simulado de um controlador específico. A distância de parada com ABS em piso seco foi 40,359 m e no molhado, 66,193 m. O pico de deriva em potência foi 16,235°. Os números são referências de regressão interna, sem validação instrumental de um automóvel real.

## Cidade 0.2 • primeiro ensaio

Godot 4.7.2, Linux x86-64, sem tela, 120 Hz. Rodar com `godot --headless --fixed-fps 120 -s tests/city_suite.gd`. Substituir city por physics, rig ou audio para os demais. 16/16 cidade, 68/68 física, 21/21 rig, 16/16 som. Os 560 raios de faixa a 62 cm não substituem varreduras de volumes completos. As 961 rotas verificam as combinações ordenadas dos 31 pontos no grafo. O ensaio de geometria abrange 982 amostras nas divisas, cais, rampa de acesso, túnel, viaduto, guia e lombada.

Os 25.800 valores de posição, rotação, velocidade, deriva, velocidades angulares, curso, giro, cargas, forças, deslizamento e aderência dos pneus coincidiram exatamente no percurso de curva e frenagem com e sem malha, em 600 passos. Não houve troca do S15 por outro carro. Comparação histórica na tabela.

| Grandeza | Cena antiga | Cidade |
|---|---:|---:|
| 0–100 km/h, s | 7,275 | 7,275 |
| Parada 100 km/h a menos de 0,1 m/s, seco, ABS, m | 40,35887 | 40,35884 |
| Idem, molhado, m, altura inicial do CG de 0,50 m no mundo | 66,19334 | 66,99631 |
| Idem, molhado, m, CG a 0,49 m **sobre o piso** | 66,19334 | 66,19336 |
| Pico de deriva, graus | 16,23508 | 16,23504 |
| Rolagem, graus | 2,27205 | 2,27207 |
| Tempo no ar, s | 1,30833 | 1,30833 |

O antigo piso molhado tinha altura de 10 mm. Corrigir a folga inicial do ensaio, sem editar parâmetros da física, eliminou a diferença de 80 cm. O resultado evidencia sensibilidade da modulação ABS ao primeiro contato. Não é uma homologação do carro. A configuração gráfica inicial apresentou excesso de neblina na tomada aérea e recorte de placas. A segunda passagem reduziu a neblina e corrigiu as coordenadas de textura. As capturas em screenshots/v02 são do Godot, 960 × 540, Compatibility em Mesa llvmpipe, Xvfb. A visão aérea carrega detalhes extras e reduz a neblina para inspeção.

## Versão 0.3 • integração local

Comando `bash tools/test.sh` após importação, Linux x86-64 sem tela, Godot 4.7.2, avanço fixo a 120. [Logs](docs/qa-v03) e [capturas](screenshots/v03) da revisão do jogo em 1280 × 720, Xvfb, Compatibility, Mesa llvmpipe 25.0.7 com áudio Dummy. tests/screens.gd controla as posições e o clima para capturar as cenas do motor. O HUD de toque na captura é o modo de toque em PC. Testes de lógica sem tela não medem FPS de jogo.

| Série | Passaram | Objeto |
|---|---:|---|
| audio | 16 | PCM, rotação, carga, transientes |
| city | 16 | Rotas, piso, continuidade e estabilidade do corpo |
| gameplay | 33 | Inventário, provador, jornada, loja, mecânica, abastecimento, revenda, depósito e arquivo local |
| integration | 46 | Input sintético, saída a pé, câmeras, câmbio, eventos de impacto e poeira |
| physics | 68 | S15 de série e superfícies urbanas |
| rig | 21 | Suspensão visível, inspeção, vidro e deformação |

Total de 200 verificações, zero falhas. O Jolt registrou um aviso de saturação da fila em execução acelerada. O primeiro ensaio de troca entre gamepad e toque manteve a pressão sintética do gatilho. A preparação do ensaio agora zera os comandos antes de medir o toque isolado. O ensaio de remuneração com um passo longo revelou perda de segundos. A correção contabiliza o intervalo elegível antes de deduzir o tempo.

O teste de gameplay usa uma conta descartável, credita fundos de teste só depois de verificar a recusa por saldo insuficiente e posiciona os atores nos estabelecimentos para testar cada transação. Não mede uma jornada completa percorrida por um jogador. A telemetria de impacto e o piloto de teste não são certificação de segurança ou dinâmica real.

Arquivos v03 verificados fora da árvore. O executável Linux integrado iniciou e imprimiu TOKYO_READY. A assinatura v2/v3, alinhamento, manifesto e bibliotecas Android foram verificados. API mínima 24, alvo 36, arm64-v8a, armeabi-v7a e x86_64. A exportação Windows gerou executável com PCK incorporado. São verificações diferentes de um teste em hardware de destino.

## 0.4 • Transporte local

258 verificações executadas em oito suítes, sem falha nas asserções. [Resumo](docs/qa-v04/resumo.txt). Godot 4.7.2 Linux x86-64, sem janela e tempo fixo de 120 Hz, na mesma cidade. Continua aparecendo o aviso do limite de trabalhos internos do Jolt no ensaio acelerado de física. O tempo de CPU do veículo medido nesse ensaio não representa o custo do quadro inteiro. As medições de tempo variam com outras tarefas do computador.

- [Táxis](docs/qa-v04/taxi_suite.log) — 37 verificações, com quatro viagens, embarque no marcador, tarifa por setor, cancelamento, prioridade ao pedestre e respeito ao sinal. Viagens usam avanço explícito do relógio de tráfego, sem todos os pedestres concorrentes.
- [Pedestres e atendimento](docs/qa-v04/crowd_suite.log) — 19 verificações. Na janela diurna 130 residentes estavam fora de casa, contra 14 após o retorno noturno. O teste percorre os horários acelerando os passos e posiciona agentes específicos para provocar encontros. O deslocamento de equipes é lógico.
- [Comércio](docs/qa-v04/gameplay_suite.log) — 35 verificações, incluindo bloqueio de retirada antes da entrega pelo guincho.
- Imagens reais do Godot em screenshots/v04, capturadas por tests/social_views.gd em Linux, Mesa llvmpipe, 1152 × 648, hora e clima escolhidos pelo roteiro. A taxa de passos fixa do roteiro não mede FPS interativo.

Linux e Windows exportados com PCK incorporado. Os processos headless iniciaram TOKYO_READY 04 e encerraram normalmente em 90 e 100 quadros respectivamente. Windows sob Wine, sem comprovar uma máquina Windows nativa. Os três APKs de teste passaram em apksigner verify (v2/v3) e zipalign -c 4. O pacote org.tokyodrift.city aceita API a partir de 24 e aponta para 36. Instalação e execução no Android ainda em verificação. Nenhum teste físico nos celulares de referência até este marco.

## 0.5 • Servidor na cidade

283 verificações em nove suítes sem falhas de asserção ([resumo](docs/qa-v05/resumo.txt), [rede](docs/qa-v05/network_suite.log)). A advertência de trabalhos do Jolt ainda ocorre ocasionalmente no ensaio físico acelerado. A suíte de rede usou o mesmo plano e corpos físicos da cidade, dois pares de conexão e um diretório descartável de perfis. Entre os casos estão restauração da conta após expiração, compras concorrentes, tentativa repetida, duas chamadas de táxi, bloqueio de identidade errada, mudança de setor, umidade e parada após desconexão. No ensaio de desconexão o veículo passou de 3,11 m/s a menos de 0,01 m/s em 200 ticks.

### Carga local, sem renderização

Servidor e clientes em processos Godot diferentes na mesma máquina Linux. Cota de 4 CPUs e 32 GiB. Os clientes são conexões independentes no **mesmo gerador** de comandos, em caminhada no setor residencial inicial. Não há um processo gráfico por jogador. Por isso os dados não validam um servidor de produção com cem condutores. Corridas e negociação simultânea de múltiplos veículos não foram medidas nessa série.

O [primeiro ensaio](docs/qa-v05/carga-antes.log) falhou com 100 conexões e 7,57 atualizações por segundo no cliente mais lento. Acima de 40 jogadores os estados também ultrapassavam a MTU do ENet. Depois de reduzir os estados de pedestres e separar datagramas grandes, o [segundo ensaio](docs/qa-v05/carga-local.log) passou por todos os patamares sem aquele aviso. Intervalos de 12 s após conexão. As taxas de aplicação não incluem os cabeçalhos de transporte. O RTT máximo inclui o ingresso dos clientes. A taxa de ticks é estimada pela diferença de número do último tick recebido em relação ao tempo de relógio e pode oscilar em torno de 120.

| Pares conectados | Hz médios | Hz mínimos | RTT máx. (ms) | kB/s de entrada agregada |
|---:|---:|---:|---:|---:|
| 2 | 15,00 | 15,00 | 14 | 11,1 |
| 5 | 15,00 | 15,00 | 42 | 30,6 |
| 10 | 14,99 | 14,99 | 83 | 69,9 |
| 20 | 14,99 | 14,92 | 165 | 176,1 |
| 40 | 14,98 | 14,65 | 331 | 497,2 |
| 70 | 15,05 | 14,57 | 352 | 1.252,4 |
| 100 | 14,98 | 13,75 | 600 | 2.323,6 |

Em dois clientes com 70 ms de atraso no envio e probabilidade de descarte de 0,12 nos pacotes transitórios, houve 48 descartes, RTT máximo de 104 ms e 14,99 Hz recebidos. Teste de perturbação unidirecional de entrada, sem simular internet pública.

### Android

O APK x86-64 de 0.4 foi instalado pelo ADB em AVD Android 13, CPU emulada sem KVM, OpenGL via Mesa. O log registrou o início da camada nativa do Godot e, depois, falha de resposta do sistema e do processo antes da primeira cena. Em Android 11 com emulação integral e ANGLE, o serviço de pacotes foi interrompido pelo watchdog do sistema durante a instalação. Esses incidentes são inconclusivos quanto a aparelhos físicos.

### Dois clientes jogáveis

`bash tools/check_network.sh /tmp/dupla render` usou três processos reais no mesmo computador. Servidor efêmero, cliente motorista sem janela e observador Mesa llvmpipe a 1152 × 648. O servidor colocou ambos na concessionária para o roteiro. O motorista solicitou o teste ao estabelecimento, acionou o acelerador, freou e saiu após a parada. O observador recebeu os dois personagens, o S15 remoto e sua suspensão. O valor de compressão observado é de aproximadamente 107 mm na roda de índice 1, no momento de amostragem. O encerramento gráfico foi repetido após ajustar a liberação do gerador de áudio. Logs [servidor](docs/qa-v05/server.log), [motorista](docs/qa-v05/driver.log) e [observador](docs/qa-v05/observer.log). [Encontro](screenshots/v05/duo.png) e [carro à saída](screenshots/v05/two_car.png) são capturas diretas do jogo em execução. Não há chaves de acesso nesses registros.

## 0.6 • Comunicação e controles de rede

Godot 4.7.2, Linux x86-64, servidor e clientes na máquina da nuvem. [Onze suítes](docs/qa-v06/suites.log) passaram em 332 verificações sem janela. [A comparação do S15](docs/qa-v06/city_suite.log) repetiu os 600 passos e comparou 25.800 valores com o modelo ligado e desligado. Nenhuma diferença nessa amostra. Esse ensaio verifica isolamento da apresentação, sem estabelecer equivalência com medições de um carro físico.

- [39 verificações com três clientes ENet](docs/qa-v06/social_suite.log) cobriram proteção inicial, frase inválida, convites, grupos, chamadas, rádio de proximidade, silenciamento, denúncia e restauração de conta. O ensaio usa uma rampa de amostras sintetizadas. Não se testou a captura, inteligibilidade ou saída em um microfone ou alto-falante real.
- [Dez verificações de interface](docs/qa-v06/community_suite.log) percorreram o catálogo, as ações e os recibos do celular. [Repetição gráfica](docs/qa-v06/celular.log) em Mesa llvmpipe, 1280 × 720, áudio Dummy, com três capturas adicionais. [Contatos](screenshots/v06/contatos.png), [mensagens](screenshots/v06/mensagens.png) e [ligação](screenshots/v06/ligacao.png) são imagens diretas do viewport em Tōto Motors. UIDs de contas descartáveis de ensaio.
- Em duas de dez execuções aceleradas do ensaio de caminhada, uma janela sem recebimento de controles reduziu o deslocamento para cerca de 0,01 m. Após priorizar transições de controle e amostras periódicas no canal confiável, [dez repetições de 25 verificações](docs/qa-v06/movimento.log) deram aproximadamente 3,029 m cada. [Servidor, motorista e observador](docs/qa-v06/conducao.log) também passaram em processos separados.
- [Atraso bidirecional](docs/qa-v06/atraso.log) por 36 s, dois clientes, 70 ms e 0,12 de probabilidade de descarte dos pacotes transitórios em cada sentido. Média de 13,42 atualizações/s, mínimo de 13,39 entre os dois clientes, 119,77 ticks/s, RTT máximo de 173 ms. A perturbação de transporte é local e sintética.
- Android 13 emulado, AVD x86-64 sem KVM, 854 × 480. O APK 0.4 instalado chegou ao OpenGL ES 3.0 em SwiftShader 4.0. O programa SceneShaderGLES3 registrou excesso do limite de uniformes do fragmento (261) e o System UI deixou de responder. A versão ARM64 ainda precisa ser exercitada em aparelhos físicos.

### Carga estendida em 48d0ab1

O [ensaio de cinco minutos](docs/qa-v06/carga-300s.log) usou `bash tools/load_city.sh /tmp/long6 300 100`. O servidor e o gerador de clientes ENet compartilharam a máquina Linux com a emulação Android. Todas as 100 conexões de caminhada permaneceram ativas ao fim de 300,002 segundos. Média de 14,79 atualizações/s, mínimo de 14,70 entre os clientes, 118,61 ticks/s estimados e pico de RTT de 821 ms incluindo entrada. A taxa agregada de aplicação foi de 2.318,1 kB/s recebidos e 210,5 kB/s enviados pelo gerador. O maior pacote transitório observado no servidor teve 1.292 bytes. O ensaio não valida cem veículos, renderização ou condições de internet.

### Negociação • 0.6

A cidade atualizada passou em [379 verificações sem janela](docs/qa-v06/comercio-suites.log). A [suíte de três clientes](docs/qa-v06/market_suite.log) exercitou a concorrência na primeira aquisição da casa e na compra do mesmo carro, as reservas de táxi, a exposição, o cancelamento, a correspondência exata do preço e a transferência de mobília. A interrupção simulada entre dois arquivos foi recuperada e a segunda leitura manteve os mesmos saldos. O [roteiro pela interface](docs/qa-v06/trading_suite.log) concluiu compra, anúncio, proposta, aceite, transferência, revenda e retirada da pintura adquirida.

O primeiro ensaio gráfico interrompeu o processamento do segundo cliente ao salvar imagens. A sessão expirou e a proposta deixou de estar disponível. O roteiro agora atende o ENet dos participantes mesmo durante a captura. Outra execução simultânea identificou duas suítes na mesma porta de desenvolvimento. Os roteiros passaram a isolar portas por processo e verificar se o servidor abriu antes de conectar.

Na revisão social 48d0ab1, os três APKs gerados passaram em apksigner com v2 e v3 e no alinhamento zipalign. Os pacotes Linux e Windows via Wine iniciaram a cidade sem janela. O pacote Android x86-64 foi instalado pelo ADB em um Android 9 virtual sem KVM. Essas verificações se referem à revisão anterior à negociação.

[Execução gráfica final](docs/qa-v06/vendas.log) com dois clientes e Mesa llvmpipe, 1152 × 648, áudio Dummy, 17 verificações. A baia exibe o [S15 branco](screenshots/v06/inspecao.png), a [confirmação da proposta](screenshots/v06/proposta.png) e o [veículo recomprado](screenshots/v06/revenda.png) com as peças do roteiro. A taxa fixa de captura não mede desempenho.

## Cidade 0.6 • suportes das vias e voz em trânsito

[Registros reproduzíveis](docs/qa-v06/postes). Linux x86-64, Godot 4.7.2, Jolt a 120 Hz, sem renderização. Rodar `godot --headless --fixed-fps 120 -s tests/fixtures_suite.gd`. O ensaio lê as transformações realmente desenhadas no MultiMesh e lança um raio horizontal por suporte a 86 cm do chão. Em bed2afa faltaram as 284 colunas de iluminação, 240 de fiação e 320 de sinais. Seis de sete verificações falharam. Com as novas formas num corpo estático separado, as 844 sondas, os impactos frontal e deslocado e a passagem livre funcionaram. O centro do S15 a 13 m/s avançava até 4,108 m além do poste em (9,6 m, −142 m). Agora alcançou 2,238 m antes do poste e houve dano. A 2,4 m de distância lateral continuou passando até 4,108 m sem dano. Três trajetórias de choque representam as classes, sem cobrir toda combinação de ângulo e velocidade.

Os 68 registros de resultados físicos coincidiram linha por linha antes e depois da separação de colisores, inclusive os 25.800 valores com e sem malha. Um primeiro arranjo com as formas no corpo do piso alterava dígitos de ponto flutuante na aterrissagem e foi descartado. A execução final de `bash tools/test.sh` passou em 387 verificações de 14 suítes. O tempo por passo inclui a concorrência com um emulador e não caracteriza um telefone.

Três asserções sociais dependiam da chegada de um único pacote de voz em canal com perda permitida. A prova passou a enviar sequências de amostras sintéticas e verifica o descarte de um pacote atrasado após a mudança da chamada também no receptor. Três repetições adicionais de 40 verificações passaram. Houve aviso de esgotamento de tarefas Jolt em uma execução acelerada anterior e nenhum aviso equivalente na rodada final. Nenhum microfone ou voz real foi usado.

## Cidade 0.6 • dois condutores em Jolt

[Antes e depois](docs/qa-v06/condutores). Linux x86-64, Godot 4.7.2 sem tela, Jolt a 120 Hz. A suíte `godot --headless --fixed-fps 120 -s tests/motoring_suite.gd` inicia o servidor e dois pares ENet em Tōto Motors. Os pedidos de teste saem juntos. A autoridade posiciona os dois veículos no terminal para ensaiar impactos reprodutíveis. Os clientes controlam os pedais e recebem os estados de cada carro. Verificamos vagas separadas, rotação após contato deslocado, carro parado recebendo impulso, dano e alinhamento remotos, frenagem, ausência de infrações na pista, bloqueio de reposição em espaço ocupado, saída, reentrada e retomada da sessão.

Dois limites de energia falharam em 371a15f. A estimativa tratava o outro S15 como uma parede para cada participante. Para o choque entre corpos dinâmicos, o custo de deformação agora usa a massa efetiva normal do par, inclui os dois braços de alavanca e reparte o trabalho estimado em proporção à massa do outro corpo. O impulso continua a cargo do Jolt. O limite é a energia cinética inicial no referencial do centro de massa, sem energia rotacional inicial. A deformação é uma aproximação por zona e não uma calibração experimental de rigidez estrutural.

| Encontro no terminal | Orçamento do par | Estimativa anterior | Estimativa corrigida |
|---|---:|---:|---:|
| Frente deslocada 46 cm, 12 m/s por carro | 178.560 J | 654.627 J | 141.031 J |
| Traseira a 12 m/s, alvo livre em repouso | 44.640 J | 151.344 J | 33.285 J |

18/18 no ensaio de condutores. A soma dos picos de guinada no primeiro choque ficou em 3,986 rad/s antes e depois. As 68 linhas de resultados do S15 em condução individual, impactos em corpos estáticos e valoração das molas permaneceram idênticas. A rodada total passou em 405 verificações de 15 suítes. Jolt emitiu um aviso de fila de tarefas cheia durante a execução acelerada da suíte física com o emulador em paralelo. Um ensaio inicial também encontrou uma porta indisponível. A seleção de porta das suítes ENet agora consulta o sistema operacional.

## Distribuição 0.6 • 659ea8f

[Pacotes](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/v0.6.0-city) da branch builds em 27b5988. Nova cópia dos arquivos Git LFS conferida por SHA-256 ([lista](docs/qa-v06/SHA256SUMS)). Linux x64 e Windows x64 sob Wine abriram o mundo em modo sem tela durante 90 e 100 quadros. Os APKs universal, ARM64 e x86-64 tiveram assinatura, alinhamento e informações de pacote verificados. Android API mínima 24, alvo 36, versão 0.6.0 código 4. O download padrão é o ARM64 de depuração.

[Execução Android de diagnóstico](screenshots/v06/android/README.md) em API 28 x86-64. O primeiro ensaio com áudio emulou a inicialização do motor e teve interrupções da interface do sistema, sem imagem da cidade. Na execução de diagnóstico com áudio desativado e limite de 15 FPS, o Android exibiu a escolha de personagem, o botão de entrada funcionou e a caminhada respondeu ao toque. A API OpenGL ES 3.1 do emulador precisou recompilar um shader em cache. Não foi testado em hardware ARM.

## 0.7 • protocolo local 7

[Registros](docs/qa-v07/rede) e [procedimento](docs/multiplayer.md). Na retomada, a rodada de 16 suítes passou em 419 verificações. O ensaio complementar em três processos registrou a entrada dos dois jogadores, o veículo na visão do observador, uma partida de 10,05 m e o desembarque. As 68 linhas de métricas da física coincidiram com o registro de 659ea8f após remover espaços finais. Ambiente Linux x86-64, Godot 4.7.2, Jolt a 120 Hz, CPU virtual AMD EPYC com quota de quatro núcleos, sem janela e sem renderização.

Em teste específico com 14 condutores, o pacote contendo o estado próprio e dez réplicas ocupou 1.296 bytes. O ensaio anterior de largada assíncrona teve dois carros danificados enquanto outros entravam. Num novo ensaio todos os condutores aguardaram o primeiro estado antes de acelerar. Estes resultados usam a largada sincronizada. Em 15 s no protocolo 6 com 40 condutores a taxa média de simulação foi de 100,25 passos/s, com recepção agregada de 5.762,1 kB/s. Com o protocolo 7 foram 114,08 passos/s e 1.090,7 kB/s. O primeiro ensaio do executável de teste Linux alcançou 115,15 passos/s com 40, mas só 66,64 com 70. Um emulador estava em execução durante as primeiras medições. As taxas variam com a carga da máquina e não foram obtidas com clientes gráficos individuais.

Repetição do executável Linux sem o emulador, com 14 segundos por patamar. As etapas com 2, 5, 10, 20 e 40 carros passaram. Com 40, a média foi de 119,99 passos/s e o menor recebimento de veículos foi de 13,36 Hz. Com 70, foram 90,86 passos/s e 11,36 Hz. A etapa de 70 foi reprovada pelo limiar de 108 passos/s. Nenhuma lataria danificada. A progressão parou antes de 100 carros. A meta de produção segue aberta.

## 0.7 • visitas, vitrines e caixa

Godot 4.7.2 em Linux x86-64, cidade completa. [18 suítes](docs/qa-v07/lojas/suites.log) passaram nas 458 verificações. [Reprodução do relato URB-03](docs/qa-v07/lojas/) com seis endereços, atendimento simultâneo limitado a uma pessoa por caixa e um ensaio de portas com dois clientes. No ensaio gráfico [registrado pelo Godot](docs/qa-v07/lojas/capturas.log), com Mesa llvmpipe 25.0.7 a 1152 × 648 no Alto, os seis visitantes saíram com a sacola. A [captura inicial](screenshots/v07/lojas/caixa-inicial.png) evidenciou que o balcão ocultava parte do atendente. Esta captura a 10 quadros/s simulados não mede o desempenho gráfico.

Os 68 resultados da física do S15 em 10.172 passos foram idênticos aos de 66b8e74, incluindo rolagem de 2,272°, deriva sob freio de mão de −15,452° e carga traseira de 3.653,98 N por roda em aceleração. O motor emitiu um aviso de saturação das tarefas internas do Jolt nos ensaios acelerados de postes e física. Ambos acabaram sem falhas. O tempo máximo por passo não é garantido em hardware alvo.

### 0.7 • provador e expositores

Em Linux x86-64, Godot 4.7.2, simulação Jolt a 120 Hz, a rodada após ajustar a altura visual do balcão passou nas [476 verificações em 19 suítes](docs/qa-v07/lojas/retail.log). O ensaio com três processos confirmou a viagem de 10,05 m, réplica e desembarque. O script `python3 tools/compare_city.py docs/qa-v07/lojas/retail-physics.log --plan-at 0f1d83a` confirma as mesmas 68 métricas do S15, 2.699 volumes, 140 trechos e 80 nós. Uma tentativa de rebaixar a colisão alterou quatro medições e foi descartada. O balcão manteve a colisão original com vitrine de vidro acima da base. [Capturas](screenshots/v07/lojas/).

## 0.8 • áudio do S15

[Ensaio do porto](docs/qa-v08/audio/) em Godot 4.7.2, Linux x86-64, Jolt 120 Hz, áudio a 22.050 Hz. Nos mesmos 480 pontos do percurso, a versão 0f1d83a e a integração modular produziram CSV idêntico. A marcha lenta estabilizou a 850 rpm. A segunda marcha entrou no passo 621. Houve desaceleração com torque negativo e 8,48 s com ângulo de deriva acima de 10° e velocidade maior que 4 m/s. Pico digital de 0,706 sem recorte nas 352.800 amostras. O ensaio de cena com Mesa llvmpipe encontrou sete bancos carregados e três emissores ativos. O modo de duas fontes foi exercitado na máquina Linux. Faltam medições acústicas no carro real e de desempenho dos alto-falantes em Android físico.

## 0.8 • Suave

[25 verificações com imagem](docs/qa-v08/suave/godot.log) em Godot 4.7.2, Linux x86-64, OpenGL Compatibility por llvmpipe, 1152 × 648. O pneu registrou piso molhado no modo Suave, com chuva invisível. Atuaram os painéis e a deformação dianteira. O teste de alternância devolveu névoa e reflexos ao Alto. O filtro de partículas preservou fragmentos e faíscas. A comparação de chamadas de desenho é específica dessa câmera e não equivale a taxa de quadros.

[Regressão sem janela](docs/qa-v08/suave/headless.log) com as mesmas 68 métricas do S15 e o mesmo plano de colisões. Em execução acelerada simultânea à gravação do porto, o Jolt aguardou espaço na fila de tarefas. As verificações passaram.

## 0.8 • AssenstV1, carrocerias

Godot 4.7.2 em Linux x86-64 na nuvem, simulação 120 Hz, headless. 23 suítes, 564 verificações aprovadas. Inclui 41 verificações do salão e ajuste da carroceria e 11 de autoridade do servidor, troca de modelo e revenda entre dois clientes. Um servidor e dois clientes em três processos locais confirmaram entrada, movimento observado e saída. [Logs e comparação](docs/qa-v08/frota/). A comparação com a física anterior preservou 68 resultados e o plano de 2.699 colisores. As quatro carrocerias novas produziram 22.750 valores idênticos por modelo ao S15 no ensaio com 650 passos. Erro máximo nos pivôs importados abaixo de 0,34 mm no teste estático. [Capturas da loja e da rua](screenshots/v08/frota/). Sem medição de desempenho nos aparelhos de referência.

## 0.8 • issues 2 e 3, derrapagem V7 e câmera

Godot 4.7.2, Linux x86-64, física de 120 Hz, 25 suítes headless com 586 verificações aprovadas. [Logs](docs/qa-v08/v7/). Os mesmos comandos de condução em Kai produziram leituras idênticas em 480 quadros antes e depois, com pico de 83,65 km/h, troca para a segunda, 8,48 s acima de 10° de deriva e frenagem. Os 68 resultados da suíte física e o plano de colisões ficaram iguais.

Na comparação das misturas entre 8 e 14 s, a contribuição estimada dos pneus passou de −20,42 para −23,51 dBFS RMS. O centroide caiu de 1.674 para 757 Hz. A energia acima de 2 kHz caiu 10,59 dB. A contribuição foi estimada pela diferença de cada saída com a tomada sem derrapagem, após o limitador. A audição foi feita sobre trechos PCM do jogo, sem medição em alto-falante de celular. A comparação por canal confirmou amostras iguais de motor e escapamento com a derrapagem ligada e desligada. Os primeiros 1,5 s de marcha lenta coincidiram amostra por amostra com 0cc79d1.

Na transição da órbita à perseguição perto de 82 km/h, a interpolação anterior seguia uma reta até uma posição fixa da rua. Em 16:9, a caixa de enquadramento excedeu o quadro em 9 das 480 leituras. O maior deslocamento radial em 1/30 s era 71,46 cm. Com a interpolação em arco em torno do centro móvel, foi 2,56 cm e a caixa inteira ficou dentro dos 480 quadros simulados. A 10 km/h, a distância foi 6,06 m e a margem mínima nesse quadro foi 7,74%. O teste mede o envelope geométrico, sem incluir cobertura por HUD, fumaça ou obstáculos. O afastamento livre depende da velocidade. Um obstáculo real ainda pode encurtar o braço para impedir que a câmera atravesse uma parede.

### 0.8 • Reto Tokio

Em Linux com Godot 4.7.2, [47 verificações de frota](docs/qa-v08/frota/reto.log) e [11 de negociação](docs/qa-v08/frota/reto_net.log) passaram. A trajetória do Reto coincidiu em 22.750 valores com o S15 durante a sequência de teste. A distância máxima entre o pivô visual e o cubo foi de 1,55 mm, arredondada para cima. [Frente](screenshots/v08/frota/retof.jpg) e [traseira](screenshots/v08/frota/retor.jpg) no Godot em Alto, 1280 × 720, Mesa llvmpipe.

### 0.8 • HUMAN

Em Linux, Godot 4.7.2, 120 Hz, [653 verificações em 27 suítes](docs/qa-v08/human/regressao.log) passaram. [Personagens e balcão](docs/qa-v08/human/wardrobe_suite.log) e [11 verificações de rede](docs/qa-v08/human/wardrobe_net_suite.log) incluíram as duas bases, preços, recusa por saldo insuficiente, persistência da roupa em viagem e comunicação do visual. O ensaio separado com [três processos locais](docs/qa-v08/human/tres-processos.log) passou. [Comparação com b5fad65](docs/qa-v08/human/physics-match.log) sem diferença nos 68 resultados do S15 e na planta da cidade. [Capturas em Alto](docs/human.md) em Mesa llvmpipe com o jogo executando. Android físico pendente.

## 0.8 • assistência e circulação

Em 684217c, no cruzamento de (65, −112), o morador ficou invisível até o fim do atendimento e a testemunha saiu em 4,59 s. Repetindo a mesma aproximação, o contato ficou coerente com a frente do carro, a 2,266 m do centro. Houve uma pausa de 0,65 s e o morador reapareceu em segurança na calçada. A testemunha permaneceu até o fim do chamado aos 24,5 s. Houve um único débito de F$ 28. A equipe continua sendo representada por um estado e uma rota. A [captura do jogo](screenshots/v08/urb02/apoio.png) mostra a espera.

Rodar `godot --headless --fixed-fps 120 -s tests/assistance_probe.gd` em Linux com Godot 4.7.2. Com janela, passar `-- /tmp/apoio` para capturar a cena. O teste com dois clientes simulou indisponibilidade prolongada de atendimento e o encerramento de outro chamado. Em duas direções, obstáculos nos passeios incluíram três tipos de suportes e um carro parado. Houve espera e retomada na travessia. Isso não garante toda combinação de obstáculos ou pedestres. [Registros](docs/qa-v08/urb02) de 677 verificações em 29 suítes, rede em três processos e igualdade de 68 resultados do S15 e da planta com 684217c.

## 0.8 • câmera na cidade

[CAM-01, método e registros](docs/qa-v08/camera). Os dois caminhos de execução reproduziram 13 falhas em 86fb45e e passaram nas 25 verificações depois. O teste projeta a envolvente sobre a tela, mede a distância ao foco e testa a lente nos colisores da cidade. [Comparação visual do poste e do túnel](screenshots/v08/camera).

## 0.8 • rodas, colisões e suspensão

[Diagnóstico de contato](docs/qa-v08/rodas) e [capturas no meio-fio e na rampa](screenshots/v08/rodas). Passaram 738 verificações em 31 suítes e o ensaio com servidor e dois clientes em três processos. Os 68 resultados do S15 e a planta coincidiram com 86fb45e. Inclui 844 suportes consultados e impactos dinâmicos em três modelos de suporte. A revisão é parcial para contato entre aros grandes e guias. A rede não envia a geometria de contato aos observadores.

### Controle a pé antes de aplicar as novas animações

Godot 4.7.2, Linux x86-64, Jolt a 120 Hz, cidade principal. [22 verificações de entrada e salto](docs/qa-v08/personagens/foot_controls.log), [4 de rede](docs/qa-v08/personagens/foot_net.log) e [46 de integração](docs/qa-v08/personagens/integration.log) passaram. Os eventos de tela foram injetados no controlador e valem como teste de lógica. A validação de ergonomia em tela física continua pendente. A zona morta radial é de 10%. A velocidade chega a 1,89 m/s a 65% e 4,74 m/s no limite. A desaceleração após soltar passa pela caminhada. Nos dois perfis o voo durou 105 passos sobre o plano do porto com pico próximo de 95 cm. O tempo de absorção variou de 0,18 a 0,30 s segundo a velocidade. Quatro transmissões repetem a borda do comando de salto no segundo bit do campo de corrida. O servidor verifica o apoio e executa um só impulso. Usar as mesmas revisões de cliente e servidor.
