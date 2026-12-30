# S15 na guia e na rampa

Os pares mostram o mesmo instante, carro, enquadramento e cenário do Godot. À esquerda está 86fb45e. À direita está a revisão visual das rodas no commit destas capturas. Modo Alto, MSAA 4×, OpenGL a 1152 × 648. [Método, medidas por carro e limites](../../../docs/qa-v08/rodas).

| Local | Antes | Depois |
|---|---|---|
| Guia de 12,6 cm | ![A quina entra na lateral do pneu](guia-antes.png) | ![A lateral do pneu acompanha a quina](guia-depois.png) |
| Vista mecânica | ![Guia vista sem carroceria](inspecao-antes.png) | ![Aro e suspensão no mesmo ponto](inspecao-depois.png) |
| Rampa do porto | ![Uma linha escura cruza a roda traseira](rampa-antes.png) | ![Sombra de contato sob as rodas](rampa-depois.png) |

A guia é um caso extremo. A simulação usa três raios por roda e permite uma compressão visual muito grande da borracha logo antes de subir o degrau. A nova projeção local aproxima a superfície do pneu à borda, conservando a trajetória e o curso da suspensão.
