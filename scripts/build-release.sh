#!/usr/bin/env bash
# Baut die Release-Dateien des Hamster-Simulators.
#
#   scripts/build-release.sh <version> [--runtime]
#
# Ergebnis in build/release:
#   stage/app/        Programmordner (JAR, lib/, data/, Programme/, ...)
#   stage/app/jdk/    mitgelieferte Java-Laufzeit (nur mit --runtime, per jlink)
#
# Laeuft unter Linux, macOS und Windows (Git Bash). Voraussetzung: JDK 21+
# (javac, jar, jlink) im PATH.
set -euo pipefail

VERSION="${1:?Version fehlt, z. B. 3.2.0}"
WITH_RUNTIME=0
[ "${2:-}" = "--runtime" ] && WITH_RUNTIME=1

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/hamstersimulator-3.1.1_saldria_edition"
OUT="$ROOT/build/release"
CLASSES="$OUT/classes"
STAGE="$OUT/stage/app"
MAINJAR="HamsterSimulator-${VERSION}_Saldria-Edition.jar"

BIN=""  # javac/jar/jlink aus dem PATH

rm -rf "$OUT"
mkdir -p "$CLASSES" "$STAGE/lib"

echo "== Kompiliere Quellcode"
cd "$APP"
find de jsint jscheme -name '*.java' > "$OUT/sources.txt"
"${BIN}javac" -encoding UTF-8 -nowarn -Xlint:none -g --release 21 \
  -cp "lib/*" -d "$CLASSES" @"$OUT/sources.txt"
cp -r resources "$CLASSES/"
find de jsint jscheme -type f ! -name '*.java' | while read -r f; do
  mkdir -p "$CLASSES/$(dirname "$f")"
  cp "$f" "$CLASSES/$f"
done

echo "== Baue $MAINJAR"
CLASSPATH_ENTRIES=""
for j in lib/*.jar; do CLASSPATH_ENTRIES="$CLASSPATH_ENTRIES $j"; done
{
  echo "Manifest-Version: 1.0"
  echo "Main-Class: de.hamster.workbench.Workbench"
  echo "Implementation-Title: Hamstersimulator Saldria-Edition"
  echo "Implementation-Version: $VERSION"
  echo "SplashScreen-Image: splashscreen.png"
  echo "Add-Opens: java.base/java.lang"
  echo "Enable-Native-Access: ALL-UNNAMED"
  # Manifest-Zeilen duerfen max. 72 Bytes lang sein -> fold
  echo "Class-Path:$CLASSPATH_ENTRIES" | fold -w 70 | sed '2,$s/^/ /'
} > "$OUT/MANIFEST.MF"
cp splashscreen.png "$CLASSES/"
"${BIN}jar" --create --file "$STAGE/$MAINJAR" --manifest "$OUT/MANIFEST.MF" -C "$CLASSES" .

echo "== Stelle Programmordner zusammen"
cp lib/*.jar "$STAGE/lib/"
cp -r data handbuch API prolog licences "$STAGE/"
cp LICENCE.txt README.txt splashscreen.png hamster3.ico hamster.properties "$STAGE/"
cp "$OUT/MANIFEST.MF" "$STAGE/"
mkdir -p "$STAGE/Programme"
cp -r Programme/beispielprogramme "$STAGE/Programme/"
echo "$MAINJAR" > "$OUT/mainjar.txt"

if [ "$WITH_RUNTIME" = 1 ]; then
  echo "== Erzeuge Java-Laufzeit mit jlink"
  # Der Simulator braucht Compiler (jdk.compiler) und Debugger (jdk.jdi,
  # jdk.jdwp.agent), weil er Hamsterprogramme selbst uebersetzt und ausfuehrt.
  MODULES="java.se,jdk.compiler,jdk.jdi,jdk.jdwp.agent,jdk.unsupported,jdk.zipfs,jdk.charsets,jdk.localedata,jdk.accessibility,jdk.management,jdk.crypto.cryptoki,jdk.net,jdk.attach"
  "${BIN}jlink" --add-modules "$MODULES" --strip-debug --no-header-files --no-man-pages \
    --output "$STAGE/jdk"
fi

# ---- Startskripte (Windows: CRLF) ----
crlf() { sed 's/$/\r/'; }
JAVA_OPTS='-splash:splashscreen.png --enable-native-access=ALL-UNNAMED --add-opens java.base/java.lang=ALL-UNNAMED'

# Mit mitgelieferter Laufzeit (Installer und portable Variante "mit Java")
crlf > "$STAGE/Hamstersimulator mit Konsole starten.cmd" <<CMD
@echo off
rem Startet den Hamstersimulator mit sichtbarer Konsole (zur Fehlersuche).
cd /d "%~dp0"
"%~dp0jdk\bin\java.exe" $JAVA_OPTS -cp "$MAINJAR;lib\*" de.hamster.workbench.Workbench
echo.
echo Der Hamstersimulator wurde beendet (Exitcode %ERRORLEVEL%).
pause
CMD

LAUNCH_RT="$OUT/launchers/mit-java"
LAUNCH_NO="$OUT/launchers/ohne-java"
mkdir -p "$LAUNCH_RT" "$LAUNCH_NO"

crlf > "$LAUNCH_RT/Hamstersimulator starten.cmd" <<CMD
@echo off
rem Startet den Hamstersimulator mit der mitgelieferten Java-Laufzeit.
cd /d "%~dp0"
start "" "%~dp0jdk\bin\javaw.exe" $JAVA_OPTS -cp "$MAINJAR;lib\*" de.hamster.workbench.Workbench
CMD

# Ohne Laufzeit: nutzt ein installiertes JDK 21+ (JAVA_HOME oder PATH)
crlf > "$LAUNCH_NO/Hamstersimulator starten.cmd" <<CMD
@echo off
rem Startet den Hamstersimulator mit einem installierten JDK (Version 21 oder neuer).
rem Ein reines JRE genuegt nicht, weil der Simulator Java-Programme selbst kompiliert.
cd /d "%~dp0"
set "JAVAW=javaw.exe"
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\javaw.exe" set "JAVAW=%JAVA_HOME%\bin\javaw.exe"
start "" "%JAVAW%" $JAVA_OPTS -cp "$MAINJAR;lib\*" de.hamster.workbench.Workbench
CMD

crlf > "$LAUNCH_NO/Hamstersimulator mit Konsole starten.cmd" <<CMD
@echo off
rem Startet den Hamstersimulator mit sichtbarer Konsole (zur Fehlersuche).
cd /d "%~dp0"
set "JAVA=java.exe"
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\java.exe" set "JAVA=%JAVA_HOME%\bin\java.exe"
"%JAVA%" -version
"%JAVA%" $JAVA_OPTS -cp "$MAINJAR;lib\*" de.hamster.workbench.Workbench
echo.
echo Der Hamstersimulator wurde beendet (Exitcode %ERRORLEVEL%).
pause
CMD

cat > "$LAUNCH_NO/hamstersimulator.sh" <<SH
#!/bin/sh
# Startet den Hamstersimulator unter Linux/macOS mit einem installierten JDK 21+.
cd "\$(dirname "\$0")"
JAVA="\${JAVA_HOME:+\$JAVA_HOME/bin/}java"
exec "\$JAVA" $JAVA_OPTS -cp "$MAINJAR:lib/*" de.hamster.workbench.Workbench "\$@"
SH
chmod +x "$LAUNCH_NO/hamstersimulator.sh"

# ---- Portable Varianten zusammenstellen ----
NAME="Hamstersimulator-${VERSION}-Saldria-Edition"
PORT_NO="$OUT/portable/ohne-java/$NAME"
mkdir -p "$PORT_NO"
( cd "$STAGE" && tar cf - --exclude=./jdk --exclude="./Hamstersimulator mit Konsole starten.cmd" . ) | ( cd "$PORT_NO" && tar xf - )
cp "$LAUNCH_NO"/* "$PORT_NO/"
if [ "$WITH_RUNTIME" = 1 ]; then
  PORT_RT="$OUT/portable/mit-java/$NAME"
  mkdir -p "$PORT_RT"
  ( cd "$STAGE" && tar cf - . ) | ( cd "$PORT_RT" && tar xf - )
  cp "$LAUNCH_RT"/* "$PORT_RT/"
fi

echo "Fertig: $STAGE"
