# Retomada • 0.5

Base do S15 preservada em 90ab4d9. Migração de cidade em 85a9a62 e 3901647. A versão 0.4 está disponível no [GitHub privado](https://github.com/mascaradorado7-del/TOKYO-DRIFT-LAB/releases/tag/v0.4.0-city), em Git LFS na branch builds. Uma cópia limpa com Git LFS confirmou os SHA-256 de Android ARM64, Linux e Windows. O ambiente bloqueou o serviço de anexos da release. Os links na página de lançamento apontam para o commit da branch de pacotes.

A única entrada é tokyo.tscn. O mundo local e o servidor compartilham mapa, trânsito, física, regras de conta e sinalização. Ver [sessão de dois clientes](docs/multiplayer.md) e [ensaios](TEST_RESULTS.md). A conexão é restrita à própria máquina. O ensaio de caminhada com cem conexões durou 12 s. Necessários ensaios prolongados de movimento, carga mista com vários condutores, latência bidirecional, transações concorrentes de bens e validação física em aparelhos. A emulação Android segue em acompanhamento. Nenhum controle gráfico representa medição de FPS nos aparelhos indicados.

Próximos arquivos planejados são net/social.gd, economy/market.gd e world/catalog.gd para convites por UID, bloqueio, privacidade e negociação entre contas. Os demais sistemas continuam parciais. Manter a restrição a novos modelos de táxi e adiar a abertura comercial. Sem protocolo externo aberto ou voz pública.
