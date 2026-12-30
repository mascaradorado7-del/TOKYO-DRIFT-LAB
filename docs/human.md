# Personagens HUMAN e provador

A escolha inicial define qual das duas bases HUMAN o jogador usa. Moradores próximos reutilizam essas mesmas bases com paletas e combinações diferentes. Cada personagem tem seu próprio esqueleto, mesmo quando compartilha a malha com outra pessoa. O uniforme e as máscaras dos arquivos recebidos estão disponíveis para as duas bases.

## Experimentar na cidade

Entre em uma das lojas Yokaze entre 06h e 18h. Aproxime-se do balcão. Da esquerda para a direita há Gala, Oni, Sorriso e Metrô. Use o comando de interação ao ver o nome no HUD. Também é possível abrir o catálogo no interior da loja. A prévia usa o personagem atual. Cancelar ou esperar pelo fechamento desfaz a troca. A roupa comprada entra no guarda-roupa, acessível em casa e na loja. Vestir novamente não gera cobrança.

| Item | Preço de teste | Efeito ao vestir |
|---|---:|---|
| Conjunto Gala | F$ 790 | Substitui casaco, calça e calçado |
| Conjunto Metrô | F$ 870 | Substitui casaco, calça e calçado |
| Máscara Oni | F$ 520 | Substitui a máscara ou o acessório de cabeça |
| Máscara Sorriso | F$ 460 | Substitui o antigo visual do item mask e conserva sua propriedade |

Qualquer casaco, calça ou calçado individual retira o conjunto completo. Chapéus e máscaras ocupam a mesma área. A escolha mantém a posse da peça substituída. O servidor decide se a compra é permitida e informa aos clientes próximos o equipamento e a carroceria.

![Balcão de Yokaze](../screenshots/v08/human/balcao.png)

[Provador](../screenshots/v08/human/provador.png) · [Atendimento](../screenshots/v08/human/atendimento.png) · [Saída com as compras](../screenshots/v08/human/sacolas.png)

[Conjunto Metrô](../screenshots/v08/human/metro.jpg) · [Máscara Oni](../screenshots/v08/human/oni.jpg) · [Conjunto Gala](../screenshots/v08/human/gala.jpg) · [Máscara Sorriso](../screenshots/v08/human/mask.jpg)

## Articulação e encaixe

O conversor normaliza as escalas dos arquivos, aproveita a geometria de cabeça, mãos e pernas de HUMAN, elimina faces internas cobertas e constrói uma roupa básica opaca. As mangas dos conjuntos foram alinhadas à pose de referência. Metrô usa forro, mangas complementares e solado adaptados. O esqueleto comum tem 15 articulações e pesos interpolados nas dobras. A caminhada aproxima a altura do quadril pelo alcance da sola de apoio. Os testes medem dois pontos de referência por sola em piso plano. Não há ajuste ao relevo por cinemática inversa.

Ao entrar em um veículo, o personagem a pé fica oculto, com cápsula desativada. A representação sentada é filha do modelo visual. Ela usa o ponto de montagem do banco dianteiro direito, um ajuste de escala por carroceria e a direção medida na cremalheira. Não cria colisores. Nas réplicas, o ocupante aparece até 42 m, conforme os limites de relevância do cliente. A presença física e os comandos de condução continuam sob controle do servidor.

Os braços acompanham o esterço de forma aproximada. Não há simulação de dedos, tecido, contato exato com o aro nem sequência completa de entrada na cabine. Podem ocorrer interseções pequenas entre o punho e a manga, entre a calça e a barra da jaqueta e em poses extremas. Os rostos são estilizados. As imagens dos bancos são verificações de encaixe com roupas definidas pelo roteiro, sem simular uma compra.

| Modelo | Para-brisa | Perfil |
|---|---|---|
| S15 | [Frente](../screenshots/v08/human/s15_front.jpg) | [Lado](../screenshots/v08/human/s15_side.jpg) |
| Silvia V1 | [Frente](../screenshots/v08/human/s15_v1_front.jpg) | [Lado](../screenshots/v08/human/s15_v1_side.jpg) |
| E30 | [Frente](../screenshots/v08/human/e30_front.jpg) | [Lado](../screenshots/v08/human/e30_side.jpg) |
| Stingray | [Frente](../screenshots/v08/human/stingray_front.jpg) | [Lado](../screenshots/v08/human/stingray_side.jpg) |
| Reto Tokio | [Frente](../screenshots/v08/human/reto_front.jpg) | [Lado](../screenshots/v08/human/reto_side.jpg) |
| Thunderbolt | [Frente](../screenshots/v08/human/interceptor_front.jpg) | [Lado](../screenshots/v08/human/interceptor_side.jpg) |

## Reprodução

Os GLBs prontos estão em characters/assets. Para converter outra vez, use a pasta externa verificada e as dependências de [importação](frota.md#reprodução). Créditos em [AssenstV1-license.txt](../ui/AssenstV1-license.txt). Para repetir apenas os testes, comece pela importação do Godot.

```sh
python3 tools/import_v1/people.py /dados/aceitos
python3 tools/import_v1/credits.py
godot --headless --import
godot --headless --fixed-fps 120 --script tests/wardrobe_suite.gd
godot --headless --fixed-fps 120 --script tests/wardrobe_net_suite.gd
godot --fixed-fps 12 --resolution 1280x720 --script tests/shop_views.gd -- /tmp/yokaze
godot --fixed-fps 12 --resolution 1280x720 --script tests/wardrobe_capture.gd -- /tmp/balcao
godot --fixed-fps 12 --resolution 1040x585 --script tests/seat_capture.gd -- /tmp/bancos
```

[Resultados registrados](qa-v08/human/). Os relógios de captura não medem FPS de aparelhos. A compra das quatro peças no roteiro de captura usa uma conta temporária com crédito de teste adicional. O jogo inicia com F$ 1.000.
