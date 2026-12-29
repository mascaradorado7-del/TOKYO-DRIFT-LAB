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
