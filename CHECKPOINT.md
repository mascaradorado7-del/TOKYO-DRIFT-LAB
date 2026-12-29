# Retomada • após 0.6

O código da branch [work](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/tree/work) evolui a partir da física de 90ab4d9. A [versão 0.6](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/v0.6.0-city) usa o código 659ea8f. Os três pacotes estão em Git LFS no commit 27b5988 de builds. Uma cópia limpa confirmou os SHA-256 dos downloads. Linux e Windows sob Wine abriram a cidade. A execução de diagnóstico em Android x86-64 chegou à exploração a pé com áudio desativado. [Evidências](screenshots/v06/android/README.md). Ainda falta executar o APK ARM64 em aparelho.

O protocolo 6 integra net/social.gd, net/phone.gd, audio/voice.gd e world/catalog.gd à cidade e à sessão local. [Ensaios](TEST_RESULTS.md) e [instruções](docs/multiplayer.md). Em andamento o acompanhamento de carga prolongada e da inicialização Android por emulação. A validação do caminho de áudio cobre dados sintéticos. O único mapa segue sendo tokyo.tscn.

## Registro de negociação e colisões

A negociação foi integrada e testada na cidade. Ver [procedimento](docs/negociacao.md), [ensaios](TEST_RESULTS.md) e [relatos](BUGS.md). A carga de 300 s com 100 conexões a pé terminou. A regressão de postes foi reproduzida em bed2afa e corrigida. A última rodada passou em 387 verificações, incluindo os três tipos de suporte. Nenhum parâmetro do S15 mudou.

O ensaio em tests/motoring_suite.gd passou com dois condutores no mesmo terminal. Os dados de energia evidenciaram dupla contagem de danos, corrigida sem alterar a resolução dos impulsos. A nova rodada passou em 405 verificações. Após a exportação de 0.6, medir a carga progressiva com motoristas em tests/load_city.gd, revisar assistência a pedestres e completar as visitas às lojas. Manter as malhas atuais dos personagens, o servidor em 127.0.0.1, o táxi como único modelo novo de veículo e a abertura comercial adiada.
