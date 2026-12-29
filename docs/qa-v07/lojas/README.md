# Visitas em 0.7

Use Godot 4.7.2, Linux x86-64, CPU EPYC virtualizada e quatro núcleos disponíveis. Os ensaios de simulação usam Jolt, modo sem tela e 120 passos/s. A cena é a própria cidade de quatro setores.

- [Antes da alteração](antes-66b8e74.log) na base 66b8e74. Aplicaram-se as primeiras 18 verificações de visita individual. O morador entrava, recebia a sacola e permanecia em uma única posição por 9,30 a 26,15 s. Os controles novos de grupo e portas dependem do código posterior.
- [Visitas](visits_suite.log) repete as 18 observações e inclui os seis clientes juntos, o turno de atendimento e o fechamento em 13 momentos. Nas visitas individuais, a maior pausa foi 2,1 s. Os clientes de teste percorreram de 31,54 a 43,14 metros no interior. A fila chegou a quatro pessoas, na mesma ordem de chegada e pagamento, com uma única pessoa em atendimento. Uma cápsula de raio de 28 cm verificou o trajeto contra o mobiliário. A verificação de separação entre visitantes usa 49 cm entre centros.
- [Portas](doors_suite.log) abre dois clientes ENet com perfis efêmeros no mesmo processo. Houve saída após o fim do expediente, recusa da compra, reversão a partir do sensor, bloqueio físico com loja vazia e primeiro acesso na reabertura. As duas vitrines são independentes.
- [Física](physics_suite.log) compara as linhas de resultado do S15 com o [controle anterior](../rede/physics_suite.log). A duração de CPU varia com a máquina e as tarefas simultâneas.

Os horários e as posições iniciais são escolhidos pelo ensaio para repetir os casos na cidade. Não houve edição de contas de jogo nem substituição dos modelos dos personagens. Os testes isolados não cobrem todas as combinações de rotas, jogadores, obstáculos ou reconexões.

```sh
godot --headless --fixed-fps 120 -s tests/visits_suite.gd
godot --headless --fixed-fps 120 -s tests/doors_suite.gd
godot --headless --fixed-fps 120 -s tests/physics_suite.gd
godot --audio-driver Dummy --fixed-fps 10 --resolution 1152x648 -s tests/shop_views.gd -- /tmp/yokaze
```
