# Relatos e reprodução

Um relato permanece aberto até existir um cenário reproduzível, uma alteração adequada e uma repetição do ensaio no mesmo local. Não há identificação pessoal, arquivos de conta ou dados de microfone nos registros.

| ID | Estado | Observação | Próximo ensaio na cidade |
|---|---|---|---|
| URB-01 | Corrigido nos ensaios de 0.6 | Faltavam colisores para 844 postes de iluminação, fiação e semáforos. | Os 844 passaram na sonda. Os três impactos e uma passagem livre passaram em tests/fixtures_suite.gd. Fazer acompanhamento em outras aproximações. |
| URB-02 | Corrigido nos cenários medidos | O pedestre sumia durante todo o atendimento e a testemunha saía cedo. | [Antes e depois](docs/qa-v08/urb02). O pedestre aguarda fora da pista até o encerramento do chamado. A equipe continua sendo uma simulação lógica. |
| URB-03 | Corrigido nos percursos de 0.7 | A sacola surgia na entrada e o morador ficava parado por até 26,15 s. | [Seis endereços, grupo, caixa e saída](docs/qa-v07/lojas/). Acompanhar filas em sessões longas, incluindo entrada de jogadores. |
| NET-01 | Corrigido em 48d0ab1 no ensaio local | Janela sem comandos de caminhada em execuções aceleradas. | Manter dez repetições e testes com perda e atraso em ambos os sentidos. |
| CAM-01 | Corrigido nos cenários medidos | Zoom extremo e cortes ao recuar contra um poste ou uma parede. | [1.231 amostras e comparação](docs/qa-v08/camera). Acompanhar colisões compostas e formatos de tela. |
| ROD-01 | Parcial | Interseção entre quina e borracha e em pousos no limite da suspensão. Em aros grandes há interseção residual do metal na guia. | [Limites medidos em seis carrocerias](docs/qa-v08/rodas). Preservar o chassi e os aros até nova decisão. |
| ROD-02 | Corrigido na rampa | Projeção de contato horizontal cortava a carroceria. | [Imagens na mesma posição](screenshots/v08/rodas). Acompanhar pisos não coplanares. |
| MOB-01 | Em investigação | Android 13 emulado sem KVM apresentou interrupções do sistema e um erro de compilação de shader no SwiftShader legado. | Tentar execução do pacote em outra versão Android e validar em aparelho físico quando disponível. |

A substituição dos personagens foi retomada com a autorização para HUMAN. Ver [integração](docs/human.md).
