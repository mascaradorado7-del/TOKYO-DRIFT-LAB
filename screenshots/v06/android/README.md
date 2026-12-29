# Android • execução de diagnóstico

Godot 4.7.2 em imagem de sistema Android 9, API 28 x86-64, 854 × 480, 2.048 MiB, CPU emulada por TCG, ANGLE e SwiftShader. Código 371a15f. Única opção adicional no preset AndroidX64 fora da árvore de produção, `command_line/extra_args="--audio-driver Dummy --max-fps 15 --verbose"`. O pacote de diagnóstico é diferente do APK ARM64 publicado em 659ea8f. O limite de quadros é um parâmetro, sem medição correspondente. [Inicialização e hash](../../../docs/qa-v06/android/inicio.log).

- [Escolha em Aoba](personagem.png) após dispensar o aviso do Android sobre tela cheia.
- [Entrada na cidade](aoba.png) depois de tocar na opção de início.
- [Caminhada](caminhando.png) com o controle de avanço pressionado.

As capturas vieram de `adb exec-out screencap -p` sem composição. O UID na imagem é de um perfil local temporário. Não houve validação de GPU, toque simultâneo, autonomia, taxa de quadros ou tempo de inicialização de um telefone físico.
