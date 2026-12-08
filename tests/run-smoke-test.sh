#!/usr/bin/env bash
# Baut den Hamster-Simulator und fuehrt den automatischen Funktionstest aus.
#
# Voraussetzungen: JDK 21 oder neuer (javac/java im PATH), unter Linux ohne
# Bildschirm zusaetzlich xvfb-run.
#
# Aufruf aus dem Repository-Wurzelverzeichnis:  tests/run-smoke-test.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/hamstersimulator-3.1.1_saldria_edition"
BUILD="$ROOT/build/smoke"
WORK="$BUILD/work"

rm -rf "$BUILD"
mkdir -p "$BUILD/classes" "$WORK/Programme"

echo "== Kompiliere Simulator"
cd "$APP"
CP="$(ls lib/*.jar | tr '\n' ':')"
find de jsint jscheme -name '*.java' > "$BUILD/sources.txt"
javac -encoding UTF-8 -nowarn -Xlint:none -d "$BUILD/classes" -cp "$CP" @"$BUILD/sources.txt"
cp -r resources "$BUILD/classes/"
find de jsint jscheme -type f ! -name '*.java' | while read -r f; do
  mkdir -p "$BUILD/classes/$(dirname "$f")"
  cp "$f" "$BUILD/classes/$f"
done

echo "== Kompiliere Test"
javac -encoding UTF-8 -nowarn -d "$BUILD/classes" -cp "$BUILD/classes:$CP" \
  "$ROOT/tests/smoke/de/hamster/smoke/SmokeTest.java"

# Testlauf in einem eigenen Arbeitsordner, damit das Repo sauber bleibt.
cp -r "$APP"/{lib,data,hamster.properties,prolog} "$WORK/"
sed -i.bak 's/^ruby=false/ruby=true/; s/^scheme=false/scheme=true/' "$WORK/hamster.properties"
cd "$WORK"
CP="$BUILD/classes:$(ls "$WORK"/lib/*.jar | tr '\n' ':')"
JAVA_ARGS=(--add-opens java.base/java.lang=ALL-UNNAMED -cp "$CP" de.hamster.smoke.SmokeTest)

echo "== Starte Funktionstest"
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
  xvfb-run -a -s "-screen 0 1400x900x24" java "${JAVA_ARGS[@]}"
else
  java "${JAVA_ARGS[@]}"
fi
