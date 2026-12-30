# Revisão de derrapagem antes da troca dos jogadores

As [imagens](../../../screenshots/v08/derrapagem) usam o mesmo percurso e controles em 4e8d39e e nesta revisão. O ensaio executa a cena principal no porto. Godot 4.7.2, Linux x86-64, Mesa llvmpipe, 120 Hz de física. A captura em passo fixo de 30 quadros por segundo não mede o desempenho do aparelho.

O teste mede a distância horizontal à partícula recente mais próxima em cada roda traseira com trabalho dissipado acima de 12 kW durante pelo menos 12 passos, a mais de 10 m/s. Com o limite de 49 cm no Alto, [604 de 1.878 amostras](before.log) ultrapassavam o limite. [Depois](post.log) nenhuma ultrapassou, com máximo de 37,72 cm. [Baixo](low.log) usa um limite próprio de 91 cm com 48 partículas. Em modo sem vídeo foram [628](before120.log) e [zero](after120.log). O relógio visual mudou para o passo físico. O contato é uma medida da emissão, não uma garantia de densidade em todo ângulo de visão.

A borracha agora desaparece gradualmente entre 11 e 16 segundos e também ao se aproximar do limite de 768 segmentos. O teste da opacidade aos 13,5 s lê o último segmento em OpenGL. Fragmentos têm prioridade no limite compartilhado de 160 partículas. O ensaio de saturação injeta oito fragmentos e o último bloco força amostras de contato no ar, molhado e cascalho após o percurso. Os 15 testes OpenGL passaram. O ensaio em modo sem vídeo omite a leitura de cor.

[Controle de áudio](audio.log) gerado antes do novo pedido de ajuste fino. As duas saídas de 16 segundos reproduzem os PCM da revisão V7 byte a byte, com e sem a contribuição de derrapagem. A análise espectral compara com o áudio pré-V7. A trajetória de 480 quadros permaneceu igual. O ajuste seguinte deve usar este controle como referência.

```sh
godot --headless --fixed-fps 120 --script tests/smoke_suite.gd
godot --audio-driver Dummy --fixed-fps 30 --resolution 1280x720 --script tests/smoke_suite.gd -- /tmp/alto
godot --audio-driver Dummy --fixed-fps 30 --resolution 1152x648 --script tests/smoke_suite.gd -- /tmp/baixo 0
```
