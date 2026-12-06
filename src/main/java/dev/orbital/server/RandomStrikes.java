package dev.orbital.server;

import dev.orbital.OrbitalMod;
import java.io.Reader;
import java.io.Writer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Properties;
import java.util.Random;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.core.BlockPos;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.level.levelgen.Heightmap;

/**
 * Strikes that come on their own: every so often a laser falls somewhere near a player, no one firing it. The strike
 * runs in that player's session, so everyone near sees and hears it as any other.
 * Settings: config/orbital-laser-random.properties, or {@code /orbital random ...}.
 */
final class RandomStrikes {
	static final List<String> ALL = List.of("plasma", "godly", "blackhole", "meteor", "mothership", "downfall", "planetkiller",
			"crystalbloom", "sinkhole", "payload", "nuke", "rod", "supercell", "hurricane", "tsunami", "fold", "supervolcano",
			"skybreak", "carpetbomb", "worldeater", "convergence");
	/** All of them by default. */
	static final List<String> DEFAULT = ALL;

	static boolean on;
	static int everySeconds = 60;
	static int near = 48;
	static int far = 160;
	static List<String> lasers = new ArrayList<>(DEFAULT);
	static boolean announce = true;

	private static final Random RANDOM = new Random();
	private static long due = -1;
	private static int tries;
	private static boolean once;
	/** The lasers still to come before any comes again (a shuffled round of the list), and the last few that fell. */
	private static final java.util.ArrayDeque<String> BAG = new java.util.ArrayDeque<>();
	private static final java.util.ArrayDeque<String> RECENT = new java.util.ArrayDeque<>();

	/** The next laser: every one in the list falls once, in a random order, before any falls again; and a new round
	 *  does not start with one that just fell. */
	private static String next() {
		BAG.removeIf(k -> !lasers.contains(k));
		if (BAG.isEmpty()) {
			List<String> round = new ArrayList<>(lasers);
			java.util.Collections.shuffle(round, RANDOM);
			// (those that fell last go to the end of the new round, the latest last: no laser comes back soon after it fell)
			List<String> recent = new ArrayList<>(RECENT);
			java.util.Collections.reverse(recent);
			for (String k : recent) {
				if (round.remove(k)) {
					round.add(k);
				}
			}
			BAG.addAll(round);
		}
		return BAG.peekFirst();
	}

	private static void fell(String laser) {
		BAG.remove(laser);
		RECENT.addFirst(laser);
		while (RECENT.size() > Math.min(lasers.size() - 1, Math.max(2, lasers.size() / 2))) {
			RECENT.removeLast();
		}
	}

	private RandomStrikes() {}

	private static Path file() {
		return FabricLoader.getInstance().getConfigDir().resolve("orbital-laser-random.properties");
	}

	static void load() {
		Properties p = new Properties();
		try {
			if (Files.exists(file())) {
				try (Reader r = Files.newBufferedReader(file())) {
					p.load(r);
				}
			}
		} catch (Exception e) {
			OrbitalMod.LOGGER.warn("could not read {}: {}", file(), e.toString());
		}
		on = Boolean.parseBoolean(p.getProperty("enabled", "false").trim());
		everySeconds = Math.max(5, intOf(p.getProperty("every_seconds"), 60));
		near = Math.max(0, intOf(p.getProperty("min_distance"), 48));
		far = Math.max(near + 1, intOf(p.getProperty("max_distance"), 160));
		announce = Boolean.parseBoolean(p.getProperty("announce", "true").trim());
		dev.orbital.world.WorldOps.lethal = Boolean.parseBoolean(p.getProperty("players_take_damage", "true").trim());
		String l = p.getProperty("lasers", "default").trim();
		lasers = parse(l);
		if (lasers.isEmpty()) {
			lasers = new ArrayList<>(DEFAULT);
		}
		due = -1;
	}

	static void save() {
		Properties p = new Properties();
		p.setProperty("enabled", Boolean.toString(on));
		p.setProperty("every_seconds", Integer.toString(everySeconds));
		p.setProperty("min_distance", Integer.toString(near));
		p.setProperty("max_distance", Integer.toString(far));
		p.setProperty("announce", Boolean.toString(announce));
		p.setProperty("players_take_damage", Boolean.toString(dev.orbital.world.WorldOps.lethal));
		p.setProperty("lasers", String.join(",", lasers));
		try (Writer w = Files.newBufferedWriter(file())) {
			p.store(w, "Orbital Laser: strikes that fall on their own near a random player. lasers: a comma list, all or default.");
		} catch (Exception e) {
			OrbitalMod.LOGGER.warn("could not write {}: {}", file(), e.toString());
		}
	}

	private static int intOf(String s, int fallback) {
		try {
			return s == null ? fallback : Integer.parseInt(s.trim());
		} catch (NumberFormatException e) {
			return fallback;
		}
	}

	private static List<String> parse(String s) {
		if (s.equals("all")) {
			return new ArrayList<>(ALL);
		}
		if (s.equals("default") || s.isEmpty()) {
			return new ArrayList<>(DEFAULT);
		}
		List<String> out = new ArrayList<>();
		for (String k : s.split("[,\\s]+")) {
			if (ALL.contains(k) && !out.contains(k)) {
				out.add(k);
			}
		}
		return out;
	}

	/** {@code /orbital random ...}: the answer to show, or null if the words are not this command's. */
	static String command(MinecraftServer server, String args) {
		String[] w = args.trim().split("\\s+");
		if (w.length > 0 && w[0].equals("lethal")) {
			if (w.length > 1 && (w[1].equals("on") || w[1].equals("off"))) {
				dev.orbital.world.WorldOps.lethal = w[1].equals("on");
				save();
			}
			return dev.orbital.world.WorldOps.lethal
					? "Lethal strikes on: players in survival die where the strike kills (/orbital lethal off)"
					: "Lethal strikes off: the strikes spare players (/orbital lethal on)";
		}
		if (w.length == 0 || !w[0].equals("random")) {
			return null;
		}
		String sub = w.length > 1 ? w[1] : "";
		String rest = w.length > 2 ? String.join(" ", Arrays.copyOfRange(w, 2, w.length)) : "";
		switch (sub) {
			case "on" -> {
				on = true;
				due = -1;
				save();
				return "Random strikes on: one every " + everySeconds + " s, " + near + "–" + far + " blocks from a random player";
			}
			case "off" -> {
				on = false;
				save();
				return "Random strikes off";
			}
			case "every" -> {
				everySeconds = Math.max(5, intOf(rest, everySeconds));
				due = -1;
				save();
				return "Random strikes every " + everySeconds + " s";
			}
			case "distance" -> {
				String[] d = rest.split("\\s+");
				if (d.length >= 2) {
					near = Math.max(0, intOf(d[0], near));
					far = Math.max(near + 1, intOf(d[1], far));
					save();
				}
				return "Random strikes " + near + "–" + far + " blocks from the player (/orbital random distance MIN MAX)";
			}
			case "lasers" -> {
				if (!rest.isEmpty()) {
					List<String> l = parse(rest);
					if (l.isEmpty()) {
						return "No such lasers. Choose from: all, default, " + String.join(", ", ALL);
					}
					lasers = l;
					save();
				}
				return "Random strike lasers: " + String.join(", ", lasers);
			}
			case "announce" -> {
				announce = !rest.equals("off");
				save();
				return "Random strike warning " + (announce ? "on" : "off");
			}
			case "now" -> {
				once = true;
				tries = 0;
				return "A random strike is on its way";
			}
			default -> {
				return "Random strikes " + (on ? "on" : "off") + ": every " + everySeconds + " s, " + near + "–" + far
						+ " blocks, lasers " + String.join(",", lasers)
						+ ". /orbital random on|off|now | every SECONDS | distance MIN MAX | lasers all|default|LIST | announce on|off";
			}
		}
	}

	static void tick(MinecraftServer server, List<Session> sessions) {
		long now = server.getTickCount();
		if (due < 0) {
			due = now + everySeconds * 20L;
		}
		if (!once && (!on || now < due)) {
			return;
		}
		List<Session> free = new ArrayList<>();
		for (Session s : sessions) {
			ServerPlayer p = s.sp();
			if (p != null && s.started && !s.broken && s.mod != null && !p.isSpectator()) {
				free.add(s);
			}
		}
		if (free.isEmpty() || lasers.isEmpty()) {
			due = now + 20;
			return;
		}
		Session s = free.get(RANDOM.nextInt(free.size()));
		ServerPlayer p = s.sp();
		ServerLevel level = p.level();
		double a = RANDOM.nextDouble() * Math.PI * 2;
		double r = near + RANDOM.nextDouble() * (far - near);
		int x = (int) Math.floor(p.getX() + Math.cos(a) * r);
		int z = (int) Math.floor(p.getZ() + Math.sin(a) * r);
		if (level.getChunkSource().getChunkNow(x >> 4, z >> 4) == null) {
			// not loaded there: another spot next tick, and after a while nearer in
			if (++tries > 40) {
				due = now + 20;
				tries = 0;
			}
			return;
		}
		tries = 0;
		int top = level.getHeight(Heightmap.Types.MOTION_BLOCKING, x, z) - 1;
		if (top <= level.getMinY()) {
			due = now + 20;
			return;
		}
		BlockState state = level.getBlockState(new BlockPos(x, top, z));
		String block = BuiltInRegistries.BLOCK.getKey(state.getBlock()).toString();
		String laser = next();
		String args = "strikeat " + laser + " " + (x + 0.5) + " " + (top + 1.0) + " " + (z + 0.5) + " " + x + " " + top + " " + z + " " + block;
		Object[] res = OrbitalServer.run(s, args);
		String said = res == null ? null : (String) res[1];
		if (said != null && said.startsWith("fired")) {
			fell(laser);
			OrbitalMod.LOGGER.info("random strike: {} at {} {} {} near {}", laser, x, top, z, p.getName().getString());
			if (announce) {
				for (ServerPlayer o : level.players()) {
					if (o.distanceToSqr(x, top, z) < OrbitalServer.seenFrom * OrbitalServer.seenFrom) {
						o.sendSystemMessage(Component.literal("⚠ Orbital strike incoming").withColor(0xFF5555), true);
					}
				}
			}
			due = now + everySeconds * 20L;
			once = false;
		} else {
			// that player's laser is busy (a strike of their own still running): try again in a second
			due = now + 20;
		}
	}
}
