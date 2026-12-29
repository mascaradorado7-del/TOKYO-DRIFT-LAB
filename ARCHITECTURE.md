# Arquitetura de TOKYO-DRIFT

## Base encontrada em 28/12/2026

A referência remota main era e5c5d36, com um README. O espaço de trabalho já continha projeto Godot, cena de ensaio branca de 512 m, fonte, scripts, exportações antigas fora do repositório e GLB do Silvia. O commit 90ab4d9 preserva esse ponto antes da migração. Só work recebe atualizações. Nenhuma credencial, build anterior ou anexo externo entra nesse commit.

Godot 4.7.2 stable ed1daf0bf, Compatibility, Jolt a 120 Hz, oito subpassos rotacionais. Blender 4.3.2 e FFmpeg presentes. Templates de exportação desktop x86-64 e Android instalados. Compilação em Linux, quatro núcleos de cota, teto de memória 32 GiB. Sem medição nos aparelhos de referência. A tentativa anterior de iniciar o APK antigo no emulador tinha resultado inconclusivo.

O S15 tem seis volumes de colisão e 12 raios por passo. A malha montada no Blender tem 157.804 triângulos. Largura sem espelhos 1,695 m, comprimento aproximado 4,4483 m, altura 1,2852 m, entre-eixos 2,525 m. A leve diferença de comprimento está na carroceria visual. A geometria de colisão segue o corpo e não se deforma com a lataria. O modelo de contato usa uma amostra longitudinal tripla por roda, sem largura contínua. O plano de sombra original presume piso em y=0. O controlador anterior mistura atalhos de laboratório, seleção de pistas, câmeras internas e reparação gratuita. Os testes anteriores contêm posições específicas da cena retirada. A lógica física não depende do laboratório.

## Fronteiras

- O plano urbano em metros, com norte em −Z, é compartilhado por colisões, renderização, rotas, economia e servidor. Setores são endereços contínuos separados nos eixos X e Z. Manter o piso e obstáculos físicos residentes evita perda de contato durante streaming. Detalhes gráficos podem ser descartados.
- A malha do veículo lê deslocamentos, curso e orientação do corpo. Um novo acessório deve preservar o comportamento original quando desativado. Rodar os mesmos comandos com e sem a representação visual na cidade.
- Estado econômico, permissões e posse devem ter uma única fonte de autoridade. O modo local usa a mesma lógica de domínio. O cliente solicita uma ação por identificador. Nunca aceitar um saldo de destino ou valor de recompensa escolhido pelo cliente.
- Servidor e clientes devem compartilhar versão e plano da cidade. Replicar intenções e estados relevantes, limitar frequências, separar transações confiáveis de movimento descartável. Não habilitar serviços públicos, voz ou comunicação livre antes dos controles de privacidade.
- Dados pessoais e chaves ficam fora do projeto. F$ é saldo fictício. Sem pagamentos reais, apostas, taxas de risco ou prêmios financiados por jogadores.

## Rotinas urbanas e ocorrências em 0.4

O movimento de táxis usa vias de mão esquerda a 30 Hz, com curvas de Bézier, aceleração limitada e resposta a sinais e obstáculos. A frota de 24 táxis compartilha cinco malhas de carroceria. Os condutores cotidianos usam um controlador cinemático sobre o grafo. A simulação Jolt do carro do jogador continua independente. A rua é projetada a partir da posição da pessoa para escolher o embarque fora do cruzamento. A conta reserva a tarifa até chegada ou cancelamento.

world/crowd.gd liga quatro esquinas por cruzamento. 132 residentes têm origem, horário, passada e sequência de visitas. O passo de agentes próximos ocorre a 20 Hz. Os distantes são distribuídos em oito grupos por período. O teto visual de personagens é 8, 15 ou 23. A física da calçada determina a altura do avatar próximo. world/dispatch.gd mantém filas com prioridades, evita repetir a mesma ocorrência aberta e usa os trajetos da cidade para chegar, atender e voltar. São unidades lógicas. O guincho mantém o veículo de propriedade bloqueado durante a viagem.

## 0.5 • Autoridade local

world/entry.gd escolhe um servidor sem interface ou a sessão gráfica. net/server.gd possui os quatro setores e os serviços. net/actor.gd cria o veículo sob demanda e valida ações. net/channel.gd e net/client.gd transportam comandos e recibos. net/play.gd integra a sessão ao HUD. net/replicas.gd apresenta o resultado. O modo offline continua com a mesma economia, os mesmos contatos e o mesmo solver dos veículos, mas percorre um controlador separado. É necessário testar a paridade das duas entradas a cada nova ação. Ambos carregam a planta única. Ver docs/multiplayer.md.

## Titularidade e venda • protocolo 6

O livro em economy/exchange_store.gd reúne índices exclusivos de imóveis e de lotes. Os perfis guardam os veículos e saldos. economy/market.gd trabalha sobre cópias, verifica as condições nos dois lados e publica os saldos, o novo titular e o encerramento do anúncio em uma única intenção de gravação. A proposta privada é efêmera. net/trading.gd organiza os preços, a revisão e a exposição visual. A câmera inspeciona uma cópia congelada e sem máscara de colisão, removida ao voltar. A prévia não altera o chassi em uso. O procedimento e as restrições estão em [negociação](docs/negociacao.md).

## Visitas e portas

Cada uma das seis lojas de varejo em world/shop_visit.gd administra os lugares disponíveis, a fila e o posto de atendimento. Os trajetos internos são relativos à origem do endereço. Cada visitante mantém os próprios passos. O estabelecimento guarda IDs e posições, sem referência circular. A sacola é entregue uma vez no caixa. Fechamento e cancelamento desfazem a reserva e a posição na fila. Seis dos 132 moradores têm uma função no balcão. A operação de um morador ainda não movimenta o saldo dos jogadores.

As duas Yokaze têm painéis físicos em maps/tokyo/storefront.gd. O servidor usa a hora, a lista de visitas e um sensor de corpos nas camadas do pedestre jogável e do S15. O horário comercial e a liberação da passagem são independentes. O servidor transmite o curso das duas portas em dois bytes no campo final de FRAME. O cliente aproxima os painéis da posição recebida. A visibilidade das vitrines é limitada por distância, mas o colisor segue ativo. O gesto de atendimento ocupa o bit 3 da máscara do morador.
