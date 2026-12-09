# Hamster-Simulator 3.1.0 Saldria-Edition
---------------------------------

(1)
Dieses Projekt basiert zu großen Teilen auf dem Hamstersimulator von Dr.-Ing. Dietrich Boles. Dabei wird die Version 2.9.6 als Basis verwendet. 
Das ursprüngliche Projekt ist verfügbar unter:
https://www.java-hamster-modell.de/index.html

(2)

Dieses Projekt wurde konkret für den Unterrichtseinsatz am vSG angepasst, so sind in der ./ressources/hamster.properties [NICHT IM HAUPTVERZEICHNIS!] alternative Python-Befehle einsetzbar.

(3)
Änderungen zum Original bestehen in:

- Entfernen von veralteten Datentypen (Observable, )
- Abbau von Compiler-Warnungen durch Nutzung zeigermäßerer Code-Strukturen
- Umstellung auf das Geräte-Look&Feel
- Dark Theme
- Update der verwendeten Grafiken
- Anpassungen am User-Interface um die Nutzung auf Touch-Geräten zu vereinfachen
- Hinzufügen einer Skalierungs-Option für die Menüleiste in der hamster.properties um das Anleiten durch Lehrkräfte zu vereifachen (Bessere Sichbarkeit am Beamer)

Ziel ist die weitere Verfügbarkeit für SchülerInnen und Lehrkräfte auf neueren Systemen sicherzustellen, da die Nutzung im Browser in Prüfungssituationen nicht umsetzbar ist und auch Legacy-JREs langsam aus dem Support-Zeitraum fallen

## Automatischer Funktionstest

`tests/run-smoke-test.sh` baut den Simulator (JDK 21 oder neuer) und prüft Java-, Python- (auch mit Schul-Befehlen), Ruby- und Scheme-Programme, Stopp/Pause/Einzelschritt sowie Umlaute in Programmdateien. Unter Linux ohne Bildschirm wird `xvfb-run` verwendet.

## Release erstellen

Unter **Actions > Release erstellen > Run workflow** die Versionsnummer (z. B. `3.2.0`) eingeben. Der Workflow führt zuerst den Funktionstest unter JDK 25 aus und erstellt dann einen GitHub-Release mit:

- `Hamstersimulator-<Version>-Saldria-Edition-Setup.exe`: Windows-Installer (NSIS, Quelle `installer/windows/hamstersimulator.nsi`) mit mitgelieferter Java-Laufzeit
- `…-portable-mit-Java.zip`: portable Windows-Variante inkl. Java-Laufzeit
- `…-portable-ohne-Java.zip`: portable Variante für ein installiertes JDK 21+ (Windows, Linux, macOS)

Lokal lässt sich der Programmordner mit `scripts/build-release.sh <Version> [--runtime]` bauen.
