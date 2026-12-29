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
