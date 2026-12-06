package dev.orbital.server;

import dev.orbital.horizon.HorizonHost;
import dev.orbital.net.Wire;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerPlayer;

/**
 * Horizon's atlas.block-sprites, on a server that has no models: the faces come from each player's own game. The blocks
 * named so far are one list, the same for every player (every block, then whatever states the strikes have asked for), and
 * every client lays the textures out in its atlas in that list's order, so a tile number means the same on every screen
 * (a pass drawn for one player is shown to the others too). The answers come a moment late: the mod is told the textures
 * changed (resources-version) and asks again.
 */
public final class Atlas {
	private static final List<String> NAMES = new ArrayList<>();
	private static final Map<String, Integer> INDEX = new HashMap<>();
	private static MinecraftServer server;

	private Atlas() {}

	static void start(MinecraftServer s) {
		server = s;
		NAMES.clear();
		INDEX.clear();
		for (var b : BuiltInRegistries.BLOCK) {
			add(BuiltInRegistries.BLOCK.getKey(b).toString());
		}
	}

	private static boolean add(String n) {
		if (INDEX.containsKey(n)) {
			return false;
		}
		INDEX.put(n, NAMES.size());
		NAMES.add(n);
		return true;
	}

	/** A player joined: the whole list, and the faces of every block asked for at once. */
	static void join(Session s) {
		Wire.Out m = new Wire.Out(Wire.S_ATLAS_NAMES).i(0).i(NAMES.size());
		for (String n : NAMES) {
			m.s(n);
		}
		s.send(m);
		ask(s, new ArrayList<>(NAMES));
	}

	private static void ask(Session s, List<String> names) {
		List<String> fresh = new ArrayList<>();
		for (String n : names) {
			if (s.asked.add(n)) {
				fresh.add(n);
			}
		}
		if (fresh.isEmpty()) {
			return;
		}
		Wire.Out m = new Wire.Out(Wire.S_ATLAS_ASK).i(fresh.size());
		for (String n : fresh) {
			m.s(n);
		}
		s.send(m);
	}

	static List<HorizonHost.AtlasFaces> lookup(Session s, List<String> names) {
		List<HorizonHost.AtlasFaces> out = new ArrayList<>(names.size());
		List<String> missing = new ArrayList<>();
		int start = NAMES.size();
		List<String> added = new ArrayList<>();
		for (int i = 0; i < names.size(); i++) {
			String n = names.get(i);
			HorizonHost.AtlasFaces f = i < 4096 ? s.faces.get(n) : null;
			out.add(f);
			if (f == null && i < 4096 && !s.faces.containsKey(n)) {
				missing.add(n);
				if (add(n)) {
					added.add(n);
				}
			}
		}
		if (!added.isEmpty() && server != null) {
			Wire.Out m = new Wire.Out(Wire.S_ATLAS_NAMES).i(start).i(added.size());
			for (String n : added) {
				m.s(n);
			}
			byte[] b = m.bytes();
			for (ServerPlayer p : server.getPlayerList().getPlayers()) {
				net.fabricmc.fabric.api.networking.v1.ServerPlayNetworking.send(p, new Wire.ToClient(b));
			}
		}
		if (!missing.isEmpty()) {
			ask(s, missing);
		}
		return out;
	}

	/** The faces a player's game worked out (Wire.C_ATLAS). */
	static void answer(Session s, Wire.In in) {
		int n = in.i();
		for (int k = 0; k < n; k++) {
			String name = in.s();
			if (!in.bool()) {
				s.faces.put(name, null);
				continue;
			}
			List<List<HorizonHost.AtlasFace>> sides = new ArrayList<>();
			int ns = in.i();
			for (int j = 0; j < ns; j++) {
				int nf = in.i();
				List<HorizonHost.AtlasFace> side = new ArrayList<>(nf);
				for (int q = 0; q < nf; q++) {
					HorizonHost.AtlasSprite sp = sprite(in);
					float[] rect = {in.f(), in.f(), in.f(), in.f()};
					float inset = in.f();
					float[] uv = {in.f(), in.f(), in.f(), in.f(), in.f(), in.f()};
					int tint = in.b(), tintColor = in.i();
					boolean tr = in.bool();
					side.add(new HorizonHost.AtlasFace(sp, rect, inset, uv, tint, tintColor, tr));
				}
				sides.add(side);
			}
			HorizonHost.AtlasSprite particle = in.bool() ? sprite(in) : null;
			boolean cube = in.bool();
			s.faces.put(name, new HorizonHost.AtlasFaces(sides, particle, cube));
		}
		s.resources++;
	}

	private static HorizonHost.AtlasSprite sprite(Wire.In in) {
		return new HorizonHost.AtlasSprite(in.i(), in.i(), in.bool(), in.bool());
	}

	/** The client's textures were loaded anew: what it said before no longer holds. */
	static void reset(Session s) {
		s.faces.clear();
		s.asked.clear();
		s.resources++;
		ask(s, new ArrayList<>(NAMES));
	}

	static final Set<String> NONE = new HashSet<>();
}
