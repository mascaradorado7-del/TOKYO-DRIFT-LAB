# CAM-01 • oclusões na cidade

Em 86fb45e, o raio central encolhia o braço da câmera até o ponto de impacto menos 23 cm. Enquanto houvesse obstáculo, a distância podia diminuir e ficava presa ao menor valor mesmo com espaço crescente. Ao girar sobre um poste, o centro da lente podia permanecer livre enquanto a borda já entrava no suporte.

A correção fica em controls. Um corredor se estreita progressivamente para medir quanto elevar a câmera. O teto limita a altura. Uma esfera protege a lente durante a mudança de ângulo. A projeção de oito cantos da envolvente do S15 limita o zoom nos espaços apertados. A câmera volta gradualmente. A transformação nominal segue separada da correção para evitar aplicar a elevação duas vezes ao trocar de vista. Em acompanhamento habitual com pista livre, o corredor requer uma consulta. O modo elevado também consulta a laje. A busca tem no máximo sete subdivisões.

| Cenário | Posições | Cortes antes | Cortes depois | Obstruções antes | Obstruções depois |
|---|---:|---:|---:|---:|---:|
| Saída junto ao poste | 205 | 160 | 0 | 0 | 0 |
| Parede sob a laje | 20 | 20 | 0 | 0 | 0 |
| Órbita a 30 Hz | 120 | 9 | 0 | 2 | 0 |
| Órbita a 60 Hz | 240 | 20 | 0 | 2 | 0 |
| Elevada no túnel | 73 | 0 | 0 | 2 | 0 |
| Elevada sob o viaduto | 73 | 0 | 0 | 0 | 0 |
| Órbita baixa no túnel | 500 | 209 | 0 | 15 | 0 |
| Total | 1.231 | 418 | 0 | 21 | 0 |

Corte significa que ao menos um canto sai do quadro 16∶9. Obstrução indica colisão com uma esfera de 11 cm na câmera ou obstáculo na linha até o foco. As condições são independentes e podem coexistir. A maior mudança do braço na órbita de 60 Hz caiu de 2,528 m para 0,245 m por amostra. No trajeto livre do porto o [teste de troca de vista e deriva](porto.log) continua passando.

## Reprodução

Linux x86-64, Godot 4.7.2, Jolt 120 Hz. O ensaio estacionário avança a câmera com intervalos controlados, inclusive 30 e 60 Hz, e a saída usa deslocamento do corpo rígido. As posições amostradas não representam 1.231 imagens gravadas nem uma medição de FPS. Para repetir a referência, copiar apenas tests/occlusion_suite.gd para uma cópia de 86fb45e já importada.

```sh
godot --headless --fixed-fps 120 --script tests/occlusion_suite.gd
godot --audio-driver Dummy --fixed-fps 15 --resolution 1152x648 --script tests/occlusion_suite.gd -- /tmp/cam
```

| Caminho | 86fb45e | Com a correção |
|---|---|---|
| Sem janela | [13 falhas](antes.log) | [25 verificações passaram](depois.log) |
| OpenGL via llvmpipe | [13 falhas](antes-gl.log) | [25 verificações passaram](depois-gl.log) |

[Capturas do jogo](../../../screenshots/v08/camera). Os limites cobrem o S15 nesta matriz de testes. Não garantem visibilidade de cada pixel em colisões compostas, telas de outros formatos ou com peças já desprendidas.
