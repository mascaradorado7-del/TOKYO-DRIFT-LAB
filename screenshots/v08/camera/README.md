# Visibilidade do S15 • revisão da V8

Estas quatro imagens saíram da cena de Tóquio no Godot 4.7.2, no modo Alto a 1152 × 648. A coluna da esquerda usa o código de 86fb45e. A da direita usa a revisão de controls/camera.gd e controls/view_clearance.gd no mesmo commit destas imagens. O teste reposiciona o carro na cidade e usa a câmera do jogo.

| Local | Antes | Depois |
|---|---|---|
| Poste, saída de (6,95 m, −142 m) | ![A janela traseira cobre o quadro](poste-antes.png) | ![O S15 inteiro e o obstáculo](poste-depois.png) |
| Túnel, centro do carro a 2,67 m da parede | ![Carro cortado](tunel-antes.png) | ![Câmera abaixo da laje](tunel-depois.png) |

A elevação é intencional onde há pouco espaço para recuar. O ângulo se normaliza quando o caminho abre. A pintura branca estoura ao sol nesta versão. A avaliação de materiais e iluminação pertence à cena piloto separada da [issue 4](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/issues/4).

[Resultados, método e limites](../../../docs/qa-v08/camera)
