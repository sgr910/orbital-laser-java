package dev.orbital.server;

import dev.orbital.OrbitalMod;
import dev.orbital.horizon.HorizonHost;
import dev.orbital.horizon.HorizonMod;
import dev.orbital.horizon.PassIndex;
import dev.orbital.net.Wire;
import dev.orbital.world.WorldOps;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import net.fabricmc.fabric.api.networking.v1.ServerPlayNetworking;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.core.Holder;
import net.minecraft.core.component.DataComponents;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvent;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.phys.Vec3;

/**
 * One player's copy of the original mod, run on the server, and Horizon as far as that copy can tell: the world is the
 * server's (changed and read in place), the player is the server's, and what only the player's own game can do (draw the
 * pass, the wheel, the panel, shake the view, carry them) is sent to their client (OrbitalNet's opcodes, Wire).
 */
public final class Session implements HorizonHost {
	final UUID uuid;
	final MinecraftServer server;
	HorizonMod mod;
	boolean started, broken;
	long ticks;

	// input from the client
	final List<Event> events = new ArrayList<>();
	final List<Typed> typed = new ArrayList<>();
	Hit aim;
	float[] cursor;
	boolean carryBroken;
	long resources = 1;
	float clientFrame = 1f / 60f;
	final Set<String> claimed = new HashSet<>();
	final Map<String, AtlasFaces> faces = new HashMap<>();
	final Set<String> asked = new HashSet<>();

	// the pass, as the mod set it (OrbitalServer sends it to the players who can see it)
	String pass = "";
	float[] params;
	int[] data;
	boolean passChanged, paramsChanged, dataChanged, cleared;
	final Set<UUID> viewers = new HashSet<>();

	private final List<SurfaceHeights> heights = new ArrayList<>();
	private final List<ColumnBlocks> columns = new ArrayList<>();

	Session(MinecraftServer server, UUID uuid) {
		this.server = server;
		this.uuid = uuid;
	}

	ServerPlayer sp() {
		return server.getPlayerList().getPlayer(uuid);
	}

	void send(Wire.Out m) {
		ServerPlayer p = sp();
		if (p != null) {
			ServerPlayNetworking.send(p, new Wire.ToClient(m.bytes()));
		}
	}

	void event(Event e) {
		if (events.size() < 256) {
			events.add(e);
		}
	}

	void typed(Typed t) {
		if (typed.size() < 256) {
			typed.add(t);
		}
	}

	// ---- log ----

	@Override
	public void log(int level, String message) {
		String who = sp() != null ? sp().getName().getString() : uuid.toString();
		switch (level) {
			case 0 -> OrbitalMod.LOGGER.debug("[mod {}] {}", who, message);
			case 1 -> OrbitalMod.LOGGER.info("[mod {}] {}", who, message);
			case 2 -> OrbitalMod.LOGGER.warn("[mod {}] {}", who, message);
			default -> OrbitalMod.LOGGER.error("[mod {}] {}", who, message);
		}
	}

	// ---- game ----

	@Override
	public Player player() {
		ServerPlayer p = sp();
		if (p == null) {
			return null;
		}
		return new Player(p.getX(), p.getY(), p.getZ(), p.getYRot(), p.getXRot(), p.getHealth(), p.getFoodData().getFoodLevel(),
				p.level().dimension().identifier().toString());
	}

	@Override
	public Clock clock() {
		ServerPlayer p = sp();
		if (p == null) {
			return null;
		}
		ServerLevel l = p.level();
		return new Clock(l.getGameTime(), l.getDefaultClockTime());
	}

	@Override
	public boolean playerFlying() {
		ServerPlayer p = sp();
		return p != null && (p.getAbilities().flying || p.isSpectator());
	}

	// ---- chat, hud ----

	@Override
	public void chat(String text) {
		ServerPlayer p = sp();
		if (p != null) {
			p.sendSystemMessage(Component.literal("[Orbital Laser] ").withColor(0x55D8FF).append(Component.literal(text).withColor(0xFFFFFF)));
		}
	}

	@Override
	public void hudPanel(int corner, List<HudLine> lines) {
		Wire.Out m = new Wire.Out(Wire.S_HUD).i(corner).i(Math.min(16, lines.size()));
		for (int i = 0; i < Math.min(16, lines.size()); i++) {
			m.s(lines.get(i).text()).i(lines.get(i).color());
		}
		send(m);
	}

	@Override
	public void hudClear() {
		send(new Wire.Out(Wire.S_HUD).i(-1).i(0));
	}

	// ---- storage: a folder per player ----

	private Path dir() {
		return FabricLoader.getInstance().getConfigDir().resolve("orbital-laser").resolve("players").resolve(uuid.toString());
	}

	private Path key(String key) {
		return key.matches("[a-z0-9_.-]{1,64}") && !key.equals(".") && !key.equals("..") ? dir().resolve(key) : null;
	}

	@Override
	public byte[] storageGet(String key) {
		Path p = key(key);
		try {
			return p != null && Files.isRegularFile(p) ? Files.readAllBytes(p) : null;
		} catch (Exception e) {
			return null;
		}
	}

	@Override
	public String storageSet(String key, byte[] value) {
		Path p = key(key);
		if (p == null) {
			return "malformed key";
		}
		try {
			Files.createDirectories(dir());
			Files.write(p, value);
			return null;
		} catch (Exception e) {
			return e.toString();
		}
	}

	@Override
	public void storageDelete(String key) {
		Path p = key(key);
		try {
			if (p != null) {
				Files.deleteIfExists(p);
			}
		} catch (Exception ignored) {
		}
	}

	// ---- input ----

	@Override
	public void claimItems(List<String> ids) {
		claimed.clear();
		claimed.addAll(ids);
		Wire.Out m = new Wire.Out(Wire.S_CLAIM).i(ids.size());
		for (String id : ids) {
			m.s(id);
		}
		send(m);
	}

	@Override
	public void registerKey(String name, String label, String key) {
		if (!name.equals("wheel")) {
			OrbitalMod.LOGGER.warn("the mod asked for a key '{}' ({}) this build doesn't have: it is left out", name, label);
		}
	}

	@Override
	public HeldItem held() {
		ServerPlayer p = sp();
		if (p == null) {
			return null;
		}
		ItemStack s = p.getMainHandItem();
		if (s.isEmpty()) {
			return null;
		}
		String id = BuiltInRegistries.ITEM.getKey(s.getItem()).toString();
		Component name = s.get(DataComponents.CUSTOM_NAME);
		var d = s.get(DataComponents.CUSTOM_DATA);
		return new HeldItem(id, s.getCount(), p.getInventory().getSelectedSlot(), name == null ? null : name.getString(),
				d == null ? null : d.toString());
	}

	@Override
	public List<Event> poll() {
		List<Event> e = new ArrayList<>(events);
		events.clear();
		return e;
	}

	@Override
	public List<Typed> pollTyped() {
		List<Typed> t = new ArrayList<>(typed);
		typed.clear();
		return t;
	}

	// ---- ui ----

	@Override
	public void uiShow(List<Draw> draws) {
		Wire.Out m = new Wire.Out(Wire.S_UI_SHOW).i(draws.size());
		for (Draw d : draws) {
			switch (d) {
				case Fill f -> m.b(0).f(f.x()).f(f.y()).f(f.w()).f(f.h()).i(f.argb());
				case Quad q -> {
					m.b(1).i(q.xy().length);
					for (float v : q.xy()) {
						m.f(v);
					}
					m.i(q.argb());
				}
				case Sprite s -> m.b(2).s(s.name()).f(s.x()).f(s.y()).f(s.w()).f(s.h()).i(s.argb());
				case Item it -> m.b(3).s(it.id()).s(it.model()).f(it.x()).f(it.y()).f(it.scale());
				case Text t -> m.b(4).s(t.text()).f(t.x()).f(t.y()).i(t.rgb()).bool(t.centred());
			}
		}
		send(m);
	}

	@Override
	public void uiClose() {
		cursor = null;
		send(new Wire.Out(Wire.S_UI_CLOSE));
	}

	@Override
	public float[] uiCursor() {
		return cursor;
	}

	// ---- atlas: the faces come from the player's own game (the server has no models) ----

	@Override
	public long resourcesVersion() {
		return resources;
	}

	@Override
	public List<AtlasFaces> blockSprites(List<String> names) {
		return Atlas.lookup(this, names);
	}

	// ---- render: kept here, sent by OrbitalServer to whoever can see it ----

	@Override
	public void setPost(String wgsl) {
		String n = PassIndex.name(wgsl);
		if (!n.equals(pass)) {
			pass = n;
			passChanged = true;
		}
		cleared = false;
	}

	@Override
	public void setParams(float[] p) {
		float[] v = new float[16];
		System.arraycopy(p, 0, v, 0, Math.min(16, p.length));
		params = v;
		paramsChanged = true;
		cleared = false;
	}

	@Override
	public void clearPost() {
		pass = "";
		params = null;
		data = null;
		cleared = true;
		passChanged = paramsChanged = dataChanged = false;
	}

	@Override
	public void setData(int[] words) {
		data = words.length > 262144 ? java.util.Arrays.copyOf(words, 262144) : words;
		dataChanged = true;
	}

	@Override
	public void setWarp(String wgsl) {
	}

	@Override
	public void warpOn(boolean on, double x, double y, double z, int copies, float radius) {
	}

	@Override
	public void holdWorld(boolean on) {
	}

	@Override
	public void holdWorldWithin(double[] xzr) {
	}

	@Override
	public void setHandTint(float r, float g, float b) {
		send(new Wire.Out(Wire.S_HAND).f(r).f(g).f(b));
	}

	@Override
	public void shake(float strength, float seconds) {
		send(new Wire.Out(Wire.S_SHAKE).f(strength).f(seconds));
	}

	// ---- world: the server's own ----

	@Override
	public Hit raycast(float distance) {
		// (where the player's own game sees the crosshair land: Wire.C_AIM, sent each tick with the designator in hand)
		ServerPlayer p = sp();
		if (p == null || aim == null) {
			return null;
		}
		Vec3 eye = p.getEyePosition();
		double dx = aim.x() - eye.x, dy = aim.y() - eye.y, dz = aim.z() - eye.z;
		if (Math.sqrt(dx * dx + dy * dy + dz * dz) > Math.min(1024f, distance) + 2) {
			return null;
		}
		return aim;
	}

	@Override
	public void runCommands(List<String> commands) {
		ServerPlayer p = sp();
		WorldOps.runCommands(server, p, commands);
	}

	@Override
	public void playSound(String event, double[] at, float volume, float pitch) {
		ServerPlayer p = sp();
		Identifier id = Identifier.tryParse(event);
		if (p == null || id == null) {
			return;
		}
		if (at == null) {
			send(new Wire.Out(Wire.S_SOUND).s(event).f(volume).f(pitch));
			// A strike's own sounds (the mod plays them to its player alone, wherever the camera is): the players who see
			// this strike hear them too, fainter the farther they are from its player. The wheel's clicks and the
			// laser's pick-up chime stay theirs.
			if (!event.startsWith("minecraft:ui.") && !event.equals("minecraft:block.dispenser.fail")
					&& !event.equals("minecraft:block.beacon.activate")) {
				for (UUID v : new ArrayList<>(viewers)) {
					ServerPlayer o = server.getPlayerList().getPlayer(v);
					if (o == null || o == p || o.level() != p.level()) {
						continue;
					}
					double d = Math.sqrt(o.distanceToSqr(p));
					float vol = (float) (volume * Math.max(0.2, Math.min(1.0, 1.0 - (d - 256.0) / 1792.0)));
					ServerPlayNetworking.send(o, new Wire.ToClient(new Wire.Out(Wire.S_SOUND).s(event).f(vol).f(pitch).bytes()));
				}
			}
		} else {
			Holder<SoundEvent> h = BuiltInRegistries.SOUND_EVENT.get(id).map(r -> (Holder<SoundEvent>) r)
					.orElseGet(() -> Holder.direct(SoundEvent.createVariableRangeEvent(id)));
			p.level().playSeededSound(null, at[0], at[1], at[2], h, SoundSource.MASTER, volume, pitch, p.getRandom().nextLong());
		}
	}

	@Override
	public void setFlyingSpeed(float speed) {
		ServerPlayer p = sp();
		if (p != null) {
			p.getAbilities().setFlyingSpeed(Float.isNaN(speed) ? 0.05f : Math.max(0f, Math.min(50f, speed)));
			p.onUpdateAbilities();
		}
	}

	@Override
	public void pushPlayer(float x, float y, float z) {
		if (!Float.isNaN(x + y + z)) {
			send(new Wire.Out(Wire.S_PUSH).f(x).f(y).f(z));
		}
	}

	@Override
	public boolean carryPlayer(float x, float y, float z, float turn) {
		ServerPlayer p = sp();
		if (p == null || p.isSpectator() || p.isPassenger() || Float.isNaN(x + y + z + turn) || carryBroken) {
			return false;
		}
		send(new Wire.Out(Wire.S_CARRY).f(x).f(y).f(z).f(turn));
		return true;
	}

	@Override
	public void editBlocks(BlockEdit edit) {
		ServerPlayer p = sp();
		if (p != null) {
			WorldOps.editBlocks(p.level(), edit);
		}
	}

	@Override
	public void surfaceHeight(int tag, int[] xz, int heightmap) {
		ServerPlayer p = sp();
		if (p == null || xz.length / 2 > 65536) {
			return;
		}
		WorldOps.whenLoaded(p.level(), xz, () -> heights.add(WorldOps.surfaceHeights(p.level(), tag, xz, heightmap)));
	}

	@Override
	public List<SurfaceHeights> pollSurfaceHeights() {
		List<SurfaceHeights> h = new ArrayList<>(heights);
		heights.clear();
		return h;
	}

	@Override
	public void readColumns(int tag, int[] xz, int heightmap, int below, int above) {
		ServerPlayer p = sp();
		int n = xz.length / 2;
		if (p == null || n > 65536 || below + above > 64 || (long) n * (below + above) > 1048576) {
			return;
		}
		WorldOps.whenLoaded(p.level(), xz, () -> columns.add(WorldOps.columns(p.level(), tag, xz, heightmap, below, above)));
	}

	@Override
	public List<ColumnBlocks> pollColumns() {
		List<ColumnBlocks> c = new ArrayList<>(columns);
		columns.clear();
		return c;
	}

}
