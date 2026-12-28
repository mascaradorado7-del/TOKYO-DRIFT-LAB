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
