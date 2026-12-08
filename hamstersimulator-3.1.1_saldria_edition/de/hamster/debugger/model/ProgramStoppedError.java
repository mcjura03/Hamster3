package de.hamster.debugger.model;

/**
 * Wird in einem interpretierten Hamsterprogramm geworfen, wenn der Benutzer
 * das Programm ueber "Stopp" beendet. Es handelt sich bewusst um einen
 * {@link Error}, damit er nicht von gewoehnlichen Exception-Handlern
 * abgefangen wird.
 */
public class ProgramStoppedError extends Error {

	private static final long serialVersionUID = 1L;

	public ProgramStoppedError() {
		super("Programm wurde gestoppt", null, false, false);
	}
}
