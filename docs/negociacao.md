# Negociação na cidade

Disponível nas sessões do servidor local, com arquivos de conta separados do perfil offline. Siga as [instruções de conexão](multiplayer.md). Os dois clientes precisam usar o mesmo código do servidor. Os preços são em Fury, sem dinheiro real.

## Veículo

1. Pare o S15 próprio em Tōto Motors e desembarque. A pé, interaja com a loja. Escolha **Anúncios de jogadores** e **Anunciar o S15 ativo**.
2. Escolha o preço e revise a operação. Cancelar nessa etapa mantém o carro como estava. Confirmar retira o veículo de circulação e impede retirada ou revenda enquanto ele estiver anunciado. Para retirar o anúncio, abra o lote e confirme a retirada. O veículo volta a ficar disponível em **Retirar veículo**.
3. Outro jogador deve visitar a loja para consultar a exposição. O lote mostra o modelo, o valor, o estado mínimo dos componentes, o combustível e as peças registradas. O carro de exposição é uma cópia visual do S15, com as modificações cosméticas e sem colisão ou uso como veículo.
4. O interessado pode confirmar o preço anunciado mesmo com o vendedor fora da sessão. Se o vendedor estiver no estabelecimento, pode propor um valor menor. A proposta vence em 90 segundos, ao sair do local ou desconectar. A aceitação do valor proposto pelo vendedor conclui a compra. O comprador pode retirar a proposta antes do aceite.
5. Após a venda, o comprador recebe o registro original com os ajustes, combustível e estado. Use **Retirar veículo** na loja. A entrega não substitui automaticamente outro veículo que esteja ativo.

## Residência

Visite um dos imóveis negociáveis. A opção **Consultar titularidade** abre o registro daquele endereço. Uma residência sem titular pode ser comprada pelo preço da planta. Depois disso a venda depende de um anúncio do proprietário. A mobília acompanha o imóvel e não pode mudar durante a exposição. Cada jogador mantém a própria casa inicial de Aoba. Ela fica fora do registro de vendas.

## Limites do servidor

- As bandas de anúncios deste marco são uma decisão de balanceamento em avaliação. S15 de F$ 6.400 a F$ 10.000 em intervalos de F$ 100. Casas de F$ 5.000 a F$ 25.000 em incrementos de F$ 500. Mansão de F$ 100.000 a F$ 200.000 em incrementos de F$ 1.000.
- Exige carro ativo a menos de 8 m, parado a no máximo 0,5 m/s, sem retenção e com condição mínima de 95% em cada componente mecânico. O anúncio mantém a titularidade até a conclusão.
- A conta do comprador só pode gastar recursos livres após a reserva de táxi. Bloqueios entre as partes e restrições comerciais impedem a negociação. A consulta omite identificadores internos de titular e registro do veículo.
- Cada anúncio possui identificador exclusivo. Ofertas particulares existem só durante a sessão. O servidor revalida o local, o identificador, o preço e o patrimônio no momento da liquidação. Uma segunda compra de um anúncio encerrado falha. Não há taxas, empréstimos ou entrega de dinheiro avulso.
- O servidor local é o único escritor do diretório. Não abra dois servidores persistentes no mesmo diretório. A gravação cria um arquivo de intenção com o estado final do livro e das contas. Ao reiniciar, uma operação com intenção publicada é reaplicada em valores absolutos antes de aceitar jogadores. Uma falha posterior à intenção interrompe o serviço para impedir nova venda sobre um estado parcial. Falhas anteriores à intenção mantêm o estado anterior. Conflitos de propriedade da versão 0.5 ficam fora da venda para revisão.
- O teste de interrupção reproduz uma falha do processo entre arquivos. Resiliência a perda de energia, corrupção simultânea, restauração de backup externo, mais de uma instância de servidor e grandes inventários precisam de ensaios próprios. A exibição mostra as cores e os componentes instalados. Não restaura cada vértice de deformação individual.

## Roteiros de teste

```sh
godot --headless --fixed-fps 120 -s tests/market_suite.gd
godot --headless --fixed-fps 120 -s tests/trading_suite.gd
godot --audio-driver Dummy --fixed-fps 8 --resolution 1152x648 -s tests/trading_suite.gd -- --shots=/tmp/vendas
```

Os testes em sequência utilizam contas descartáveis, saldos iniciais de ensaio definidos no servidor e os locais físicos na cidade. As imagens do jogo são lidas do viewport do cliente. Não existem comandos públicos para conceder saldo ou teletransportar um jogador.
