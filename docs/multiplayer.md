# Rede local de TOKYO-DRIFT

Godot 4.7.2 executa o servidor autoritativo com os mesmos 1.024 × 1.024 m do cliente local. Para iniciar a partir da raiz do projeto use um terminal por comando.

```sh
godot --headless -- --server
godot -- --join --profile=azul
godot -- --join --profile=ambar
```

A opção de servidor admite `--port=28668` e `--ephemeral` para descartar perfis de ensaio. O perfil de cada cliente identifica o arquivo de sessão salvo no dispositivo. Use identificadores distintos, com letras, números e sublinhado, começando com uma letra. Sem --join o jogo usa apenas o perfil offline. As chaves aleatórias são gravadas em user://, separadas dos arquivos do projeto. Não copie as chaves para outros usuários.

A etapa de validação utiliza ENet em 127.0.0.1. O servidor só escuta nessa interface. As conexões externas ainda exigem transporte seguro, autenticação com recuperação de conta, medidas de privacidade e revisão de abuso. Nenhum endereço real, número de telefone ou senha é solicitado. Os avisos de moderação são econômicos e não aplicam banimentos automáticos.

## Protocolo

- Canal confiável para a identificação, ações idempotentes por sequência, recibos, estilo e ocorrências. Chaves de retomada com 32 bytes, comparadas por resumo no armazenamento do servidor. A identificação de acesso difere do UID público.
- Comandos contêm eixos, pedais e marcha pretendida. O servidor usa os corpos da cena e a simulação Jolt a 120 Hz. Verifica distância ao endereço, titularidade, disponibilidade, tarifa e regras da operação. O cliente não transmite saldo, posição nem pontuação.
- Estados de personagens e veículos seguem por canais descartáveis com sequência de tempo e índice espacial por células de 145 m, a 15 Hz. Vizinhança e táxis a 5 Hz. A malha, os shaders e o áudio permanecem no cliente. O servidor simula os componentes mecânicos sem instanciar o modelo do carro.
- Falta de comando por 0,55 s inicia parada progressiva. Ao desconectar, a sessão fica disponível para retomada por 20 s, com extensão para veículo ainda em movimento. Depois o servidor salva a conta e remove os elementos. Uma cópia anterior auxilia recuperação em falhas de escrita.

## Ensaios reproduzíveis

```sh
godot --headless --fixed-fps 120 --script tests/network_suite.gd
bash tools/load_city.sh /tmp/carga 10
bash tools/load_city.sh /tmp/atraso 20 2,70,0.12
```

A suíte usa dois pares ENet na física da cidade. Posiciona atores nos endereços no lado do servidor para isolar regras específicas. A carga utiliza um processo de servidor e outro que atua como múltiplos clientes sem renderização. Cada conexão tem identidade distinta e envia comandos de caminhada. As métricas incluem frequências recebidas, taxa de ticks, dados de aplicação e o maior tempo entre ping e resposta. Atraso e descarte são injetados no envio de comandos do cliente. As condições não representam uma prova de capacidade com pessoas, veículos e dispositivos gráficos reais. O script interrompe a progressão no primeiro patamar que perde conectados, apresenta erro de sessão, fica abaixo de 8 atualizações por segundo em um cliente ou de 108 ticks por segundo no servidor.

Para incluir o cliente gráfico na verificação de uma viagem, use `bash tools/check_network.sh /tmp/dupla render` em um display OpenGL 3.3 ou superior. Sem o último argumento, os processos rodam sem janela. O script abre um servidor efêmero e dois clientes. Posiciona no servidor dois personagens em Tōto Motors para testar a interação da concessionária, a saída do carro e a replicação ao observador. A opção de renderização captura o ponto de vista do segundo cliente. O teste atua diretamente sobre os comandos do jogo. Essas posições são exclusivas do roteiro, sem outra cena ou comandos de teleporte pela rede.

net/codec.gd representa um personagem em 12 bytes. Posição horizontal quantizada em 1/64 m, altura em 1/256 m. Velocidade e rotação arredondadas apenas na apresentação remota. A simulação do servidor mantém os valores originais. net/channel.gd separa listas grandes por tick para que datagramas descartáveis fiquem em até 1.300 bytes. Atrasos e perdas injetados nos ensaios não afetam os recibos confiáveis. O cliente reconcilia o pedestre com o último comando confirmado. O carro do condutor usa a previsão da mesma física com correções de estado vindas do servidor. Esses ajustes ainda podem ser visíveis com latência alta.

O relógio dinâmico e o clima forçado pelo servidor para ensaios usam o mesmo protocolo. A cobertura de chuva é amostrada a partir das caixas dos telhados planos da cidade. A máscara tem resolução de um metro e não representa números exatos de goteiras ou escoamento nas bordas.

## Contatos e chamadas em desenvolvimento na 0.6

O protocolo 6 requer a mesma revisão do cliente e do servidor. Abra o celular com N e escolha **Contatos e grupos**. Os convites chegam apenas quando o destinatário ativa **Receber convites**. Aproxime os dois personagens a até 24 m, escolha o UID em **Pessoas por perto** e envie o convite. No segundo cliente, entre em **Convites** para aceitar ou recusar. O vínculo persiste na conta. Um grupo existe durante a sessão e só aceita pessoas que já sejam contatos de todos. Use a página do contato para silenciar, remover, bloquear ou solicitar revisão. A denúncia cria um registro local no diretório do servidor e bloqueia o contato. Não há serviço humano de moderação conectado.

As conversas oferecem 12 frases, remetidas por índice. O histórico mostra as últimas 48 mensagens da sessão. Sem texto livre nem links externos. Convites expiram em 45 s e chamadas em 25 s. Uma ligação só se estabelece depois do aceite. Para habilitar a voz em um computador compatível, os dois contatos precisam ativá-la na sessão. Voltar a entrar requer uma nova autorização. Fora de uma ligação, só contatos com voz habilitada em até 12 m podem receber. A fala é interrompida durante a solicitação de uma chamada. A voz na ligação aceita é exclusiva.

O cliente tenta abrir o microfone ao manter U ou Falar pressionado, com foco no jogo, som ligado e telas de interação fechadas. O formato de teste é PCM mono de 8 bits a 8 kHz, em blocos voláteis de 32 ms. Não há gravação. A permissão Android e a qualidade acústica com microfones reais ainda não foram validadas. A entrada de áudio permanece desativada por padrão. Não se deve publicar este servidor na internet.

### Comandos adicionais de verificação

```sh
godot --headless --fixed-fps 120 -s tests/social_suite.gd
godot --headless --fixed-fps 120 -s tests/community_suite.gd
godot --audio-driver Dummy --fixed-fps 12 --resolution 1280x720 -s tests/community_suite.gd -- --shots=/tmp/celular
bash tools/load_city.sh /tmp/duas-vias 36 2,70,0.12,70,0.12
```

A sequência de carga acima recebe quantidade de clientes, atraso de envio em milissegundos, probabilidade de descarte no envio, atraso de retorno e probabilidade de descarte no retorno. Os dois últimos parâmetros são opcionais e só são aplicados no servidor efêmero. O atraso afeta todos os canais. O descarte simulado atinge os canais transitórios. O primeiro estado dos controles, mudanças de acionamento e uma amostra a cada dez seguem no canal confiável. O servidor escolhe a amostra mais recente de cada jogador uma vez por passo de física.

## Protocolo 7 • veículos

Os dois lados da sessão precisam da mesma versão. O primeiro bloco é o carro do destinatário com 64 números de ponto flutuante de 32 bits, sem perda adicional. Em seguida vêm até dez vizinhos em ordem de distância, com desempate por UID. O limite acompanha o maior número de réplicas detalhadas exibidas pelo cliente. O servidor considera a posição do veículo mesmo quando o proprietário estiver longe. O novo vetor vazio sai pelo canal confiável quando o último veículo deixa a região.

Cada réplica visual usa 100 bytes em net/vehicle_codec.gd. A posição tem os mesmos passos da codificação de pedestres e o curso das rodas usa milímetros. A orientação tem quatro componentes de 16 bits e cada roda ocupa 12 bytes. A simulação de forças continua usando os dados completos do servidor. Em áreas muito densas, os carros além dos dez primeiros podem sumir da imagem mesmo continuando no servidor. Os modos gráficos inferiores desenham menos carros. Esta limitação ainda exige tratamento antes de uma competição pública.

### Ensaio com condutores

```sh
bash tools/load_city.sh /tmp/pista 15 --drivers 2 5 10 20 40 70 100
bash tools/export_driver_server.sh /tmp/autoridade.x86_64
TOKYO_DRIVER_SERVER=/tmp/autoridade.x86_64 bash tools/load_city.sh /tmp/pista-release 15 --drivers 2 20 40 70 100
```

A entrada de teste tests/driver_city.tscn monta o servidor real da cidade com registro efêmero. O servidor coloca os test-drives sobre círculos concêntricos dentro do Terminal 06. Os condutores em outro processo usam os estados que receberam por ENet para calcular esterço, embreagem, acelerador e freio. Os controles são liberados depois da primeira atualização de todos. Não existe uma rota de teleporte exposta ao cliente. O executável de teste deve permanecer separado dos pacotes de jogo.

Usar pelo menos dez segundos por patamar. Além dos critérios de caminhada, cada cliente precisa receber pelo menos oito amostras do veículo por segundo. Todos os condutores têm de atingir 1 m/s e permanecer em movimento em pelo menos 85 de cada 100 amostras depois de 420 passos. O ensaio falha se a lataria sofrer dano ou se o erro de raio ultrapassar 1,4 m. A largura de banda é a soma dos dados de aplicação dos clientes, sem cabeçalhos do transporte.
