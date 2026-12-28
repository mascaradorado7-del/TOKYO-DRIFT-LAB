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
