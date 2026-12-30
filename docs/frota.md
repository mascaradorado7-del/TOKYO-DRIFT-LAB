# Tōto Motors e veículos de AssenstV1

## Jogar

Visite Tōto Motors a pé e use **Próximo modelo** para examinar cada carro. O teste gratuito aparece para quem ainda não tem veículo ativo. Escolha **Comprar veículo** e confirme o valor de F$ 9.000. A pintura, a garagem, a retirada e os anúncios usam o mesmo identificador do modelo. Salvos anteriores sem identificador carregam o S15 de referência. A Thunderbolt fica reservada à patrulha.

O cliente escolhe apenas um ID. O servidor confere o catálogo civil, a posição, o estado da conta e o saldo. Um observador recebe o modelo junto com o visual do jogador quando a versão muda. O protocolo 8 exige cliente e servidor atualizados. O veículo de exposição fica congelado, sem contatos, em uma baia separada dentro da loja.

## Escala e dinâmica

Os identificadores s15, e30, stingray, s15_v1, reto e interceptor usam um chassi de validação comum. O S15 original é o padrão. As demais carrocerias são adaptações visuais, com proporções ajustadas ao entre-eixos de 2,525 m, comprimento de 4,445 m, raio de rolagem de 315,95 mm e pivôs existentes. Mantêm o SR20DET sintético, a transmissão, o consumo, o tanque, o peso, a colisão e a suspensão do S15. F$ 9.000 é o preço desse chassi na economia de teste. Não há promessa de especificações mecânicas dos carros reais representados pelas outras carrocerias.

A conversão preserva o alinhamento dos eixos por trechos e traz apenas um conjunto de roda para os quatro cubos simulados. Aberturas e amassados usam regiões de triângulos agrupadas em torno dos pivôs do chassi. Quando o arquivo original é uma superfície única, uma emenda aberta pode ficar irregular. O cockpit é uma combinação da base e das partes disponíveis. Vidros, iluminação e conectores são aproximações visuais. A carroceria importada nunca cria corpos de física.

### Reto Tokio

A referência listada inicialmente com as máscaras é um automóvel digitalizado. A adaptação recorta os quatro pneus estáticos e replica a face do aro traseiro sobre os quatro cubos simulados, com banda de rodagem do chassi base. O conversor também separa os vidros e os painéis vermelhos por posição e cor na textura. A pintura altera a região vermelha, preservando as inscrições. O recorte por triângulo pode deixar contornos serrilhados, sobretudo nos vidros e para-lamas.

## Reprodução

Os modelos convertidos já estão no repositório. Para refazer as conversões com os originais em uma pasta externa, use Python 3, NumPy, Pillow, SciPy e meshoptimizer 0.2.30a0. Mantenha os dois diretórios de trabalho fora do projeto.

```sh
python3 tools/import_v1/intake.py /dados/anexos /dados/aceitos
python3 tools/import_v1/cars.py /dados/aceitos
python3 tools/import_v1/scan_car.py /dados/aceitos
python3 tools/import_v1/credits.py
godot --headless --import
godot --headless --fixed-fps 120 --script tests/fleet_suite.gd
godot --headless --fixed-fps 120 --script tests/fleet_net_suite.gd
godot --fixed-fps 12 --resolution 1280x720 --script tests/showroom_capture.gd -- /tmp/loja
godot --fixed-fps 12 --resolution 1280x720 --script tests/body_capture.gd -- /tmp/rua
```

Os ensaios de condução executam em sequência os mesmos comandos a 120 Hz em uma avenida da cidade. Cada passagem compara 35 números por passo durante 650 passos de aceleração, curva e frenagem, desde o contato das rodas até a orientação e rotação do chassi. Um ensaio separado aplica uma carga localizada à malha frontal. Essa carga serve para verificar a deformação visual. Os impactos dinâmicos são cobertos pela suíte de física. [Medições](qa-v08/frota/) e [capturas do Godot](../screenshots/v08/frota/).
