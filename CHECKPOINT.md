# Retomada • 0.6 em desenvolvimento

O código da branch [work](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/tree/work) evolui a partir da física de 90ab4d9. A [versão 0.5](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/v0.5.0-city) usa o código 5f2eca5. Os três downloads privados ficam em Git LFS no commit 2880036 de builds. Uma cópia limpa confirmou os SHA-256 dos pacotes. O ambiente bloqueou o serviço de anexos da release. Os links na página apontam para o commit dos pacotes. Linux e Windows sob Wine executaram os binários, inclusive como clientes da mesma cidade. Ainda falta executar o APK em aparelho.

O protocolo 6 integra net/social.gd, net/phone.gd, audio/voice.gd e world/catalog.gd à cidade e à sessão local. [Ensaios](TEST_RESULTS.md) e [instruções](docs/multiplayer.md). Em andamento o acompanhamento de carga prolongada e da inicialização Android por emulação. A validação do caminho de áudio cobre dados sintéticos. O único mapa segue sendo tokyo.tscn.

Próxima integração em economy/market.gd, net/server.gd e world/catalog.gd para negociação com propriedade exclusiva e persistência. Em seguida, testar múltiplos condutores e completar os interiores e as rotinas urbanas. Manter as comparações de física, a restrição a modelos novos de táxi e a introdução comercial adiada. Servidor restrito a 127.0.0.1.

## Registro de negociação

A negociação foi integrada e testada na cidade. Ver [procedimento](docs/negociacao.md), [ensaios](TEST_RESULTS.md) e [relatos](BUGS.md). A carga de 300 s com 100 conexões terminou. Não foi medido o caso de cem veículos. O passo seguinte é verificar postes com testes de choque em tests/fixtures_suite.gd e os respectivos suportes de iluminação e sinais em tools/bake_city.py. Os personagens permanecem com as malhas atuais a pedido do proprietário.
