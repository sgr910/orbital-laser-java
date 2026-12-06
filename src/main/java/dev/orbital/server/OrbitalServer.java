package dev.orbital.server;

import com.mojang.brigadier.arguments.StringArgumentType;
import com.mojang.brigadier.context.CommandContext;
import dev.orbital.OrbitalMod;
import dev.orbital.horizon.HorizonHost;
import dev.orbital.horizon.HorizonMod;
import dev.orbital.net.Wire;
import java.io.InputStream;
import java.io.Reader;
import java.io.Writer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import net.fabricmc.fabric.api.command.v2.CommandRegistrationCallback;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.networking.v1.PayloadTypeRegistry;
import net.fabricmc.fabric.api.networking.v1.ServerPlayConnectionEvents;
import net.fabricmc.fabric.api.networking.v1.ServerPlayNetworking;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.permissions.Permissions;

/**
 * Runs the original Orbital Laser on the server, one copy for each player (a Session): their strikes change the world
 * where it is, and the server sends each player's client what only it can do (the pass, the wheel, the panel, the shake),
 * and the pass of a strike to everyone near enough to see it. Single player runs the same way, on the game's own server.
 */
public final class OrbitalServer {
	private static volatile HorizonMod.Compiled compiled;
	private static CompletableFuture<Void> loading;
	private static final Map<UUID, Session> SESSIONS = new HashMap<>();
	private static final List<String> COMMAND_PATHS = new ArrayList<>();
	private static long lastTick;
	private static float tickSeconds = 0.05f;

	// settings (config/orbital-laser-server.properties)
	static boolean everyone;
	static double seenFrom = 2048;

	private OrbitalServer() {}

	public static void register() {
		PayloadTypeRegistry.serverboundPlay().registerLarge(Wire.ToServer.TYPE, Wire.ToServer.CODEC, Wire.MAX);
		PayloadTypeRegistry.clientboundPlay().registerLarge(Wire.ToClient.TYPE, Wire.ToClient.CODEC, Wire.MAX);

		// compiling the mod to Java bytecode takes a few seconds: off the server's thread, as it starts (a client that only
		// joins servers never compiles it)
		ServerLifecycleEvents.SERVER_STARTING.register(s -> compile());
		// (older versions of this port kept a strike's land loaded with vanilla's forceload, which the save keeps: a server
		// that stopped mid-strike came back with thousands of chunks loaded for good. That many is never a player's own.)
		ServerLifecycleEvents.SERVER_STARTED.register(server -> {
			for (net.minecraft.server.level.ServerLevel level : server.getAllLevels()) {
				int n = level.getForceLoadedChunks().size();
				if (n > 1024) {
					for (long c : level.getForceLoadedChunks().toLongArray()) {
						level.setChunkForced(net.minecraft.world.level.ChunkPos.getX(c), net.minecraft.world.level.ChunkPos.getZ(c), false);
					}
					OrbitalMod.LOGGER.warn("Orbital Laser: released {} chunks left force-loaded in {} by an earlier version", n, level.dimension().identifier());
				} else if (n > 0) {
					OrbitalMod.LOGGER.info("{} force-loaded chunks in {} (/forceload remove all frees them)", n, level.dimension().identifier());
				}
			}
		});
		ServerLifecycleEvents.SERVER_STARTED.register(s -> {
			loadSettings();
			Atlas.start(s);
		});
		ServerLifecycleEvents.SERVER_STOPPING.register(s -> {
			for (Session ses : SESSIONS.values()) {
				leave(ses);
			}
			SESSIONS.clear();
		});
		ServerPlayConnectionEvents.JOIN.register((handler, sender, server) -> {
			Session s = new Session(server, handler.getPlayer().getUUID());
			SESSIONS.put(s.uuid, s);
		});
		ServerPlayConnectionEvents.DISCONNECT.register((handler, server) -> {
			Session s = SESSIONS.remove(handler.getPlayer().getUUID());
			if (s != null) {
				leave(s);
			}
			for (Session o : SESSIONS.values()) {
				o.viewers.remove(handler.getPlayer().getUUID());
			}
		});
		ServerTickEvents.END_SERVER_TICK.register(OrbitalServer::tick);
		ServerPlayNetworking.registerGlobalReceiver(Wire.ToServer.TYPE, (payload, ctx) -> {
			Session s = SESSIONS.get(ctx.player().getUUID());
			if (s != null) {
				try {
					receive(s, ctx.player(), new Wire.In(payload.body()));
				} catch (RuntimeException e) {
					OrbitalMod.LOGGER.warn("a bad message from {}: {}", ctx.player().getName().getString(), e.toString());
				}
			}
		});
		CommandRegistrationCallback.EVENT.register((dispatcher, ctx, selection) -> dispatcher.register(Commands.literal("orbital")
				.executes(c -> command(c, ""))
				.then(Commands.argument("args", StringArgumentType.greedyString())
						.suggests((c, b) -> {
							String typed = b.getRemaining();
							for (String p : COMMAND_PATHS) {
								if (p.startsWith(typed)) {
									b.suggest(p);
								}
							}
							return b.buildFuture();
						})
						.executes(c -> command(c, StringArgumentType.getString(c, "args"))))));
	}

	private static synchronized void compile() {
		if (loading != null) {
			return;
		}
		loading = CompletableFuture.runAsync(() -> {
			try (InputStream in = OrbitalServer.class.getResourceAsStream("/orbital/orbital.wasm")) {
				long t0 = System.nanoTime();
				compiled = HorizonMod.Compiled.of(in.readAllBytes());
				OrbitalMod.LOGGER.info("Orbital Laser 0.5.16 compiled ({} ms)", (System.nanoTime() - t0) / 1_000_000);
			} catch (Throwable e) {
				OrbitalMod.LOGGER.error("Orbital Laser could not be loaded", e);
			}
		});
	}

	private static void loadSettings() {
		Path f = FabricLoader.getInstance().getConfigDir().resolve("orbital-laser-server.properties");
		Properties p = new Properties();
		p.setProperty("everyone_can_fire", "false");
		p.setProperty("effects_seen_from", "2048");
		try {
			if (Files.exists(f)) {
				try (Reader r = Files.newBufferedReader(f)) {
					p.load(r);
				}
			} else {
				try (Writer w = Files.newBufferedWriter(f)) {
					p.store(w, "Orbital Laser on a server. everyone_can_fire: false lets only operators (level 2) fire and use /orbital;"
							+ " true lets every player. effects_seen_from: how far (blocks) other players see a strike's effects.");
				}
			}
		} catch (Exception e) {
			OrbitalMod.LOGGER.warn("could not read {}: {}", f, e.toString());
		}
		RandomStrikes.load();
		everyone = Boolean.parseBoolean(p.getProperty("everyone_can_fire", "false").trim());
		try {
			seenFrom = Double.parseDouble(p.getProperty("effects_seen_from", "2048").trim());
		} catch (NumberFormatException e) {
			seenFrom = 2048;
		}
	}

	/** Whether this player may fire and use /orbital: an operator, the single player world's owner, or anyone if allowed. */
	static boolean allowed(ServerPlayer p) {
		return everyone || p.level().getServer().isSingleplayer() || p.permissions().hasPermission(Permissions.COMMANDS_GAMEMASTER);
	}

	private static boolean ready(Session s) {
		if (s.broken || compiled == null) {
			return false;
		}
		if (!s.started) {
			s.started = true;
			try {
				s.mod = new HorizonMod(compiled, s);
				HorizonMod.Registration r = s.mod.init();
				if (COMMAND_PATHS.isEmpty()) {
					for (String c : r.commands()) {
						if (c.startsWith("orbital ")) {
							COMMAND_PATHS.add(c.substring(8));
						}
					}
					for (String c : List.of("on", "off", "now", "every 60", "distance 48 160", "lasers all", "lasers default", "announce on", "announce off")) {
						COMMAND_PATHS.add("random " + c);
					}
					COMMAND_PATHS.add("lethal on");
					COMMAND_PATHS.add("lethal off");
				}
				Atlas.join(s);
				OrbitalMod.LOGGER.info("Orbital Laser started for {}", s.sp() != null ? s.sp().getName().getString() : s.uuid);
			} catch (Throwable e) {
				fail(s, "starting", e);
				return false;
			}
		}
		return !s.broken;
	}

	private static void fail(Session s, String what, Throwable e) {
		s.broken = true;
		OrbitalMod.LOGGER.error("Orbital Laser stopped for {}: it failed while {}", s.uuid, what, e);
		s.clearPost();
		ServerPlayer p = s.sp();
		if (p != null) {
			p.sendSystemMessage(Component.literal("Orbital Laser stopped after an error (" + what + "): see the server's log").withColor(0xFF5555));
		}
	}

	private static void leave(Session s) {
		if (s.started && !s.broken) {
			try {
				s.mod.command("orbital", "left-world");
			} catch (Throwable ignored) {
			}
		}
		s.clearPost();
		broadcast(s);
	}

	private static void tick(MinecraftServer server) {
		long now = System.nanoTime();
		if (lastTick != 0) {
			tickSeconds = (now - lastTick) / 1e9f;
		}
		lastTick = now;
		dev.orbital.world.WorldOps.serverTick(server);
		// (the mod paces its edits by the frames it sees: here the server's own time a tick, mapped so that a server
		// keeping up is a quick frame, and the player's own frames)
		float mspt = server.getCurrentSmoothedTickTime();
		for (Session s : new ArrayList<>(SESSIONS.values())) {
			if (s.sp() == null || !ready(s)) {
				continue;
			}
			try {
				s.mod.tick(s.ticks++);
				float frame = Math.max(s.clientFrame, Math.max(1f / 60f, mspt / 1000f * 0.6f));
				s.mod.frame(frame);
			} catch (Throwable e) {
				fail(s, "ticking", e);
			}
			broadcast(s);
		}
		try {
			RandomStrikes.tick(server, new ArrayList<>(SESSIONS.values()));
		} catch (Throwable e) {
			OrbitalMod.LOGGER.error("random strike failed", e);
		}
	}

	/** A command run for the server's own ends (a random strike): its answer, or null if the session failed. */
	static Object[] run(Session s, String args) {
		if (!ready(s)) {
			return null;
		}
		try {
			Object[] r = s.mod.command("orbital", args);
			broadcast(s);
			return r;
		} catch (Throwable e) {
			fail(s, "running /orbital " + args, e);
			return null;
		}
	}

	/** The session's pass to those who can see it: the player, and everyone near enough in the same world. */
	private static void broadcast(Session s) {
		ServerPlayer owner = s.sp();
		List<ServerPlayer> see = new ArrayList<>();
		boolean on = !s.pass.isEmpty() && s.params != null;
		// (a pass set with every number 0 is the mod building it ahead, for its own player only: `warm`)
		boolean warming = on && java.util.Arrays.equals(s.params, new float[16]);
		if (owner != null && on) {
			for (ServerPlayer p : owner.level().players()) {
				if (p == owner || (!warming && p.distanceToSqr(owner) <= seenFrom * seenFrom)) {
					see.add(p);
				}
			}
		}
		// who no longer sees it
		for (UUID v : new ArrayList<>(s.viewers)) {
			boolean still = see.stream().anyMatch(p -> p.getUUID().equals(v));
			if (!still) {
				s.viewers.remove(v);
				ServerPlayer p = s.server.getPlayerList().getPlayer(v);
				if (p != null) {
					ServerPlayNetworking.send(p, new Wire.ToClient(new Wire.Out(Wire.S_CLEAR).s(s.uuid.toString()).bytes()));
				}
			}
		}
		if (!on) {
			s.passChanged = s.paramsChanged = s.dataChanged = false;
			return;
		}
		byte[] pass = new Wire.Out(Wire.S_PASS).s(s.uuid.toString()).s(s.pass).bytes();
		byte[] params = null;
		if (s.paramsChanged || s.passChanged) {
			Wire.Out m = new Wire.Out(Wire.S_PARAMS).s(s.uuid.toString());
			for (float f : s.params) {
				m.f(f);
			}
			params = m.bytes();
		}
		byte[] data = null;
		for (ServerPlayer p : see) {
			boolean fresh = s.viewers.add(p.getUUID());
			if (fresh || s.passChanged) {
				ServerPlayNetworking.send(p, new Wire.ToClient(pass));
			}
			if ((fresh || s.dataChanged) && s.data != null) {
				if (data == null) {
					data = new Wire.Out(Wire.S_DATA).s(s.uuid.toString()).words(s.data).bytes();
				}
				ServerPlayNetworking.send(p, new Wire.ToClient(data));
			}
			if (fresh || params != null) {
				if (params == null) {
					Wire.Out m = new Wire.Out(Wire.S_PARAMS).s(s.uuid.toString());
					for (float f : s.params) {
						m.f(f);
					}
					params = m.bytes();
				}
				ServerPlayNetworking.send(p, new Wire.ToClient(params));
			}
		}
		s.passChanged = s.paramsChanged = s.dataChanged = false;
	}

	private static void receive(Session s, ServerPlayer p, Wire.In in) {
		switch (in.op) {
			case Wire.C_USE_START -> {
				if (allowed(p)) {
					s.event(new HorizonHost.UseStart(s.held() != null ? s.held() : new HorizonHost.HeldItem("", 0, 0, null, null), 0));
				} else {
					p.sendSystemMessage(Component.literal("Only operators can fire the Orbital Laser on this server").withColor(0xFF5555), true);
				}
			}
			case Wire.C_USE_STOP -> {
				int t = in.i();
				s.event(new HorizonHost.UseStop(s.held() != null ? s.held() : new HorizonHost.HeldItem("", 0, 0, null, null), t));
			}
			case Wire.C_KEY -> {
				String name = in.s();
				boolean down = in.bool();
				if (allowed(p)) {
					s.event(down ? new HorizonHost.KeyDown(name) : new HorizonHost.KeyUp(name));
				}
			}
			case Wire.C_CLICK -> s.event(new HorizonHost.ScreenClick(in.f(), in.f(), in.i()));
			case Wire.C_CLOSED -> {
				s.cursor = null;
				s.event(new HorizonHost.ScreenClosed());
			}
			case Wire.C_TYPED -> s.typed(new HorizonHost.Typed(in.bool(), in.s()));
			case Wire.C_AIM -> {
				if (in.bool()) {
					s.aim = new HorizonHost.Hit(in.i(), in.i(), in.i(), in.dbl(), in.dbl(), in.dbl(), in.s());
				} else {
					s.aim = null;
				}
			}
			case Wire.C_CURSOR -> s.cursor = in.bool() ? new float[] {in.f(), in.f()} : null;
			case Wire.C_ATLAS -> Atlas.answer(s, in);
			case Wire.C_CARRY -> s.carryBroken = in.bool();
			case Wire.C_RESOURCES -> Atlas.reset(s);
			case Wire.C_FRAME -> s.clientFrame = Math.max(0.001f, Math.min(0.2f, in.f()));
			default -> {
			}
		}
	}

	private static int command(CommandContext<CommandSourceStack> c, String args) {
		ServerPlayer p = c.getSource().getPlayer();
		if (args.trim().startsWith("random") || args.trim().startsWith("lethal")) {
			if (p != null && !allowed(p) || p == null && !c.getSource().permissions().hasPermission(Permissions.COMMANDS_GAMEMASTER)) {
				c.getSource().sendFailure(Component.literal("Only operators can set random strikes"));
				return 0;
			}
			String said = RandomStrikes.command(c.getSource().getServer(), args);
			c.getSource().sendSuccess(() -> Component.literal(said), true);
			return 1;
		}
		if (p == null) {
			c.getSource().sendFailure(Component.literal("/orbital is a player's command"));
			return 0;
		}
		if (!allowed(p)) {
			c.getSource().sendFailure(Component.literal("Only operators can use the Orbital Laser on this server"));
			return 0;
		}
		Session s = SESSIONS.get(p.getUUID());
		if (s == null || !ready(s)) {
			c.getSource().sendFailure(Component.literal(s != null && s.broken ? "Orbital Laser is not running (see the server's log)" : "Orbital Laser is still loading"));
			return 0;
		}
		Object[] r;
		try {
			r = s.mod.command("orbital", args);
		} catch (Throwable e) {
			fail(s, "running /orbital " + args, e);
			return 0;
		}
		broadcast(s);
		if ((Boolean) r[0]) {
			if (r[1] != null) {
				c.getSource().sendSuccess(() -> Component.literal((String) r[1]), false);
			}
			return 1;
		}
		c.getSource().sendFailure(Component.literal((String) r[1]));
		return 0;
	}
}
