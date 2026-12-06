package dev.orbital.client;

import dev.orbital.OrbitalMod;
import dev.orbital.horizon.HorizonHost;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Screenshot;

/**
 * A scripted run, for testing without a person at the keyboard: only with -Dorbital.autotest=FILE. Each line of the file is
 * "TICK ACTION ARGS", TICK counted from the player being in the world with the mod started:
 *   cmd ARGS          /orbital ARGS
 *   server COMMAND    a command on the server, as the player
 *   look YAW PITCH    turn the player
 *   fire              hold the use button with the designator for 30 ticks
 *   key NAME          press a registered key for a tick
 *   click X Y [B]     click on the mod's screen
 *   shot NAME         screenshot to screenshots/NAME.png
 *   log TEXT          a line in the log
 *   quit              close the game
 */
public final class AutoTest {
	private record Step(int tick, String action, String args) {}

	private static List<Step> steps;
	private static int next, tick = -1;

	private AutoTest() {}

	static boolean on() {
		return System.getProperty("orbital.autotest") != null;
	}

	static void tick(Minecraft mc) {
		if (steps == null) {
			steps = new ArrayList<>();
			try {
				for (String line : Files.readAllLines(Path.of(System.getProperty("orbital.autotest")))) {
					line = line.strip();
					if (line.isEmpty() || line.startsWith("#")) {
						continue;
					}
					String[] p = line.split(" ", 3);
					steps.add(new Step(Integer.parseInt(p[0]), p[1], p.length > 2 ? p[2] : ""));
				}
			} catch (Exception e) {
				OrbitalMod.LOGGER.error("[autotest] could not read the script", e);
			}
		}
		if (mc.player == null) {
			return;
		}
		tick++;
		while (next < steps.size() && steps.get(next).tick <= tick) {
			Step s = steps.get(next++);
			OrbitalMod.LOGGER.info("[autotest] tick {}: {} {}", tick, s.action, s.args);
			try {
				run(mc, s);
			} catch (Throwable e) {
				OrbitalMod.LOGGER.error("[autotest] step failed", e);
			}
		}
	}

	private static void run(Minecraft mc, Step s) {
		String[] a = s.args.isEmpty() ? new String[0] : s.args.split(" ");
		switch (s.action) {
			case "cmd" -> mc.player.connection.sendCommand(("orbital " + s.args).trim());
			case "server" -> server(mc, List.of(s.args));
			case "look" -> {
				mc.player.setYRot(Float.parseFloat(a[0]));
				mc.player.setXRot(Float.parseFloat(a[1]));
				mc.player.yRotO = mc.player.getYRot();
				mc.player.xRotO = mc.player.getXRot();
			}
			case "fire" -> ClientBridge.forceUse = a.length > 0 ? Integer.parseInt(a[0]) : 30;
			case "key" -> {
				ClientBridge.send(new dev.orbital.net.Wire.Out(dev.orbital.net.Wire.C_KEY).s(a[0]).bool(true));
				ClientBridge.send(new dev.orbital.net.Wire.Out(dev.orbital.net.Wire.C_KEY).s(a[0]).bool(false));
			}
			case "click" -> ClientBridge.send(new dev.orbital.net.Wire.Out(dev.orbital.net.Wire.C_CLICK).f(Float.parseFloat(a[0]))
					.f(Float.parseFloat(a[1])).i(a.length > 2 ? Integer.parseInt(a[2]) : 0));
			case "shot" -> Screenshot.grab(mc.gameDirectory, s.args + ".png", mc.gameRenderer.mainRenderTarget(), 1,
					c -> OrbitalMod.LOGGER.info("[autotest] {}", c.getString()));
			case "ground" -> {
				// stand DY over the ground where the player is (the client's own copy of the land)
				int x = mc.player.getBlockX(), z = mc.player.getBlockZ();
				int y = mc.level.getHeight(net.minecraft.world.level.levelgen.Heightmap.Types.MOTION_BLOCKING, x, z);
				int dy = a.length > 0 ? Integer.parseInt(a[0]) : 40;
				OrbitalMod.LOGGER.info("[autotest] ground at {} {} is {}", x, z, y);
				server(mc, List.of("tp @s " + (x + 0.5) + " " + (y + dy) + " " + (z + 0.5),
						"fill " + (x - 1) + " " + (y + dy - 1) + " " + (z - 1) + " " + (x + 1) + " " + (y + dy - 1) + " " + (z + 1) + " minecraft:glass"));
			}
			case "esc" -> mc.gui.setScreen(null);
			case "log" -> OrbitalMod.LOGGER.info("[autotest] {}", s.args);
			case "quit" -> mc.stop();
			default -> OrbitalMod.LOGGER.warn("[autotest] unknown action {}", s.action);
		}
	}

	/** Commands run on the game's own server as the player, with every right (the test world has cheats off). */
	private static void server(Minecraft mc, List<String> cmds) {
		var srv = mc.getSingleplayerServer();
		var uuid = mc.player.getUUID();
		if (srv != null) {
			srv.execute(() -> dev.orbital.world.WorldOps.runCommands(srv, srv.getPlayerList().getPlayer(uuid), cmds));
		} else {
			for (String c : cmds) {
				mc.player.connection.sendCommand(c);
			}
		}
	}
}
