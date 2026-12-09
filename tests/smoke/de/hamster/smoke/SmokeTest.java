package de.hamster.smoke;

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.lang.reflect.*;
import javax.swing.SwingUtilities;
import de.hamster.workbench.Workbench;
import de.hamster.model.HamsterFile;
import de.hamster.debugger.model.DebuggerModel;
import de.hamster.compiler.model.CompilerModel;
import de.hamster.simulation.model.*;

/**
 * Automatischer Funktionstest: startet die Workbench und prueft Java-,
 * Python-, Ruby- und Scheme-Programme, Stopp/Pause/Einzelschritt sowie das
 * Laden und Speichern von Dateien mit Umlauten. Aufruf ueber
 * tests/run-smoke-test.sh.
 */
public class SmokeTest {
    static List<String> failures = new ArrayList<>();
    static List<Throwable> uncaught = Collections.synchronizedList(new ArrayList<>());

    static void check(boolean ok, String msg) {
        System.out.println((ok ? "PASS " : "FAIL ") + msg);
        if (!ok) failures.add(msg);
    }

    static Workbench wb() { return Workbench.getWorkbench(); }
    static DebuggerModel dbg() { return wb().getDebuggerController().getDebuggerModel(); }
    static SimulationModel sim() { return wb().getSimulation().getSimulationModel(); }

    static HamsterFile write(String name, String content) throws Exception {
        File f = new File(de.hamster.workbench.Utils.HOME, name + ".ham");
        Files.write(f.toPath(), content.getBytes("UTF-8"));
        return HamsterFile.getHamsterFile(f.getAbsolutePath());
    }

    static void onEdt(Runnable r) throws Exception { SwingUtilities.invokeAndWait(r); }

    static boolean waitState(int state, long ms) throws Exception {
        long end = System.currentTimeMillis() + ms;
        while (System.currentTimeMillis() < end) {
            if (dbg().getState() == state) return true;
            Thread.sleep(100);
        }
        return dbg().getState() == state;
    }

    static void resetTerrain() throws Exception {
        onEdt(() -> { sim().setTerrain(new Terrain(10, 10)); });
        Thread.sleep(200);
    }

    static Hamster std() { return sim().getTerrain().getDefaultHamster(); }

    static void runJava(String name, String code, int expX, int expY) throws Exception {
        resetTerrain();
        HamsterFile hf = write(name, "/*imperative program*/" + code);
        boolean ok = compiler().compile(hf);
        check(ok, "Java: " + name + " kompiliert");
        if (!ok) return;
        dbg().setEnabled(false);
        dbg().start(hf);
        dbg().resume();
        check(waitState(DebuggerModel.NOT_RUNNING, 30000), "Java: " + name + " endet");
        Hamster h = std();
        check(h.getX() == expX && h.getY() == expY, "Java: " + name + " Position " + h.getX() + "," + h.getY() + " erwartet " + expX + "," + expY);
    }

    static void startScript(HamsterFile hf) throws Exception {
        dbg().setEnabled(false);
        onEdt(() -> dbg().start(hf, wb()));
    }

    interface Body { void run() throws Exception; }
    static void section(String name, Body b) {
        System.out.println("== " + name);
        try { b.run(); } catch (Throwable t) { t.printStackTrace(System.out); check(false, name + ": Ausnahme " + t); }
    }
    static CompilerModel compiler() throws Exception {
        Field f = wb().getComiler().getClass().getDeclaredField("compilerModel");
        f.setAccessible(true);
        return (CompilerModel) f.get(wb().getComiler());
    }

    public static void main(String[] args) throws Exception {
        Thread.setDefaultUncaughtExceptionHandler((t, e) -> { uncaught.add(e); System.out.println("UNCAUGHT in " + t.getName() + ": " + e); e.printStackTrace(System.out); });
        System.out.println("Java " + System.getProperty("java.version") + " (" + System.getProperty("java.vendor") + ")");
        Workbench.main(new String[0]);
        for (int i = 0; i < 100 && Workbench.getOnlyWorkbench() == null; i++) Thread.sleep(100);
        check(Workbench.getOnlyWorkbench() != null, "Workbench gestartet");
        Thread.sleep(2000);
        String mode = args.length > 0 ? args[0] : "all";

        section("Java-Programm", () -> runJava("SmokeJava", "void main() {\n    vor();\n    vor();\n    linksUm();\n}\n", 2, 0));

        HamsterFile py = write("SmokePy", "/*python program*/vor()\nvor()\nvor()\nlinksUm()\n");
        section("Python-Programm", () -> {
            resetTerrain();
            startScript(py);
            check(waitState(DebuggerModel.NOT_RUNNING, 30000), "Python: Programm endet");
            check(std().getX() == 3, "Python: Hamster bei x=" + std().getX() + " (erwartet 3)");
        });

        section("Python mit Schul-Befehlen (Aliase)", () -> {
            de.hamster.workbench.Utils.PYTHON_ALIAS_USAGE = true;
            de.hamster.workbench.Utils.PYTHON_ALIAS_VOR = "schritt";
            de.hamster.workbench.Utils.PYTHON_ALIAS_LINKSUM = "drehLinks";
            de.hamster.workbench.Utils.PYTHON_ALIAS_VORNFREI = "istDaPlatz";
            try {
                resetTerrain();
                HamsterFile al = write("SmokePyAlias", "/*python program*/while istDaPlatz():\n    schritt()\ndrehLinks()\n");
                startScript(al);
                check(waitState(DebuggerModel.NOT_RUNNING, 30000), "Python-Alias: Programm endet");
                check(std().getX() == 9, "Python-Alias: Hamster bis zur Wand gelaufen (x=" + std().getX() + ")");
            } finally {
                de.hamster.workbench.Utils.PYTHON_ALIAS_USAGE = false;
            }
        });

        section("Python Pause/Weiter/Stopp", () -> {
            resetTerrain();
            HamsterFile pyLoop = write("SmokePyLoop", "/*python program*/while True:\n    linksUm()\n");
            dbg().setDelay(50);
            startScript(pyLoop);
            Thread.sleep(1500);
            check(dbg().getState() == DebuggerModel.RUNNING, "Python-Endlosschleife läuft");
            int before = uncaught.size();
            onEdt(() -> dbg().pause());
            Thread.sleep(500);
            int d1 = std().getDir();
            Thread.sleep(1000);
            check(dbg().getState() == DebuggerModel.PAUSED && std().getDir() == d1, "Python: Pause hält das Programm an");
            onEdt(() -> dbg().stepInto(pyLoop));
            Thread.sleep(800);
            check(std().getDir() == (d1 + 3) % 4 || std().getDir() != d1, "Python: Einzelschritt führt einen Befehl aus (" + d1 + "->" + std().getDir() + ")");
            int d2 = std().getDir();
            Thread.sleep(800);
            check(std().getDir() == d2, "Python: nach Einzelschritt wieder pausiert");
            onEdt(() -> dbg().resume());
            Thread.sleep(1000);
            check(dbg().getState() == DebuggerModel.RUNNING, "Python: Weiter setzt fort");
            Thread ht = dbg().getHamsterThread();
            onEdt(() -> wb().stop());
            check(waitState(DebuggerModel.NOT_RUNNING, 5000), "Python: Stopp setzt Zustand zurück");
            Thread.sleep(1500);
            check(ht == null || !ht.isAlive(), "Python: Hamster-Thread beendet");
            check(uncaught.size() == before, "Python: Stopp ohne Ausnahme");
            resetTerrain();
            startScript(py);
            check(waitState(DebuggerModel.NOT_RUNNING, 30000) && std().getX() == 3, "Python: Programm nach Stopp erneut ausführbar");
        });

        section("Java Stopp", () -> {
            resetTerrain();
            HamsterFile jl = write("SmokeJavaLoop", "/*imperative program*/void main() {\n    while (true) { linksUm(); }\n}\n");
            check(compiler().compile(jl), "Java: Endlosschleife kompiliert");
            dbg().setEnabled(false);
            dbg().start(jl);
            dbg().resume();
            Thread.sleep(3000);
            check(dbg().getState() == DebuggerModel.RUNNING, "Java-Endlosschleife läuft");
            onEdt(() -> wb().stop());
            check(waitState(DebuggerModel.NOT_RUNNING, 10000), "Java: Stopp setzt Zustand zurück");
        });

        section("Ruby-Programm", () -> {
            resetTerrain();
            HamsterFile rb = write("SmokeRuby", "/*ruby program*/vor\nvor\n");
            startScript(rb);
            check(waitState(DebuggerModel.NOT_RUNNING, 60000), "Ruby: Programm endet");
            check(std().getX() == 2, "Ruby: Hamster bei x=" + std().getX() + " (erwartet 2)");
        });

        section("Scheme-Programm", () -> {
            resetTerrain();
            HamsterFile sc = write("SmokeScheme", "/*scheme program*/(define (start Territorium)\n(vor (vor Territorium))\n)");
            startScript(sc);
            check(waitState(DebuggerModel.NOT_RUNNING, 60000), "Scheme: Programm endet");
            check(std().getX() == 2, "Scheme: Hamster bei x=" + std().getX() + " (erwartet 2)");
        });

        section("Umlaute", () -> {
            HamsterFile um = write("SmokeUmlaut", "/*python program*/# Größe Ärger\nvor()\n");
            check(um.load().contains("Größe Ärger"), "Umlaute in UTF-8-Datei korrekt geladen");
            File legacy = new File(de.hamster.workbench.Utils.HOME, "SmokeLegacy.ham");
            Files.write(legacy.toPath(), "/*python program*/# Größe Ärger\nvor()\n".getBytes("windows-1252"));
            HamsterFile lf = HamsterFile.getHamsterFile(legacy.getAbsolutePath());
            check(lf.load().contains("Größe Ärger"), "Umlaute in alter Windows-1252-Datei korrekt geladen");
            lf.save("# Größe Ärger\nvor()\n");
            check(new String(Files.readAllBytes(legacy.toPath()), "UTF-8").contains("Größe Ärger"), "Gespeichert als UTF-8");
            HamsterFile ju = write("SmokeJavaUmlaut", "/*imperative program*/void main() {\n    String s = \"Größe\";\n    if (s.length() == 5) vor();\n}\n");
            resetTerrain();
            check(compiler().compile(ju), "Java mit Umlauten kompiliert");
            dbg().setEnabled(false); dbg().start(ju); dbg().resume();
            check(waitState(DebuggerModel.NOT_RUNNING, 30000) && std().getX() == 1, "Java-String mit Umlauten korrekt (x=" + std().getX() + ")");
        });

        if (!failures.isEmpty()) {
            // Ausgaben der Java-Programm-VM (RemoteRunner) zur Fehlersuche
            for (String n : new String[] { "sysout.txt", "syserr.txt" }) {
                File f = new File(de.hamster.workbench.Utils.LOGFOLDER + n);
                if (!f.exists()) f = new File(n);
                System.out.println("---- " + f.getAbsolutePath() + (f.exists() ? "" : " (fehlt)"));
                if (f.exists()) System.out.println(new String(Files.readAllBytes(f.toPath()), "UTF-8"));
            }
        }
        System.out.println("UNCAUGHT total: " + uncaught.size());
        System.out.println(failures.isEmpty() ? "ALL PASSED" : "FAILURES: " + failures.size());
        System.exit(failures.isEmpty() ? 0 : 1);
    }
}
