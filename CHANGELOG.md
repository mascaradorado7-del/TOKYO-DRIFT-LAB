# Marcos

- 0.1 • 90ab4d9 guarda a base de física existente. e24cbbc registra a auditoria.
- 0.2 • 85a9a62 introduz a planta de quatro setores, sinais comerciais, água, túnel, via elevada e ensaios físicos no terminal.
- 0.3 • A cidade passa a ser a única cena principal. Exploração a pé, figurino, perfil local, test-drive, câmbio automático opcional, peças e transações iniciais. Todos os testes atuais usam a cidade. O material de laboratório anterior permanece apenas no histórico.
- 0.4 • Táxis com viagem, cobrança e cancelamento, pedestres com rotina, atendimentos por prioridade, percursos de guincho e pacotes Android por arquitetura.
- 0.5 • Servidor local, duas sessões jogáveis, salvamento e retomada de contas, relevância espacial, comandos validados, sincronização de cidade, personagens e veículos. Ajustes na chuva sob coberturas. Ver docs/multiplayer.md e TEST_RESULTS.md.
- 0.6 • Contatos com consentimento, grupo de sessão, mensagens rápidas, pedidos de ligação, bloqueio, revisão e transmissão de áudio opcional em desenvolvimento. Correção da entrega dos comandos em ensaios de rede acelerados.
- 0.6 • Registro de imóveis e de exposição por estabelecimento, propostas locais, liquidação recuperável no servidor, baia de inspeção do S15 e isolamento das portas dos ensaios ENet.
- 0.6 • Colisores para 844 suportes do mobiliário urbano, comparação de física antes e depois e filtro de áudio atrasado no receptor.
- 0.6 • Corrige a dupla contabilização de energia em colisões entre veículos. Ensaia dois condutores com danos e reconexão no mesmo terminal.
- 0.7 • Protocolo local 7, ordem de relevância dos carros, compressão das réplicas, ensaio de largada simultânea e verificação de carga com condutores na cidade.
- 0.7 • Seis estabelecimentos receberam percursos de compras, atendimento no caixa e saída com sacolas. As duas lojas Yokaze abrem e fecham com o relógio da cidade, detectam ocupação e sincronizam os painéis com os clientes.
- 0.7 • Exposição de peças com malha compartilhada nas quatro araras por loja, câmera de provador, iluminação local com três níveis, balcões mais baixos e restrição de atendimento ao interior do estabelecimento.

### 0.8 em desenvolvimento

- Áudio 3D do S15 com sete componentes, transições por rotação e carga, amostras sintéticas originais e captura reproduzível no porto.
- Suave como quarta opção persistente de qualidade, com iluminação neutra e impactos preservados.

### 0.8 em desenvolvimento • frota

- Salão físico de Tōto Motors com seleção de carrocerias, teste gratuito, compra e transferência entre jogadores. Protocolo 8.
- Perfis de carroceria e conjuntos de rodas para E30, Stingray, S15 V1 e viatura. Chassi, áudio e controles do S15 preservados.

### 0.8 em desenvolvimento • V7

- A derrapagem usa o trecho adaptado da mistura enviada, com controle independente de volume e ganho por composto.
- As transições da câmera seguem o movimento do carro em arco. A distância automática e o campo de visão respondem à velocidade medida.

### 0.8 em desenvolvimento • HUMAN

- Integra duas bases HUMAN, conjuntos Gala e Metrô, máscaras Oni e Sorriso, manequins e expositores em duas lojas.
- Compartilha a mesma pose entre peças, jogadores e pedestres, com ajuste da altura das passadas.
- Conserva o traje no banco do motorista em sessão local e nos dados replicados.

### 0.8 em revisão • issue 4

- 86fb45e preserva a reação de pedestres, o atendimento vinculado à ocorrência e o desvio de obstáculos.
- Corrige o enquadramento junto a postes e no túnel. [Comparação com 86fb45e](docs/qa-v08/camera).
- Expansão suspensa. O piloto artístico exige aprovação antes de qualquer adoção ampla.
- Reduz a interseção visual de pneus na guia e no pouso. Alinha a sombra aos apoios da suspensão. [Resultados e limites nos aros maiores](docs/qa-v08/rodas).
