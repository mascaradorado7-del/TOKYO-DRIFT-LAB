# TOKYO-DRIFT

Cidade noturna original em Godot 4.7.2, com 1.024 × 1.024 m de área contínua. Em desenvolvimento na branch [work](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/tree/work). O arquivo projetado para abrir é `project.godot`. Use F5 para entrar na cidade. O terminal de contêineres substitui as antigas pistas separadas.

## Primeiros passos

1. Escolha seu personagem na casa em Aoba. O perfil local começa com F$ 1.000 e nenhum veículo.
2. Saia pela abertura iluminada. Siga para oeste ao longo da rua em frente à casa. Tōto Motors fica na mesma calçada do outro lado da avenida. O GPS mostra a rota pelas vias públicas.
3. Aproxime-se do Silvia branco dentro da concessionária e use **F** para escolher o teste gratuito. **G** entra ou sai do carro quando parado. A propriedade continua com a loja durante o teste.
4. No PC, **J** ativa a troca automática. No manual, segure **Shift**, engate **E**, acelere e solte **Shift**. Use **I** se o motor apagar. No Android a troca automática é o padrão. **Q** a partir do neutro engata a ré quando parado.
5. Pressione **N** para abrir o celular. Selecione uma rota, consulte seu saldo e escolha um trabalho. Confirme as tarefas nos estabelecimentos indicados. Visite a loja Yokaze das 6h às 18h. Para modificar ou abastecer um carro próprio, pare dentro da oficina ou do posto.
6. O porto fica a sudeste. Entre pelo portão sul do Terminal 06. Há um anel de drift, uma rampa, ondulações e cascalho dentro do circuito. O horário da prova é das 20h às 5h.

| Ação | Teclado / mouse | Controle |
|---|---|---|
| Mover e correr | WASD e Shift | Inclinação do analógico esquerdo |
| Saltar a pé | Espaço | B |
| Interagir ou entrar/sair | F ou G | A ou X a pé, direcional direito ou esquerdo no carro |
| Olhar ao redor | Arrastar com botão esquerdo | Analógico direito |
| Celular e configurações | N e Tab | L3 e Start |
| Navegar e selecionar | Setas, Enter, Esc | Direcional, A, B |
| Acelerar, frear, esterçar | W, S, A/D | RT, LT, analógico esquerdo |
| Embreagem e freio de mão | Shift e Espaço | LB e B |
| Subir e reduzir marcha | E e Q | A e X |
| Partida e câmera | I e C | Y e RB |
| Telemetria e página | T e Y | Direcional acima e R3 |
| Automático, assistência de embreagem, ABS | J, M, B | Ajustes |
| Setas do veículo | Z e X | Tela de toque |
| Reposição no circuito | R parado no terminal | Back |
| Mostrar controles em tela | K | Ajustes |

No celular, arraste o círculo inferior esquerdo para andar. A corrida começa ao passar de 65% do raio. Use outro dedo para girar a câmera, saltar ou interagir. Abaixo de 10% o centro é neutro. Ao assumir a direção, voltam os pedais e os comandos do carro.

## Projeto e verificação

```sh
godot --headless --import
godot --path .
bash tools/test.sh
bash tools/export.sh ../builds
```

Os arquivos da cidade já estão prontos para o Godot. Para alterar a planta, use Python 3 e `python3 tools/bake_city.py`. Para refazer apenas a sinalização, rode `python3 tools/city_art.py` com Pillow e Noto Sans CJK Bold. O GLB do Silvia está incluído. A reconstrução opcional requer Blender 4.3.2 e tools/build_silvia.py. As exportações requerem os templates da mesma versão do Godot. Configure o SDK Android, JDK e a chave de depuração **fora do repositório** no editor. Os executáveis de PC incluem o PCK. O APK é uma compilação de teste.

Consulte [estado e limitações](CHECKPOINT.md), [resultados](TEST_RESULTS.md), [arquitetura](ARCHITECTURE.md), [procedência](ASSETS.md) e [medições do S15](docs/referencias.md). A branch de trabalho é incremental. O jogo ainda não foi aprovado para produção.

## Táxi

A pé, abra o GPS no celular, marque um dos endereços e escolha Táxi no celular. Siga o ponto de embarque. Ao chegar perto do táxi parado, use **F**. O jogo reserva F$ 10 para o mesmo setor ou F$ 20 para outro setor e cobra ao desembarcar. Até o embarque é possível cancelar pelo celular. O guincho leva tempo para percorrer as ruas. Aguarde a confirmação antes de tentar recuperar o carro no depósito.

## Testes de rede

Veja o [guia da sessão local](docs/multiplayer.md) para iniciar um servidor e dois clientes. A versão 0.6 inclui conexão local por linha de comando, contatos consentidos e [negociação em loja](docs/negociacao.md). Os perfis offline e de rede são independentes. Os pacotes publicados em [versões de teste](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases) ficam separados da branch de código por Git LFS.

Para testar as funções sociais em desenvolvimento, use dois clientes da mesma versão com o servidor local, conforme o [guia de contatos e chamadas](docs/multiplayer.md). O recebimento de convites e o áudio começam desativados. Os controles de comunicação ficam no celular e em Configurações → Privacidade.

No servidor local, a [negociação de veículos e casas](docs/negociacao.md) ocorre nas visitas à concessionária e aos imóveis. O jogo local ainda permite comprar e vender ao próprio estabelecimento. Consulte os [relatos em acompanhamento](BUGS.md).

## Provador • 0.7

Nas lojas Yokaze, chegue perto de uma das quatro araras e pressione **F** ou o botão de interação. A tela mostra a peça do expositor mais próximo, o saldo e o preço em Fury. Confirme para comprar e vestir ou cancele para restaurar o figurino. Para ver o catálogo completo, interaja no corredor central. A roupa comprada fica disponível no guarda-roupa de casa. As lojas recebem compras das 6h até antes das 18h. Se ainda houver alguém dentro, a saída permanece aberta. [Capturas reais no Godot](screenshots/v07/lojas/).

### Som automotivo

O perfil [SR20DET](docs/audio.md) usa efeitos sintéticos próprios. A carga, o giro, a marcha, a pressão de turbo simulada e os pneus mudam o som em tempo real. A troca de componentes na oficina atualiza os perfis.

### Gráficos • Suave

Em Configurações → Gráficos → Qualidade, avance após Alto para ativar **Suave**. A cidade usa luz neutra, sem névoa, chuva visível, reflexos no asfalto, brilho, sombras, fumaça ou marcas de pneu. A chuva ainda afeta a pista e o carro. Sinais, portas, suspensão, danos e fragmentos permanecem ativos. A opção de destruição é independente. [Veja o mesmo local nos dois modos](screenshots/v08/suave/).
