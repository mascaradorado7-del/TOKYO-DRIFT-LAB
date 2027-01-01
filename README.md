# SERRA III · Festival Aurora GT

Jogo individual de corrida e drift com duas regiões fictícias. A edição 3.4.1 roda offline. O jogo usa JavaScript, Three.js r160 e Web Audio. Não requer cadastro, servidor ou compra. Esta pasta é independente do projeto Godot TOKYO-DRIFT-LAB.

![GT no Vale das Neves](tests/evidence/val-front.jpg)

## Como começar

Abra `Serra341.html` no navegador, escolha um carro e clique em **Entrar no vale**. O botão **Vale das Neves ⇄** acima do título na garagem troca a região para a Ilha Aurora e vice-versa. A troca recarrega o jogo e mantém o progresso separado em cada região. O botão **Mapa** permite selecionar uma prova e marcar o trajeto ou ir direto à largada. Também dá para entrar numa prova passando junto à bandeira e tocando no nome dela.

- **GT** combina torque alto com tração nos dois eixos. O **RS** segura melhor a trajetória. O **DX** solta mais a traseira.
- **Exploração livre** reúne sete cristais. Cada cristal recarrega o turbo. Colete todos para ganhar a pintura Jade.
- **Circuito e sprint** têm cinco rivais e portais obrigatórios. Chegar ao fim rende uma estrela, o pódio rende duas e a vitória rende três. Use o turbo em retas e solte antes da curva.
- **Drift** tem três trechos. Com o DX, entre na curva a mais de 50 km/h, vire e segure o freio de mão por cerca de 0,4 s. Solte e controle a saída. O ângulo, a velocidade e a continuidade aumentam o combo. Bater ou perder o asfalto cancela os pontos ainda em risco. O mapa exibe as metas de cada trecho.
- Ganhe nove estrelas para a cor Solar e dezoito para Aurora. Toque nas cores com um losango para conferir o requisito.
- Cada prova permite voltar até três segundos uma vez. O botão acende quando há histórico suficiente.
- As melhores marcas são separadas por prova e carro. As estrelas são compartilhadas. A gravação depende do armazenamento local. Mudar a pasta do HTML, o navegador, limpar os dados ou desinstalar o app pode separar ou apagar o progresso.

## Novidades da 3.4.1

- O Vale das Neves reúne 7,87 km de traçados, dois lagos, picos nevados e cerejeiras. A Ilha Aurora continua disponível.
- O GT usa o cupê enviado pelo proprietário com repintura, mapas PBR e cinco níveis de detalhe. RS e DX conservam a geometria procedural.
- Os cinco rivais usam o modelo de quatro pneus do jogador. A IA controla acelerador, freio e direção. As metas de velocidade e a estratégia dos adversários continuam próprias.
- O perfil Ultra em WebGL 2 adiciona oclusão de ambiente em tela, desfoque de movimento pela câmera, difusão de luz, raios solares, correção de cor e reflexos planares próximos aos lagos. No celular comece pelo Equilibrado. O Eco reduz o alcance e as partículas.
- A resolução adaptativa considera quadros lentos acima de 650 ms. A redução de emergência ocorre após 12 amostras com média acima de 75 ms. O limite inferior permanece em 48% da área.

## Controles

| Ação | Teclado | Controle de mapeamento padrão |
| --- | --- | --- |
| Direção | A D ou setas | Analógico esquerdo ou direcional |
| Acelerar, frear e dar ré | W S ou setas | RT e LT |
| Drift | Espaço | X |
| Turbo | Shift | RB |
| Mapa | M ou Tab | View |
| Entrar na prova | E ou Enter | A |
| Reposicionar | R | B |
| Voltar até 3 s | Z | LB |
| Trocar câmera | C | Y |
| Pausa e assistência | P ou Esc | Start |
| Alternar som | V | Botão na tela |

No mapa use o direcional para selecionar, X para marcar uma rota e A para iniciar. Na garagem use o direcional para trocar de opção e Start para dirigir. No celular use os botões simultaneamente e arraste o cenário para olhar. Em computadores com mouse também é possível arrastar a câmera. A assistência de direção começa ligada. Desative-a na pausa se quiser controlar as curvas sem ajuda.

## Condução

Comece a frear antes das curvas. A distância para parar depende da carga e da aderência de cada pneu. Para dar ré, mantenha o freio pressionado por mais 0,32 s depois de parar. Use o acelerador para voltar a andar para frente. A assistência em curva pode aliviar o acelerador, frear e contraesterçar. Desligue-a na pausa para testar a entrada em curva por conta própria.

- `src/dynamics.js` reúne massas, distribuição de torque, relações, inércias e parâmetros dos pneus. A simulação calcula as forças longitudinais e laterais com um limite de aderência comum por roda. O passo máximo é 1/120 s. A inclinação da carroceria responde à aceleração com amortecimento.
- O GT envia 22% do torque ao eixo dianteiro e o RS envia 36%. O DX tem tração traseira. O freio de mão atua no eixo traseiro. O turbo multiplica torque, sem incrementar a velocidade diretamente.
- No modo 3D, `src/pbr.js` contém as funções de reflexão GGX, visibilidade de Smith, Fresnel de Schlick e conversão para tela. `src/vehicle.js` define metalicidade, rugosidade e verniz por peça. Em `src/ground.js`, o asfalto usa variação de rugosidade e perturbações da normal.

## Renderização e Android

Arraste a área do carro na garagem para ver os modelos por outros ângulos. O botão no topo alterna **Eco**, **Equilibrado** e **Ultra**. O perfil inicial é Equilibrado no celular e Ultra no computador. **FPS** mostra a média móvel de quadros por segundo, as chamadas WebGL de desenho, os milhares de triângulos e a resolução interna. As chamadas e triângulos não incluem os controles em HTML nem o mapa em Canvas. O perfil e a exibição das métricas ficam salvos quando o navegador permite.

| Perfil 3D | Limite em pixels | Alcance de referência | Copa das palmeiras | Capim |
|---|---:|---:|---:|---:|
| Eco | 540 mil | 288 m | 138 m | 27 m |
| Equilibrado | 1,12 milhão | 407 m | 222 m | 55 m |
| Ultra | 2,35 milhões | 575 m | 310 m | 76 m |

O alcance é aplicado por célula ou instância. O céu e as serras distantes têm tratamento próprio. A resolução interna cai em etapas até 48% da área inicial se a média exceder 34 ms e sobe novamente abaixo de 21 ms. A interface preserva sua própria resolução. Na garagem em Ultra há superamostragem quando o orçamento permite. O modo 3D dispensa MSAA. Contornos finos podem serrilhar, especialmente no Eco.

O caminho principal é 3D com WebGL. A opção **Modo leve** recarrega o jogo com uma câmera superior em Canvas 2D. O mapa, os obstáculos, o áudio e as regras de prova são os mesmos. Em caso de falha na criação do contexto WebGL, o navegador tenta usar o modo leve automaticamente.

O APK de teste embute o HTML em uma WebView e requer Android 8 ou superior e Android System WebView atualizado. A orientação é paisagem. No emulador ranchu, a primeira inicialização dá preferência à câmera 2D. Para trocar, toque em **Usar 3D**. O app salva o renderizador depois da primeira tela pronta. O modo leve também depende da WebView. Não há permissão de Internet no manifesto. O APK é assinado para testes locais, sem publicação em loja. Utilize o HTML se o serviço de renderização Android falhar.

## Compilação local

1. Rode `sh build.sh` em Linux com Node.js disponível. Abra `dist/Aurora.html`.
2. Para gerar seu próprio APK, use JDK 17, ECJ 3.39, zip, Android SDK platform 35 e Build Tools 36.0.0. Defina ANDROID_HOME e ECJ_JAR como caminhos absolutos e rode `sh build-android.sh`. O arquivo gerado é `dist/Aurora.apk`. O script cria uma chave de teste local. A assinatura nova impede atualização direta sobre um APK assinado com outra chave.
3. Os testes opcionais usam o módulo Node Playwright e o Chromium local. Com o módulo instalado, execute `HTML=dist/Aurora.html MODE=lite node tests/test.cjs` e repita com `MODE=3d`. Se necessário defina CHROME com o caminho do executável. Para testar a coleta, use `HTML=dist/Aurora.html node tests/test.cjs tests/explorar.js`.
4. Os materiais pré-calculados acompanham o código. Para reproduzi-los use `sh tools/bake.sh` com um compilador C++17 e ImageMagick 7, depois `sh build.sh`.
5. Para reproduzir a demonstração, rode `cd tests/film && sh make-final` depois do build. Exige as dependências de teste e FFmpeg com x264. O roteiro usa comandos predefinidos no jogo e sintetiza os efeitos do próprio Web Audio em tempo de simulação. A captura quadro a quadro não mede FPS.

## Geometria procedural

- `tools/synthesis.cpp` calcula o céu panorâmico e o mapa de ruído periódico. O build embute os dois JPEGs. O jogo não busca fotos, carros, mapas ou áudios na rede.
- `src/coachwork.js` gera três modelos próprios a partir de perfis longitudinais. Cada arco tem mais amostras junto ao pneu. As faixas compartilham vértices, com separação entre as peças de acabamento. Na malha indexada um atributo identifica o revestimento e o eixo. `vehicle.js` aplica a pintura e gira e esterça as rodas através do shader. Os reflexos aproximam a paisagem pelo panorama e pela linha do horizonte.
- Os cinco níveis são garagem, condução, distância curta, média e longa. O carro pilotado usa o segundo nível ou o terceiro no Eco. O nível dos adversários depende dos limites e da histerese em `carBands`. A geometria é compartilhada por modelo e nível. Não há uma cópia completa por adversário.
- `scene.js` mantém o terreno, o traçado e o índice de colisões. `ground.js` separa os índices do asfalto e do terreno em blocos e testa as caixas de cada bloco contra o campo de visão. `biome.js` agrupa as instâncias visíveis e usa uma semente independente da simulação. `places.js` posiciona os objetos, gera as sombras fixas e monta os portais. `atmosphere.js` trata céu e oceano. A sombra do veículo é aproximada, e a vegetação combina geometria e recortes com transparência.
- As distâncias e orçamentos de pixels são ajustáveis em `core.js`. As faixas específicas dos grupos ficam nas chamadas a `scatter`. Essa técnica reduz o envio de geometria ao renderizador. O Vale das Neves usa setores de terreno de 128 m gerados sob demanda. O índice de colisões, a malha viária e os registros de vegetação ficam residentes.
- As provas e o grafo viário ficam em `routes.js`. Os arquivos `ribbons.js`, `events.js`, `rewind.js` e `pad.js` tratam rotas, prêmios, mapa, histórico e controles. `drive.js` reúne simulação, oponentes, áudio, HUD e câmera. `lite.js` contém o renderizador alternativo e a inicialização. O Android usa o mesmo HTML e tem seu código-fonte em `android/`.

## Procedência

O novo GT e as cerejeiras usam os [modelos fornecidos pelo proprietário](ASSETS.md). Three.js é distribuído sob a licença MIT de `vendor/LICENSE`, incluída também no HTML. Os parâmetros físicos são próprios dos veículos fictícios. Consulte [os testes e as limitações da versão 3.4.1](VALIDACAO.md).
