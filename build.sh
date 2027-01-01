#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p dist
cat src/core.js src/atmosphere.js src/pbr.js src/scene.js src/ground.js src/biome.js src/places.js src/coachwork.js src/vehicle.js src/routes.js src/ribbons.js src/pad.js src/rewind.js src/dynamics.js src/drive.js src/events.js src/lite.js >dist/game.js
node --check dist/game.js
{
 cat src/layout.html
 for image in horizon surface;do
  printf '<script id="%s" type="text/plain">data:image/jpeg;base64,' "$image"
  base64 <"assets/$image.jpg" | tr -d '\n'
  printf '</script>\n'
 done
 printf '<script>/*\n'
 cat vendor/LICENSE
 printf '*/\n'
 cat vendor/three.min.js
 echo
 echo '</script><script>'
 cat dist/game.js
 echo '</script></html>'
} >dist/Aurora.html
