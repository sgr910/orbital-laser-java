package dev.orbital.horizon;

import dev.orbital.OrbitalMod;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.HashMap;
import java.util.HashSet;
import java.util.HexFormat;
import java.util.Map;
import java.util.Set;

/**
 * Which of the translated passes (assets/orbital/shaders/post) a WGSL pass the mod hands over is: by the SHA-1 of its source
 * (tools/convert_passes.py writes the index).
 */
public final class PassIndex {
	private static final Map<String, String> BY_HASH = new HashMap<>();
	private static final Set<String> UNKNOWN = new HashSet<>();

	private PassIndex() {}

	private static synchronized void load() {
		if (!BY_HASH.isEmpty()) {
			return;
		}
		try (InputStream in = PassIndex.class.getResourceAsStream("/assets/orbital/passes.txt")) {
			BufferedReader r = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8));
			String line;
			while ((line = r.readLine()) != null) {
				String[] p = line.trim().split(" ");
				if (p.length == 2) {
					BY_HASH.put(p[0], p[1]);
				}
			}
		} catch (Exception e) {
			OrbitalMod.LOGGER.error("could not read the pass index", e);
		}
	}

	/** The pass's name, or "" for one that wasn't translated. */
	public static synchronized String name(String wgsl) {
		load();
		String h;
		try {
			h = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-1").digest(wgsl.getBytes(StandardCharsets.UTF_8)));
		} catch (Exception e) {
			throw new IllegalStateException(e);
		}
		String n = BY_HASH.get(h);
		if (n == null) {
			if (UNKNOWN.add(h)) {
				OrbitalMod.LOGGER.warn("[pass] the mod handed over a pass that was not translated ({} chars, sha1 {}): it is left out", wgsl.length(), h);
			}
			return "";
		}
		return n;
	}
}
