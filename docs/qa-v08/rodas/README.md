# Rodas, suspensão e contato com o solo

[Antes e depois em imagens reais](../../../screenshots/v08/rodas). Referência 86fb45e, Linux x86-64, Godot 4.7.2 com Jolt a 120 Hz. A revisão de câmera 0a49aae não muda o programa físico. As evidências abaixo comparam a geometria de renderização na cidade.

## Reprodução

Em cada cópia já importada do jogo, usar os mesmos três scripts deste commit. O argumento do primeiro é opcional e serve para obter os dados binários para comparação.

```sh
godot --headless --fixed-fps 120 -s tests/tread_suite.gd -- /tmp/tpost.bin
godot --audio-driver Dummy --fixed-fps 10 --resolution 1152x648 -s tests/tread_views.gd -- /tmp/guia
godot --audio-driver Dummy --fixed-fps 10 --resolution 1152x648 -s tests/ramp_views.gd -- /tmp/rampa
```

A roda esquerda dianteira se aproxima do meio-fio em x = −9 m na rua z = −21 m, com velocidade inicial de 4 m/s. Para cada uma das seis carrocerias o ensaio avalia o raio em 720 direções e a posição dos vértices em 58 instantes junto à borda. Mede a maior distância **vertical** abaixo do topo, apenas no lado em que há concreto. É uma medição de vértices, não de volume. A sonda usa os parâmetros do material ativo e recalcula a transformação do shader na CPU. As capturas OpenGL complementam o ensaio. Os scripts registram o centro da roda igual nas duas versões.

| Carroceria | Borracha antes (mm) | Depois (mm) | Aro rígido (mm) |
|---|---:|---:|---:|
| S15 de série | 98,34 | 2,09 | 0,00 |
| E30 | 93,21 | 1,12 | 0,00 |
| Stingray | 103,24 | 34,15 | 28,24 |
| S15 V1 | 85,59 | 0,69 | 2,99 |
| Reto | 98,34 | 13,82 | 8,92 |
| Interceptor | 82,28 | 24,40 | Malha única |

O contato rígido ocorre na aproximação entre as três sondas existentes, especialmente com aros grandes. O sensor adicional de esfera usa a quina física e a tangente para a flexão visual da borracha no material. O material original retorna quando livre. Não se move o aro, o cubo ou a carroceria para esconder a interseção. A tolerância testada é de 7 mm de penetração extra sobre o envoltório circular de cada aro. No Interceptor a roda é uma malha única. Nesse caso o núcleo de 246 mm é uma hipótese visual, sem medição de um aro separado. Persistem os resíduos da tabela. A correção integral dos aros exige nova decisão sobre as proporções ou o modelo de contato. A flexão precisa da telemetria de contato local. As réplicas que só recebem curso e ângulo não têm esse dado.

Na rampa do terminal, partida a 19 m/s, a maior penetração no pouso caiu de 45,85 para 3,03 mm. Com os dois eixos chegando a 185 mm de curso, não houve erro maior que 0,1 mm na ligação entre cubo, mola e amortecedor. Em 690 amostras de rodas sem contato, nenhuma permaneceu deformada. A antiga sombra horizontal cortava o carro. A projeção atual usa os apoios disponíveis e some no salto. Em 392 contatos, o desvio máximo frente à folga de 9 mm caiu de 347,77 mm para menos de 0,01 mm. Uma superfície plana continua aproximando pisos não coplanares.

[Antes](antes.log) e [depois](depois.log) mostram 8 falhas iniciais e depois 36 verificações sem falha. [Trajetórias](trajetoria.log) iguais byte a byte nos seis carros, 239 passos e dez grandezas por passo, total de 14.340 valores de 32 bits. O teste inclui posição, dois ângulos, velocidades linear e angular, carga, giro, curso e deslizamento. Ver também as [capturas iniciais](capturas-antes.log) e [finais](capturas-depois.log).
