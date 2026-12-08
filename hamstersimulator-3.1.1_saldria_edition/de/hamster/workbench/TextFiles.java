package de.hamster.workbench;

import java.io.File;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.Charset;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

/**
 * Liest und schreibt Hamsterprogramme mit fester Zeichenkodierung.
 * <p>
 * Neue Dateien werden immer als UTF-8 gespeichert. Beim Lesen wird zuerst
 * UTF-8 versucht; ist die Datei kein gueltiges UTF-8 (z. B. mit einer aelteren
 * Version unter Windows gespeichert), wird sie als Windows-1252 gelesen.
 * So bleiben Umlaute in alten und neuen Dateien erhalten, unabhaengig von der
 * Standardkodierung des Betriebssystems bzw. der Java-Version.
 */
public final class TextFiles {

	private static final Charset LEGACY = Charset.forName("windows-1252");

	private TextFiles() {
	}

	public static String decode(byte[] bytes) {
		if (bytes == null) {
			return "";
		}
		int offset = 0;
		if (bytes.length >= 3 && (bytes[0] & 0xFF) == 0xEF && (bytes[1] & 0xFF) == 0xBB
				&& (bytes[2] & 0xFF) == 0xBF) {
			offset = 3; // UTF-8-BOM ueberspringen
		}
		try {
			return StandardCharsets.UTF_8.newDecoder().onMalformedInput(CodingErrorAction.REPORT)
					.onUnmappableCharacter(CodingErrorAction.REPORT)
					.decode(ByteBuffer.wrap(bytes, offset, bytes.length - offset)).toString();
		} catch (CharacterCodingException e) {
			return new String(bytes, LEGACY);
		}
	}

	public static String read(File file) throws IOException {
		return decode(Files.readAllBytes(file.toPath()));
	}

	public static void write(File file, String text) throws IOException {
		Files.write(file.toPath(), text.getBytes(StandardCharsets.UTF_8));
	}
}
