# Áudio por componente • SR20DET

O jogo usa uma biblioteca original de 31 WAVs sintéticos mono PCM16 a 22.050 Hz. A síntese serve para ouvir a resposta dos comandos do carro. Ainda falta comparar o timbre com gravações autorizadas de um Silvia de fábrica. Não há música.

## Instalação e substituição

O recurso `Audio/Vehicles/silvia_s15.tres` define as sete categorias, o catálogo permitido em cada uma e os vínculos com a oficina. Os arquivos dentro de Engines, Exhausts, Turbos, Transmissions, Brakes, Tires e Impacts contêm o ganho em dB, o ajuste de timbre, a duração da transição, a procedência, o tipo e as referências de amostras. Cada veículo pode fornecer outro conjunto por `sounds.mixer.rack.configure(recurso)`. As pastas de outros motores ainda não contêm bancos sonoros.

1. Duplique o perfil mais próximo. Informe a categoria, nome, origem e arquivos. O importador de amostras exige PCM16 mono sem compressão. Use `python3 tools/synthesize_vehicle.py` com NumPy para regenerar somente os arquivos originais do projeto.
2. Para motor e escape, alinhe o mesmo ponto do ciclo e inclua apenas ciclos inteiros de 720°. Ordene as âncoras de RPM e forneça a mesma quantidade de amostras sob carga caso use essa camada. Use um loop por tipo de pneu ou freio. Transmissão exige o evento `shift`, turbo usa `release`, impactos usam `steel`, `bump` e `glass`.
3. Cadastre o caminho como texto no catálogo do veículo. A opção mecânica instala o ID correspondente automaticamente. Para simular outro conjunto no editor ou em uma nova oficina, use os IDs das categorias nos dados de equipamento. Também é possível selecionar uma prévia com `rack.select("exhaust","resonant")` e desfazê-la com `rack.select("exhaust","")`. A oficina atual vende ECU, compostos e freios com efeitos acústicos. As demais combinações podem ser exercitadas no teste de componentes.
4. Confira `tests/audio_parts_suite.gd` e `tests/audio_suite.gd`. Se uma peça for inválida, o conjunto em uso continua tocando e a causa fica em `rack.failure`.

## Caminho do sinal

O áudio lê RPM, carga, acelerador, corte, partida, pressão normalizada da turbina, velocidade, marcha, trabalho dissipado nos quatro contatos, superfícies, ABS, suspensão e danos. A fase do virabrequim atravessa as trocas de faixa. O mixer interpola amostras por posição fracionária, combina regimes e carga gradualmente e conserva o banco anterior durante a troca. Choques e engates em curso terminam na amostra que os iniciou.

A reprodução 3D usa até três emissores para frente, escapamento e piso. No perfil móvel, piso e escapamento compartilham a segunda fonte. O limite de distância é 74 m. O cache mantém até 12 perfis além das referências que ainda estão em uso. Até seis transientes podem tocar simultaneamente. O carregamento durante a partida é assíncrono. A captura offline aguarda as referências para produzir uma faixa contínua, antes da espacialização.

## Reprodução do ensaio

Com o projeto importado pelo Godot 4.7.2, use uma pasta de destino vazia.

```sh
godot --headless --fixed-fps 120 -s tests/audio_parts_suite.gd
godot --headless --fixed-fps 120 -s tests/audio_suite.gd
godot --fixed-fps 30 --resolution 1280x720 -s tests/audio_run.gd -- /tmp/tokyo-s15
```

O terceiro comando executa o S15 na cidade, envia comandos a 120 Hz e grava PNG, CSV e WAV. Com `--headless` grava só os dois últimos. O roteiro usa o teste da concessionária e um reposicionamento inicial no terminal. A velocidade inicial é zero. Todo o movimento posterior é físico. Veja [telemetria e medições](qa-v08/audio/).

[Baixe o vídeo com duas faixas de áudio](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/blob/022db951c33e1a76d72cb1c5fbc29274de6b8831/TOKYO-DRIFT-S15-Audio.mp4?raw=true). Acesso privado. As imagens são do S15 de 84058c8 no terminal. O MP4 tem 480 quadros a 30 fps, 1280 × 720, sem música. Alterne as faixas no reprodutor. A primeira usa o banco modular, a segunda usa a síntese de 0f1d83a com os mesmos comandos. É uma comparação da saída do gerador antes da espacialização 3D, sem captura de microfone. [Verificação após baixar o arquivo de Git LFS](qa-v08/audio/video-verificado.log).

## Derrapagem V7 e comparação com 0cc79d1

Em Configurações → Áudio, **Derrapagem** alterna entre 100, 75, 50, 25 e 0% do ganho do perfil. A opção local é independente do volume geral. O motor, o escapamento, o sopro do turbo, as marchas, a rolagem, as colisões e os freios continuam com seus próprios ajustes. O uso da opção não toca nos parâmetros físicos.

A referência entregue já trazia a volta de 16 s com o motor. O arquivo original não é tocado como efeito. O conversor usa o intervalo de 7,5 a 14 s com atrito sustentado. Ele estima quanto da tomada sem derrapagem sobrevive em cada banda, subtrai a parte coerente, reduz os resíduos de linhas harmônicas e faz uma união de 1/3 de segundo com ganhos de potência complementar. É uma separação aproximada. Não é possível recuperar perfeitamente cada fonte a partir de uma mistura.

O PCM obtido tem 135.975 amostras. Os perfis de rua, esportivo e de chuva compartilham esse recurso e definem seus próprios skid_db e skid_pitch. A energia de deslizamento medida nas rodas governa o ganho. A velocidade e o atrito controlam uma pequena variação de leitura, com fase contínua entre derrapagens. A antiga senoide aguda e a contribuição adicional de rolamento por deslizamento foram removidas. A rolagem normal continua usando os bancos originais. Não foram acrescentados emissores 3D. A importação do WAV usa compress/mode=0.

Para reproduzir com Godot 4.7.2, NumPy e SciPy, use o WAV original fora do repositório. O primeiro comando usa o recurso já adaptado e silencia apenas a derrapagem. O segundo recusa um original diferente, uma referência fora de sincronia ou silenciosa.

```sh
godot --headless --fixed-fps 30 --script tests/audio_run.gd -- /tmp/sem-atrito --no-skid
python3 tools/extract_slide.py /dados/original-v7.wav /tmp/sem-atrito/sr20.wav
godot --headless --import
godot --headless --fixed-fps 30 --script tests/audio_run.gd -- /tmp/atual
python3 tools/compare_v7.py /tmp/anterior /tmp/atual /tmp/sem-atrito
```

Para obter /tmp/anterior, use um checkout separado de 0cc79d1, acrescente tests/camera_meter.gd desta revisão e instancie o observador como no início de tests/audio_run.gd. Execute a mesma tomada de 30 fps. O ensaio anterior conserva a trilha original do vídeo de áudio em amostras idênticas. [Sinais, telemetria, controles e enquadramento](qa-v08/v7/).

### Vídeo com a nova derrapagem

[Download do MP4 de 16 s](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/blob/2bf21ef48b5cd27cea0435c784afbd8dddc58b85/TOKYO-DRIFT-S15-V7.mp4?raw=true) em Git LFS, acesso privado. A primeira faixa é a V7. No VLC, use Áudio → Faixa de áudio → Pneus anteriores para alternar sobre as mesmas imagens. Som direto do gerador do jogo, antes da espacialização, sem música. Imagens da correção b5fad65 no Godot 4.7.2 em Linux, Alto, renderização por software, 1280 × 720, relógio de captura fixo em 30 fps. A gravação mede o enquadramento e a saída sonora. A taxa de captura não mede o desempenho de um aparelho.

O carro chega a 83,65 km/h e passa 8,48 s com ângulo de deriva superior a 10°. A tomada gráfica e o teste sem janela geraram exatamente o mesmo PCM e o mesmo CSV de condução. O medidor antigo registrou um ciclo extra na saída do renderizador. A comparação usou os quadros 0 a 479 do filme. O medidor agora encerra a escrita ao chegar ao limite solicitado. [Verificação do vídeo e da cópia baixada](qa-v08/v7/video.log).

| Antes, quadro 407 | V7 e câmera corrigida, quadro 407 |
|---|---|
| ![Antes](../screenshots/v08/v7/antes-0407.png) | ![Depois](../screenshots/v08/v7/0407.png) |

[Arrancada perto de 10 km/h](../screenshots/v08/v7/0090.png) · [Derrapagem no porto](../screenshots/v08/v7/0286.png)
