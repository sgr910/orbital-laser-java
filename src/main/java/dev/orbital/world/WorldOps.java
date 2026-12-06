package dev.orbital.world;

import com.mojang.brigadier.exceptions.CommandSyntaxException;
import com.mojang.datafixers.util.Either;
import dev.orbital.OrbitalMod;
import dev.orbital.horizon.HorizonHost;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.function.Predicate;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.arguments.blocks.BlockStateParser;
import net.minecraft.core.BlockPos;
import net.minecraft.core.HolderLookup;
import net.minecraft.core.SectionPos;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.core.registries.Registries;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerChunkCache;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.permissions.LevelBasedPermissionSet;
import net.minecraft.world.level.biome.Biome;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.level.block.state.properties.Property;
import net.minecraft.world.level.chunk.LevelChunk;
import net.minecraft.world.level.chunk.LevelChunkSection;
import net.minecraft.world.level.levelgen.Heightmap;
import net.minecraft.world.level.lighting.LevelLightEngine;
import net.minecraft.world.level.lighting.LightEngine;

/**
 * Horizon's world interface, on the server thread (single player: the integrated server): commands run as the player,
 * block edits written straight into the chunks' sections (as Horizon's edit-blocks: no neighbour or shape updates, no drops,
 * no falling sand, fluids left still), and the ground read back as surface heights and columns of blocks.
 */
public final class WorldOps {
	private WorldOps() {}

	private static final Heightmap.Types[] MAPS = {Heightmap.Types.WORLD_SURFACE, Heightmap.Types.MOTION_BLOCKING,
			Heightmap.Types.MOTION_BLOCKING_NO_LEAVES, Heightmap.Types.OCEAN_FLOOR};

	// ---- commands ----

	public static void runCommands(MinecraftServer server, ServerPlayer player, List<String> commands) {
		CommandSourceStack src = (player != null ? player.createCommandSourceStack() : server.createCommandSourceStack())
				.withPermission(LevelBasedPermissionSet.OWNER).withSuppressedOutput();
		last = commands.size() + " commands, first: " + (commands.isEmpty() ? "" : commands.get(0));
		ServerLevel level = player != null ? (ServerLevel) player.level() : server.overworld();
		for (String c : commands) {
			if (c.startsWith("forceload add ") || c.startsWith("forceload remove ")) {
				if (forceload(level, c)) {
					continue;
				}
			}
			long at = where(c);
			if (at != Long.MIN_VALUE && !loadedAround(level, at)) {
				// (land that isn't loaded yet: the command waits for it rather than have the server load it there and then)
				WAITING.add(new Waiting(c, src, level, at, server.getTickCount() + 1200));
				ask(level, (int) (at >> 32), (int) at);
				continue;
			}
			run(server, src, c);
		}
	}

	/** Whether strikes hurt players too (/orbital lethal): what the original spares them, they get. */
	public static volatile boolean lethal;
	private static final java.util.regex.Pattern KILL_MOBS = java.util.regex.Pattern.compile("kill @e\\[type=!minecraft:player,([^\\]]*)\\]");

	/** A strike's command as it runs with /orbital lethal on: none, one or two commands in its place. */
	static List<String> lethal(String c) {
		if (!lethal) {
			return List.of(c);
		}
		// (the gifts that keep those near the impact alive: regeneration and absorption round it, resistance on a throw)
		if (c.contains("effect give") && (c.contains("minecraft:regeneration") || c.contains("minecraft:absorption") || c.contains("minecraft:resistance"))) {
			return List.of();
		}
		java.util.regex.Matcher m = KILL_MOBS.matcher(c);
		if (m.find()) {
			String args = m.group(1).replaceAll("type=!?[a-z_:]+,?", "").replaceAll(",$", "");
			String players = c.substring(0, m.start()) + "execute as @a[gamemode=!creative,gamemode=!spectator" + (args.isEmpty() ? "" : "," + args)
					+ "] run damage @s 1000 minecraft:explosion" + c.substring(m.end());
			return List.of(c, players);
		}
		// (the storm's lightning on everything under it)
		if (c.contains("as @e[type=!minecraft:player,")) {
			return List.of(c.replace("as @e[type=!minecraft:player,", "as @e["));
		}
		return List.of(c);
	}

	private static void run(MinecraftServer server, CommandSourceStack src, String c) {
		List<String> cs = lethal(c);
		if (cs.size() != 1 || cs.get(0) != c) {
			for (String one : cs) {
				run1(server, src, one);
			}
			return;
		}
		run1(server, src, c);
	}

	private static void run1(MinecraftServer server, CommandSourceStack src, String c) {
		// (Java Edition 26.3 writes an entity's block state as {id:...}, where the original, made for Horizon, writes the
		// older {Name:...}: the falling debris would otherwise all come out wrong)
		if (c.contains("BlockState:{Name:")) {
			c = c.replace("BlockState:{Name:", "BlockState:{id:").replace(",Properties:{", ",properties:{");
		}
		try {
			long t0 = System.nanoTime();
			server.getCommands().performPrefixedCommand(src, c);
			long ms = (System.nanoTime() - t0) / 1_000_000;
			if (ms > 300) {
				OrbitalMod.LOGGER.info("[world] slow command ({} ms): {}", ms, c);
			}
		} catch (Throwable e) {
			OrbitalMod.LOGGER.warn("command failed: {}: {}", c, e.toString());
		}
	}

	/** The chunk and the eight round it are loaded (the strikes' fills reach a chunk's width round their point at most). */
	private static boolean loadedAround(ServerLevel level, long chunk) {
		int cx = (int) (chunk >> 32), cz = (int) chunk;
		for (int dx = -1; dx <= 1; dx++) {
			for (int dz = -1; dz <= 1; dz++) {
				if (level.getChunkSource().getChunkNow(cx + dx, cz + dz) == null) {
					return false;
				}
			}
		}
		return true;
	}

	private static final java.util.Set<Long> ASKED = new java.util.HashSet<>();
	private static int askedTick;

	/** Asks the server to load the land round a chunk, in the background (a ticket that runs out by itself). */
	private static void ask(ServerLevel level, int cx, int cz) {
		int now = level.getServer().getTickCount();
		if (now / 100 != askedTick) {
			askedTick = now / 100;
			ASKED.clear();
		}
		if (ASKED.add(((long) cx << 32) | (cz & 0xFFFFFFFFL))) {
			level.getChunkSource().addTicketWithRadius(net.minecraft.server.level.TicketType.PORTAL, new net.minecraft.world.level.ChunkPos(cx, cz), 1);
		}
	}

	private record WaitingRead(ServerLevel level, long[] chunks, Runnable answer, int until) {}

	private static final List<WaitingRead> WAITING_READS = new ArrayList<>();

	/**
	 * Runs a read of the land once its chunks are in: a strike reads the land it is about to change, often land it has only
	 * just asked to be loaded (forceload). Those chunks are asked for in the background and the answer waits for them (five
	 * seconds at most: then it is given with what is in, as Horizon gives it).
	 */
	public static void whenLoaded(ServerLevel level, int[] xz, Runnable answer) {
		// (answered at once with what is in, as Horizon answers: the strikes ask again for what wasn't; the chunks missing are
		// asked for in the background so they are in by then)
		java.util.Set<Long> seen = new java.util.HashSet<>();
		for (int i = 0; i + 1 < xz.length; i += 2) {
			int cx = xz[i] >> 4, cz = xz[i + 1] >> 4;
			if (seen.add(((long) cx << 32) | (cz & 0xFFFFFFFFL)) && level.getChunkSource().getChunkNow(cx, cz) == null) {
				ask(level, cx, cz);
			}
		}
		answer.run();
	}

	private record Waiting(String command, CommandSourceStack src, ServerLevel level, long chunk, int until) {}

	private static final List<Waiting> WAITING = new ArrayList<>();

	/** Each server tick: the commands waiting for their land run once it is in (or are dropped after ten seconds). */
	public static void serverTick(MinecraftServer server) {
		if (!WAITING_READS.isEmpty()) {
			List<WaitingRead> reads = new ArrayList<>(WAITING_READS);
			WAITING_READS.clear();
			for (WaitingRead r : reads) {
				boolean all = true;
				for (long c : r.chunks) {
					if (r.level.getChunkSource().getChunkNow((int) (c >> 32), (int) c) == null) {
						all = false;
						break;
					}
				}
				if (all || server.getTickCount() > r.until) {
					r.answer.run();
				} else {
					WAITING_READS.add(r);
				}
			}
		}
		if (!WAITING_EDITS.isEmpty() && server.getTickCount() % 10 == 0) {
			List<WaitingEdit> edits = new ArrayList<>(WAITING_EDITS);
			WAITING_EDITS.clear();
			for (WaitingEdit w : edits) {
				editBlocks(w.level, w.edit, w.until);
			}
		}
		if (WAITING.isEmpty()) {
			return;
		}
		List<Waiting> now = new ArrayList<>(WAITING);
		WAITING.clear();
		int dropped = 0;
		String example = null;
		for (Waiting w : now) {
			if (loadedAround(w.level, w.chunk)) {
				run(server, w.src, w.command);
			} else if (server.getTickCount() > w.until) {
				dropped++;
				example = w.command;
			} else {
				WAITING.add(w);
				ask(w.level, (int) (w.chunk >> 32), (int) w.chunk);
			}
		}
		if (dropped > 0) {
			OrbitalMod.LOGGER.info("{} commands left out: their land never loaded (one: {})", dropped, example);
		}
	}

	private static final java.util.regex.Pattern TRIPLE = java.util.regex.Pattern.compile(
			"(?<![~^\\w.-])(-?\\d+(?:\\.\\d+)?) (-?\\d+(?:\\.\\d+)?) (-?\\d+(?:\\.\\d+)?)(?![\\w.])");

	private static final java.util.regex.Pattern LAND = java.util.regex.Pattern.compile("(^|run )(fill|setblock|clone|summon|place|fillbiome) ");

	/** The chunk a command acts at (its first absolute x y z), packed, or MIN_VALUE when it names none. */
	private static long where(String c) {
		// (only commands that read or change the land there make the server load it: those wait; the rest run as ever)
		boolean land = c.contains(" over ") || LAND.matcher(c).find();
		if (!land) {
			return Long.MIN_VALUE;
		}
		var m = TRIPLE.matcher(c);
		if (!m.find()) {
			return Long.MIN_VALUE;
		}
		int cx = (int) Math.floor(Double.parseDouble(m.group(1))) >> 4;
		int cz = (int) Math.floor(Double.parseDouble(m.group(3))) >> 4;
		return ((long) cx << 32) | (cz & 0xFFFFFFFFL);
	}

	/**
	 * forceload add / remove without the wait: vanilla's command loads (or generates) every chunk it adds there and then, on
	 * the server's thread, which for a big crater's land is many seconds of a frozen game. Here the chunks are only marked
	 * forced and come in as the server loads them (the strikes ask for them ahead and only change land that is loaded).
	 */
	/** The strikes' own hold on the land they work on: like vanilla's forceload (the same reach, loaded and ticking) but
	 *  never written to the save, so a server that stops or crashes mid-strike does not keep the land loaded forever. */
	public static final net.minecraft.server.level.TicketType STRIKE_TICKET = net.minecraft.core.Registry.register(
			net.minecraft.core.registries.BuiltInRegistries.TICKET_TYPE, dev.orbital.OrbitalMod.id("strike"),
			new net.minecraft.server.level.TicketType(net.minecraft.server.level.TicketType.NO_TIMEOUT,
					net.minecraft.server.level.TicketType.FLAG_LOADING | net.minecraft.server.level.TicketType.FLAG_SIMULATION));

	public static void init() {
		// (registers STRIKE_TICKET while the registries are open)
	}

	private static boolean forceload(net.minecraft.world.level.Level lv, String c) {
		if (!(lv instanceof ServerLevel level)) {
			return false;
		}
		String[] w = c.trim().split("\\s+");
		boolean add = w[1].equals("add");
		try {
			if (w.length == 3 && w[2].equals("all")) {
				return false;
			}
			int x0 = Integer.parseInt(w[2]), z0 = Integer.parseInt(w[3]);
			int x1 = w.length >= 6 ? Integer.parseInt(w[4]) : x0, z1 = w.length >= 6 ? Integer.parseInt(w[5]) : z0;
			int cx0 = Math.min(x0, x1) >> 4, cx1 = Math.max(x0, x1) >> 4, cz0 = Math.min(z0, z1) >> 4, cz1 = Math.max(z0, z1) >> 4;
			if ((long) (cx1 - cx0 + 1) * (cz1 - cz0 + 1) > 256) {
				return false; // (vanilla's own limit: let it refuse)
			}
			for (int cx = cx0; cx <= cx1; cx++) {
				for (int cz = cz0; cz <= cz1; cz++) {
					net.minecraft.world.level.ChunkPos pos = new net.minecraft.world.level.ChunkPos(cx, cz);
					if (add) {
						level.getChunkSource().addTicketWithRadius(STRIKE_TICKET, pos, 2);
					} else {
						level.getChunkSource().removeTicketWithRadius(STRIKE_TICKET, pos, 2);
					}
				}
			}
			return true;
		} catch (RuntimeException e) {
			return false;
		}
	}

	// ---- block edits ----

	private static final Map<String, BlockState> STATES = new HashMap<>();
	private static final Map<String, Predicate<BlockState>> FILTERS = new HashMap<>();

	private static BlockState state(HolderLookup<Block> blocks, String s) throws CommandSyntaxException {
		BlockState st = STATES.get(s);
		if (st == null) {
			st = BlockStateParser.parseForBlock(blocks, s, false).blockState();
			STATES.put(s, st);
		}
		return st;
	}

	@SuppressWarnings({"rawtypes", "unchecked"})
	private static Predicate<BlockState> filter(HolderLookup<Block> blocks, String s) throws CommandSyntaxException {
		Predicate<BlockState> f = FILTERS.get(s);
		if (f != null) {
			return f;
		}
		Either<BlockStateParser.BlockResult, BlockStateParser.TagResult> r = BlockStateParser.parseForTesting(blocks, s, false);
		if (r.left().isPresent()) {
			BlockStateParser.BlockResult b = r.left().get();
			Block block = b.blockState().getBlock();
			Map<Property<?>, Comparable<?>> props = b.properties();
			f = st -> {
				if (!st.is(block)) {
					return false;
				}
				for (Map.Entry<Property<?>, Comparable<?>> e : props.entrySet()) {
					if (!st.getValue((Property) e.getKey()).equals(e.getValue())) {
						return false;
					}
				}
				return true;
			};
		} else {
			BlockStateParser.TagResult t = r.right().get();
			var tag = t.tag();
			Map<String, String> props = t.vagueProperties();
			f = st -> {
				if (!st.is(tag)) {
					return false;
				}
				for (Map.Entry<String, String> e : props.entrySet()) {
					Property<?> p = st.getBlock().getStateDefinition().getProperty(e.getKey());
					if (p == null) {
						return false;
					}
					var v = p.getValue(e.getValue());
					if (v.isEmpty() || !st.getValue((Property) p).equals(v.get())) {
						return false;
					}
				}
				return true;
			};
		}
		FILTERS.put(s, f);
		return f;
	}

	/** The column's height on the heightmap (one above the highest block that counts), or NONE where it isn't loaded. */
	private static int height(ServerLevel level, int x, int z, int map) {
		LevelChunk c = level.getChunkSource().getChunkNow(x >> 4, z >> 4);
		if (c == null) {
			return HorizonHost.NONE;
		}
		return c.getHeight(MAPS[Math.max(0, Math.min(3, map))], x & 15, z & 15) + 1;
	}

	/** Totals of what the edits did, for the log. */
	public static long editedBlocks, editedRuns;
	/** What the last call did, for the log. */
	public static String last = "";

	private record WaitingEdit(ServerLevel level, HorizonHost.BlockEdit edit, int until) {}

	private static final List<WaitingEdit> WAITING_EDITS = new ArrayList<>();

	public static void editBlocks(ServerLevel level, HorizonHost.BlockEdit edit) {
		editBlocks(level, edit, level.getServer().getTickCount() + 1200);
	}

	private static void editBlocks(ServerLevel level, HorizonHost.BlockEdit edit, int until) {
		HolderLookup<Block> blocks = level.registryAccess().lookupOrThrow(Registries.BLOCK);
		BlockState[] palette = new BlockState[edit.palette().size()];
		List<Predicate<BlockState>> filters = new ArrayList<>(edit.filters().size());
		try {
			for (int i = 0; i < palette.length; i++) {
				palette[i] = state(blocks, edit.palette().get(i));
			}
			for (String f : edit.filters()) {
				filters.add(filter(blocks, f));
			}
		} catch (CommandSyntaxException e) {
			OrbitalMod.LOGGER.warn("edit-blocks left out: a block or filter does not parse: {}", e.getMessage());
			return;
		}
		HorizonHost.BlockRun[] runs = edit.runs();
		for (HorizonHost.BlockRun r : runs) {
			if (r.block() < 0 || r.block() >= palette.length || r.only() >= filters.size()) {
				OrbitalMod.LOGGER.warn("edit-blocks left out: an index past the end of its palette or filters");
				return;
			}
		}
		// (the heights are read before any of the edit's changes)
		int[] base = new int[runs.length];
		for (int i = 0; i < runs.length; i++) {
			HorizonHost.BlockRun r = runs[i];
			if (r.surface() < 0) {
				base[i] = r.y();
			} else {
				int h = height(level, r.x(), r.z(), r.surface());
				base[i] = h == HorizonHost.NONE ? Integer.MIN_VALUE : h + r.y();
			}
		}
		ServerChunkCache cache = level.getChunkSource();
		LevelLightEngine light = cache.getLightEngine();
		int minY = level.getMinY(), maxY = level.getMaxY() + 1;
		BlockPos.MutableBlockPos pos = new BlockPos.MutableBlockPos();
		long lastKey = Long.MIN_VALUE;
		LevelChunk chunk = null;
		Heightmap[] maps = new Heightmap[0];
		long changed = 0;
		List<HorizonHost.BlockRun> later = new ArrayList<>();
		for (int i = 0; i < runs.length; i++) {
			HorizonHost.BlockRun r = runs[i];
			if (base[i] == Integer.MIN_VALUE) {
				later.add(r);
				ask(level, r.x() >> 4, r.z() >> 4);
				continue;
			}
			int cx = r.x() >> 4, cz = r.z() >> 4;
			long key = ((long) cx << 32) ^ (cz & 0xFFFFFFFFL);
			if (key != lastKey) {
				lastKey = key;
				chunk = cache.getChunkNow(cx, cz);
				if (chunk != null) {
					List<Heightmap> hm = new ArrayList<>(4);
					for (var e : chunk.getHeightmaps()) {
						hm.add(e.getValue());
					}
					maps = hm.toArray(new Heightmap[0]);
				}
			}
			if (chunk == null) {
				// (land that isn't loaded yet: the run waits for it a while, the server asked to load it)
				later.add(r);
				ask(level, cx, cz);
				continue;
			}
			BlockState to = palette[r.block()];
			Predicate<BlockState> only = r.only() < 0 ? null : filters.get(r.only());
			int y0 = Math.max(base[i], minY), y1 = (int) Math.min((long) base[i] + r.height(), maxY);
			int lx = r.x() & 15, lz = r.z() & 15;
			boolean any = false;
			int lightLo = Integer.MAX_VALUE, lightHi = Integer.MIN_VALUE;
			for (int y = y0; y < y1; y++) {
				int si = chunk.getSectionIndex(y);
				LevelChunkSection sec = chunk.getSection(si);
				BlockState from = sec.getBlockState(lx, y & 15, lz);
				if (from == to || (only != null && !only.test(from))) {
					continue;
				}
				boolean wasEmpty = sec.hasOnlyAir();
				sec.setBlockState(lx, y & 15, lz, to, false);
				pos.set(r.x(), y, r.z());
				if (from.hasBlockEntity() && (!to.is(from.getBlock()) || !to.hasBlockEntity())) {
					chunk.removeBlockEntity(pos);
				}
				if (to.hasBlockEntity()) {
					chunk.getBlockEntity(pos, LevelChunk.EntityCreationType.IMMEDIATE);
				}
				for (Heightmap m : maps) {
					m.update(lx, y, lz, to);
				}
				boolean isEmpty = sec.hasOnlyAir();
				if (wasEmpty != isEmpty) {
					light.updateSectionStatus(SectionPos.of(pos), isEmpty);
				}
				if (LightEngine.hasDifferentLightProperties(from, to)) {
					// (light is checked at the ends of what changed in the column, below: the light engine spreads it through
					// the rest from there, and a check queued for every block of a big edit swamps it)
					lightLo = Math.min(lightLo, y);
					lightHi = Math.max(lightHi, y);
				}
				cache.blockChanged(pos);
				changed++;
				any = true;
			}
			if (lightLo <= lightHi) {
				light.checkBlock(new BlockPos(r.x(), lightHi, r.z()));
				if (lightLo != lightHi) {
					light.checkBlock(new BlockPos(r.x(), lightLo, r.z()));
				}
				for (int y = lightLo + 16; y < lightHi; y += 16) {
					light.checkBlock(new BlockPos(r.x(), y, r.z()));
				}
			}
			if (any) {
				chunk.markUnsaved();
			}
		}
		last = "edit: " + runs.length + " runs, " + changed + " blocks changed" + (later.isEmpty() ? "" : ", " + later.size() + " runs waiting for their land");
		if (!later.isEmpty() && level.getServer().getTickCount() < until) {
			WAITING_EDITS.add(new WaitingEdit(level, new HorizonHost.BlockEdit(edit.palette(), edit.filters(), later.toArray(new HorizonHost.BlockRun[0])), until));
		}
		editedBlocks += changed;
		editedRuns += runs.length;
	}

	// ---- reading the ground ----

	public static HorizonHost.SurfaceHeights surfaceHeights(ServerLevel level, int tag, int[] xz, int map) {
		last = "heights of " + xz.length / 2 + " columns";
		int[] h = new int[xz.length / 2];
		for (int i = 0; i < h.length; i++) {
			h[i] = height(level, xz[i * 2], xz[i * 2 + 1], map);
		}
		return new HorizonHost.SurfaceHeights(tag, h);
	}

	public static HorizonHost.ColumnBlocks columns(ServerLevel level, int tag, int[] xz, int map, int below, int above) {
		int n = xz.length / 2, per = below + above;
		last = "columns: " + n + " of " + per;
		int[] bases = new int[n];
		short[] blocks = new short[n * per];
		int[] tints = new int[n * 3];
		List<String> palette = new ArrayList<>();
		Map<Block, Short> index = new HashMap<>();
		palette.add("minecraft:air");
		index.put(net.minecraft.world.level.block.Blocks.AIR, (short) 0);
		int minY = level.getMinY(), maxY = level.getMaxY();
		BlockPos.MutableBlockPos pos = new BlockPos.MutableBlockPos();
		for (int i = 0; i < n; i++) {
			int x = xz[i * 2], z = xz[i * 2 + 1];
			LevelChunk c = level.getChunkSource().getChunkNow(x >> 4, z >> 4);
			if (c == null) {
				bases[i] = HorizonHost.NONE;
				continue;
			}
			int b = c.getHeight(MAPS[Math.max(0, Math.min(3, map))], x & 15, z & 15) + 1;
			bases[i] = b;
			for (int j = 0; j < per; j++) {
				int y = b - below + j;
				if (y < minY || y > maxY) {
					continue;
				}
				pos.set(x, y, z);
				Block bl = c.getBlockState(pos).getBlock();
				Short k = index.get(bl);
				if (k == null) {
					k = (short) palette.size();
					palette.add(BuiltInRegistries.BLOCK.getKey(bl).toString());
					index.put(bl, k);
				}
				blocks[i * per + j] = k;
			}
			pos.set(x, b, z);
			Biome biome = level.getBiome(pos).value();
			tints[i * 3] = biome.getGrassColor(x, z) & 0xFFFFFF;
			tints[i * 3 + 1] = biome.getFoliageColor() & 0xFFFFFF;
			tints[i * 3 + 2] = biome.getWaterColor() & 0xFFFFFF;
		}
		return new HorizonHost.ColumnBlocks(tag, palette, bases, blocks, tints);
	}
}
