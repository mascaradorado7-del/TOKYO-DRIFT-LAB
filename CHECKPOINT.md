# Retomada • 0.6 em desenvolvimento

O código da branch [work](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/tree/work) evolui a partir da física de 90ab4d9. A [versão 0.5](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/v0.5.0-city) usa o código 5f2eca5. Os três downloads privados ficam em Git LFS no commit 2880036 de builds. Uma cópia limpa confirmou os SHA-256 dos pacotes. O ambiente bloqueou o serviço de anexos da release. Os links na página apontam para o commit dos pacotes. Linux e Windows sob Wine executaram os binários, inclusive como clientes da mesma cidade. Ainda falta executar o APK em aparelho.

O protocolo 6 integra net/social.gd, net/phone.gd, audio/voice.gd e world/catalog.gd à cidade e à sessão local. [Ensaios](TEST_RESULTS.md) e [instruções](docs/multiplayer.md). Em andamento o acompanhamento de carga prolongada e da inicialização Android por emulação. A validação do caminho de áudio cobre dados sintéticos. O único mapa segue sendo tokyo.tscn.

## Registro de negociação e colisões

A negociação foi integrada e testada na cidade. Ver [procedimento](docs/negociacao.md), [ensaios](TEST_RESULTS.md) e [relatos](BUGS.md). A carga de 300 s com 100 conexões a pé terminou. A regressão de postes foi reproduzida em bed2afa e corrigida. A última rodada passou em 387 verificações, incluindo os três tipos de suporte. Nenhum parâmetro do S15 mudou.

O ensaio em tests/motoring_suite.gd passou com dois condutores no mesmo terminal. Os dados de energia evidenciaram dupla contagem de danos, corrigida sem alterar a resolução dos impulsos. A nova rodada passou em 405 verificações. Segue a exportação de 0.6. Em seguida, medir carga progressiva com motoristas em tests/load_city.gd, revisar assistência a pedestres e completar as visitas às lojas. Manter as malhas atuais dos personagens, o servidor em 127.0.0.1, o táxi como único modelo novo de veículo e a abertura comercial adiada.
