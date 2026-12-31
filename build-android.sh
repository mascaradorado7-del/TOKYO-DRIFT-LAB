#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh build.sh
sdk="${ANDROID_HOME:?Informe ANDROID_HOME}"
export PATH="$sdk/build-tools/${BUILD_TOOLS:-36.0.0}:$sdk/platform-tools:$PATH"
lib="$sdk/platforms/android-35/android.jar"
ecj="${ECJ_JAR:?Informe ECJ_JAR com caminho absoluto para o compilador Eclipse}"
mkdir -p dist/android/assets dist/android/bin
cp dist/Aurora.html dist/android/assets/Serra3.html
cd dist/android
java -jar "$ecj" -1.8 -nowarn -bootclasspath "$lib" -d bin ../../android/Serra.java
d8 --min-api 26 --lib "$lib" --output . bin/br/ilhaaurora/serra3/*.class
aapt package -f -M ../../android/AndroidManifest.xml -A assets -S ../../android/res -I "$lib" -F unsigned.apk
zip -q unsigned.apk classes.dex
zipalign -f 4 unsigned.apk aligned.apk
if [ ! -f local-test.p12 ];then
 keytool -genkeypair -keystore local-test.p12 -storepass android -alias serra -keypass android -keyalg RSA -keysize 2048 -validity 3300 -dname 'CN=Serra Local Test'
fi
apksigner sign --ks local-test.p12 --ks-pass pass:android --out ../Aurora.apk aligned.apk
apksigner verify --verbose ../Aurora.apk
