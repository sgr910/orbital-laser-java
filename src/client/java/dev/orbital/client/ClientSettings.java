package dev.orbital.client;

import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.renderpearl.api.device.DeviceType;
import dev.orbital.OrbitalMod;
import java.io.Reader;
import java.io.Writer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;
import net.fabricmc.loader.api.FabricLoader;

/**
 * This player's own settings for how the strikes are drawn (config/orbital-laser-client.properties):
 * effect_resolution, the share of the screen's resolution the lasers' effects are worked out at (100, 50 or 25, or auto:
 * 25 on a card built into the processor, 100 on others).
 */
public final class ClientSettings {
	private static final Path FILE = FabricLoader.getInstance().getConfigDir().resolve("orbital-laser-client.properties");
	private static String resolution;
	private static boolean precompile = false;
	private static float scale = -1;

	private ClientSettings() {}

	private static void load() {
		Properties p = new Properties();
		p.setProperty("effect_resolution", "auto");
		try {
			if (Files.exists(FILE)) {
				try (Reader r = Files.newBufferedReader(FILE)) {
					p.load(r);
				}
			}
		} catch (Exception e) {
			OrbitalMod.LOGGER.warn("could not read {}: {}", FILE, e.toString());
		}
		set(p.getProperty("effect_resolution", "auto").trim(), false);
		precompile = p.getProperty("precompile", "false").trim().equalsIgnoreCase("true");
	}

	static String resolution() {
		if (resolution == null) {
			load();
		}
		return resolution;
	}

	/** Sets effect_resolution (auto, 100, 50 or 25); false for anything else. */
	static boolean set(String v, boolean save) {
		v = v.toLowerCase().replace("%", "");
		if (!v.equals("auto") && !v.equals("100") && !v.equals("50") && !v.equals("25")) {
			return false;
		}
		resolution = v;
		scale = -1;
		if (save) {
			save();
		}
		return true;
	}

	/** precompile: every laser's pass compiled at the title screen, as a shader pack's are as the game loads. */
	static boolean precompile() {
		resolution();
		return precompile;
	}

	static void setPrecompile(boolean on) {
		resolution();
		precompile = on;
		save();
	}

	private static void save() {
		{
			String v = resolution;
			try {
				Properties p = new Properties();
				p.setProperty("effect_resolution", v);
				p.setProperty("precompile", Boolean.toString(precompile));
				try (Writer w = Files.newBufferedWriter(FILE)) {
					p.store(w, "Orbital Laser: how the strikes are drawn on this computer. effect_resolution: auto, 100, 50 or 25"
							+ " (the share of the screen's resolution the effects are worked out at; lower is lighter on the card)."
							+ " precompile: true compiles every laser's effect at the title screen, false only the laser picked, when it is picked");
				}
			} catch (Exception e) {
				OrbitalMod.LOGGER.warn("could not write {}: {}", FILE, e.toString());
			}
		}
	}

	/** The scale the passes are drawn at. */
	static float scale() {
		if (scale < 0) {
			String r = resolution();
			if (r.equals("auto")) {
				DeviceType t = DeviceType.DISCRETE;
				try {
					t = RenderSystem.getDevice().getDeviceInfo().type();
				} catch (Throwable ignored) {
				}
				// (a card built into the processor shares it with the game: a quarter of the pixels, a sixteenth of the work)
				scale = (t == DeviceType.DISCRETE || t == DeviceType.OTHER) ? 1f : 0.25f;
				OrbitalMod.LOGGER.info("[pass] the card is {}: the effects are drawn at {}%", t, Math.round(scale * 100));
			} else {
				scale = Integer.parseInt(r) / 100f;
			}
		}
		return scale;
	}
}
