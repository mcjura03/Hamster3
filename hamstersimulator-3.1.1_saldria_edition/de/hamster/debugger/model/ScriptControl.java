package de.hamster.debugger.model;

import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Steuert das Anhalten, Fortsetzen und Beenden von Hamsterprogrammen, die im
 * Simulator-Prozess selbst interpretiert werden (Python, Ruby, JavaScript,
 * Scheme, Prolog).
 * <p>
 * Seit Java 20 ist {@link Thread#stop()} nicht mehr verfuegbar. Programme werden
 * deshalb kooperativ beendet: Jeder Hamsterbefehl ruft {@link #checkpoint()}
 * auf. Wurde fuer den aktuellen Thread ein Stopp angefordert, wird dort ein
 * {@link ProgramStoppedError} geworfen, der das Programm beendet.
 */
public final class ScriptControl {

	private static final Set<Thread> stopRequested = ConcurrentHashMap.newKeySet();

	private static volatile boolean paused = false;

	private static volatile boolean singleStep = false;

	private ScriptControl() {
	}

	/** Fordert das Beenden des uebergebenen Programm-Threads an. */
	public static void requestStop(Thread thread) {
		paused = false;
		singleStep = false;
		if (thread != null && thread.isAlive()) {
			stopRequested.add(thread);
			thread.interrupt();
		}
	}

	/** Liefert true, wenn der aktuelle Thread beendet werden soll. */
	public static boolean isStopRequested() {
		return stopRequested.contains(Thread.currentThread());
	}

	/** Muss aufgerufen werden, wenn ein Programm-Thread endet. */
	public static void finished(Thread thread) {
		stopRequested.remove(thread);
	}

	public static void setPaused(boolean value) {
		singleStep = false;
		paused = value;
	}

	public static boolean isPaused() {
		return paused;
	}

	/** Laesst ein pausiertes Programm genau einen Befehl weiter laufen. */
	public static void step() {
		singleStep = true;
		paused = false;
	}

	/**
	 * Beendet das Programm, wenn ein Stopp angefordert wurde, ohne bei einer
	 * Pause zu warten. Wird nach jedem Hamsterbefehl aufgerufen.
	 */
	public static void checkStop() {
		if (isStopRequested()) {
			throw new ProgramStoppedError();
		}
	}

	/**
	 * Wird vor jedem Hamsterbefehl aufgerufen: wartet, solange das Programm
	 * pausiert ist, und beendet es, wenn ein Stopp angefordert wurde.
	 */
	public static void checkpoint() {
		while (paused && !isStopRequested()) {
			try {
				Thread.sleep(50);
			} catch (InterruptedException e) {
				// Stopp wird unten geprueft
			}
		}
		if (isStopRequested()) {
			throw new ProgramStoppedError();
		}
		if (singleStep) {
			singleStep = false;
			paused = true;
		}
	}
}
