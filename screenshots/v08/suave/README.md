# Suave • teste visual na cidade

[Godot 4.7.2, 1152 × 648, Mesa llvmpipe, Linux x86-64](../../../docs/qa-v08/suave/godot.log). O teste usa uma câmera fixa, a mesma pista e o mesmo S15. A chuva continua ativa no simulador. A hora e a chuva da renderização são fixadas no ensaio, enquanto a tela de preferências mostra o relógio da conta temporária.

| Alto | Suave |
| --- | --- |
| ![Noite chuvosa](alto.png) | ![Luz neutra e sinalização](suave.png) |
| ![Preferência selecionada](menu.png) | ![Dano na dianteira](colisao.png) |

A última captura usa o sinal de impacto com 52 kJ para isolar o efeito visual. Os testes de condução verificam os impactos por contato físico separadamente. Para repetir, execute `godot --fixed-fps 10 --resolution 1152x648 -s tests/smooth_suite.gd -- /tmp/suave`. Estes são quadros de validação, sem medição de FPS em aparelho.
