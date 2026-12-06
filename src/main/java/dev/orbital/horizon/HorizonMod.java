package dev.orbital.horizon;

import com.dylibso.chicory.compiler.MachineFactoryCompiler;
import com.dylibso.chicory.runtime.ExportFunction;
import com.dylibso.chicory.runtime.HostFunction;
import com.dylibso.chicory.runtime.ImportValues;
import com.dylibso.chicory.runtime.Instance;
import com.dylibso.chicory.runtime.Memory;
import com.dylibso.chicory.wasm.Parser;
import com.dylibso.chicory.wasm.WasmModule;
import com.dylibso.chicory.wasm.types.FunctionType;
import com.dylibso.chicory.wasm.types.ValType;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

/**
 * Runs a Horizon mod (a core WebAssembly module built with the Horizon mod SDK, wit-bindgen's canonical ABI) and hands its
 * calls to a {@link HorizonHost}. This is the glue between the original Orbital Laser, unchanged, and Minecraft.
 */
public final class HorizonMod {
	private static final ValType I32 = ValType.I32, I64 = ValType.I64, F32 = ValType.F32, F64 = ValType.F64;

	private final HorizonHost host;
	private final Instance instance;
	private final Memory mem;
	private final ExportFunction realloc, init, initPost, tick, frame, command, commandPost, chat;

	public record Registration(List<String> commands, boolean tick, boolean frame, boolean chat) {}

	/** The module, parsed and compiled to Java bytecode once: each player's copy of the mod is an instance of it. */
	public record Compiled(WasmModule module, java.util.function.Function<Instance, com.dylibso.chicory.runtime.Machine> machines) {
		public static Compiled of(byte[] wasm) {
			WasmModule module = Parser.parse(wasm);
			return new Compiled(module, MachineFactoryCompiler.compile(module));
		}
	}

	public HorizonMod(byte[] wasm, HorizonHost host, boolean compile) {
		this(compile ? Compiled.of(wasm) : new Compiled(Parser.parse(wasm), null), host);
	}

	public HorizonMod(Compiled compiled, HorizonHost host) {
		this.host = host;
		ImportValues imports = ImportValues.builder().withFunctions(new ArrayList<>(functions())).build();
		Instance.Builder b = Instance.builder(compiled.module()).withImportValues(imports);
		if (compiled.machines() != null) {
			b.withMachineFactory(compiled.machines());
		}
		instance = b.build();
		mem = instance.memory();
		realloc = instance.export("cabi_realloc");
		init = instance.export("horizon:mods/events@0.1.0#init");
		initPost = instance.export("cabi_post_horizon:mods/events@0.1.0#init");
		tick = instance.export("horizon:mods/events@0.1.0#tick");
		frame = instance.export("horizon:mods/events@0.1.0#frame");
		command = instance.export("horizon:mods/events@0.1.0#command");
		commandPost = instance.export("cabi_post_horizon:mods/events@0.1.0#command");
		chat = instance.export("horizon:mods/events@0.1.0#chat");
	}

	// ---- exports ----

	/** init: the registration, or throws with the mod's error. */
	public Registration init() {
		int r = (int) init.apply()[0];
		try {
			if (mem.read(r) != 0) {
				throw new IllegalStateException("the mod refused to start: " + str(r + 4));
			}
			List<String> cmds = strings(mem.readInt(r + 4), mem.readInt(r + 8));
			return new Registration(cmds, mem.read(r + 12) != 0, mem.read(r + 13) != 0, mem.read(r + 14) != 0);
		} finally {
			initPost.apply(r);
		}
	}

	public void tick(long t) {
		tick.apply(t);
	}

	public void frame(float seconds) {
		frame.apply(Float.floatToRawIntBits(seconds) & 0xFFFFFFFFL);
	}

	/** The command's answer: {ok, text} where text may be null (ok with nothing to say). */
	public Object[] command(String name, String args) {
		long[] n = lower(name), a = lower(args);
		int r = (int) command.apply(n[0], n[1], a[0], a[1])[0];
		try {
			if (mem.read(r) == 0) {
				return new Object[] {true, mem.read(r + 4) == 0 ? null : str(r + 8)};
			}
			return new Object[] {false, str(r + 4)};
		} finally {
			commandPost.apply(r);
		}
	}

	public void chat(String text) {
		long[] t = lower(text);
		chat.apply(t[0], t[1]);
	}

	// ---- memory helpers ----

	private int alloc(int align, int size) {
		if (size == 0) {
			return align;
		}
		return (int) realloc.apply(0, 0, align, size)[0];
	}

	/** A string copied into the mod's memory (it takes it over): {ptr, len}. */
	private long[] lower(String s) {
		byte[] b = s.getBytes(StandardCharsets.UTF_8);
		int p = alloc(1, b.length);
		mem.write(p, b);
		return new long[] {p, b.length};
	}

	private void putString(int at, String s) {
		long[] l = lower(s == null ? "" : s);
		mem.writeI32(at, (int) l[0]);
		mem.writeI32(at + 4, (int) l[1]);
	}

	private String str(int at) {
		return text(mem.readInt(at), mem.readInt(at + 4));
	}

	private String text(int ptr, int len) {
		return len == 0 ? "" : new String(mem.readBytes(ptr, len), StandardCharsets.UTF_8);
	}

	private List<String> strings(int ptr, int len) {
		List<String> out = new ArrayList<>(len);
		for (int i = 0; i < len; i++) {
			out.add(str(ptr + i * 8));
		}
		return out;
	}

	private static float f(long bits) {
		return Float.intBitsToFloat((int) bits);
	}

	private static double d(long bits) {
		return Double.longBitsToDouble(bits);
	}

	// ---- imports ----

	private interface Body {
		long[] call(long[] a);
	}

	private HostFunction fn(String iface, String name, List<ValType> params, List<ValType> results, Body body) {
		return new HostFunction("horizon:mods/" + iface + "@0.1.0", name, FunctionType.of(params, results), (inst, args) -> body.call(args));
	}

	private static List<ValType> p(ValType... t) {
		return List.of(t);
	}

	private static final long[] NOTHING = null;

	private static long[] one(long v) {
		return new long[] {v};
	}

	private void putHeld(int at, HorizonHost.HeldItem h) {
		putString(at, h.id());
		mem.writeI32(at + 8, h.count());
		mem.writeI32(at + 12, h.slot());
		putOptString(at + 16, h.customName());
		putOptString(at + 28, h.customData());
	}

	private void putOptString(int at, String s) {
		mem.writeByte(at, (byte) (s == null ? 0 : 1));
		if (s != null) {
			putString(at + 4, s);
		}
	}

	private void putSprite(int at, HorizonHost.AtlasSprite s) {
		mem.writeI32(at, s.array());
		mem.writeI32(at + 4, s.layer());
		mem.writeByte(at + 8, (byte) (s.animated() ? 1 : 0));
		mem.writeByte(at + 9, (byte) (s.cutout() ? 1 : 0));
	}

	private List<HostFunction> functions() {
		List<HostFunction> l = new ArrayList<>();
		// log
		l.add(fn("log", "write", p(I32, I32, I32), p(), a -> {
			host.log((int) a[0], text((int) a[1], (int) a[2]));
			return NOTHING;
		}));
		// game
		l.add(fn("game", "get-player", p(I32), p(), a -> {
			int r = (int) a[0];
			HorizonHost.Player pl = host.player();
			mem.writeByte(r, (byte) (pl == null ? 0 : 1));
			if (pl != null) {
				int q = r + 8;
				mem.writeF64(q, pl.x());
				mem.writeF64(q + 8, pl.y());
				mem.writeF64(q + 16, pl.z());
				mem.writeF32(q + 24, pl.yaw());
				mem.writeF32(q + 28, pl.pitch());
				mem.writeF32(q + 32, pl.health());
				mem.writeI32(q + 36, pl.food());
				putString(q + 40, pl.dimension());
			}
			return NOTHING;
		}));
		l.add(fn("game", "get-clock", p(I32), p(), a -> {
			int r = (int) a[0];
			HorizonHost.Clock c = host.clock();
			mem.writeByte(r, (byte) (c == null ? 0 : 1));
			if (c != null) {
				mem.writeLong(r + 8, c.gameTime());
				mem.writeLong(r + 16, c.dayTime());
			}
			return NOTHING;
		}));
		l.add(fn("game", "player-flying", p(), p(I32), a -> one(host.playerFlying() ? 1 : 0)));
		// chat
		l.add(fn("chat", "show", p(I32, I32), p(), a -> {
			host.chat(text((int) a[0], (int) a[1]));
			return NOTHING;
		}));
		// hud
		l.add(fn("hud", "set-panel", p(I32, I32, I32), p(), a -> {
			List<HorizonHost.HudLine> lines = new ArrayList<>();
			for (int i = 0; i < a[2]; i++) {
				int q = (int) a[1] + i * 12;
				lines.add(new HorizonHost.HudLine(str(q), mem.readInt(q + 8)));
			}
			host.hudPanel((int) a[0], lines);
			return NOTHING;
		}));
		l.add(fn("hud", "clear", p(), p(), a -> {
			host.hudClear();
			return NOTHING;
		}));
		// storage
		l.add(fn("storage", "get", p(I32, I32, I32), p(), a -> {
			int r = (int) a[2];
			byte[] v = host.storageGet(text((int) a[0], (int) a[1]));
			mem.writeByte(r, (byte) (v == null ? 0 : 1));
			if (v != null) {
				int q = alloc(1, v.length);
				mem.write(q, v);
				mem.writeI32(r + 4, q);
				mem.writeI32(r + 8, v.length);
			}
			return NOTHING;
		}));
		l.add(fn("storage", "set", p(I32, I32, I32, I32, I32), p(), a -> {
			int r = (int) a[4];
			String err = host.storageSet(text((int) a[0], (int) a[1]), a[3] == 0 ? new byte[0] : mem.readBytes((int) a[2], (int) a[3]));
			mem.writeByte(r, (byte) (err == null ? 0 : 1));
			if (err != null) {
				putString(r + 4, err);
			}
			return NOTHING;
		}));
		l.add(fn("storage", "delete", p(I32, I32), p(), a -> {
			host.storageDelete(text((int) a[0], (int) a[1]));
			return NOTHING;
		}));
		// input
		l.add(fn("input", "claim-items", p(I32, I32), p(), a -> {
			host.claimItems(strings((int) a[0], (int) a[1]));
			return NOTHING;
		}));
		l.add(fn("input", "register-key", p(I32, I32, I32, I32, I32, I32), p(), a -> {
			host.registerKey(text((int) a[0], (int) a[1]), text((int) a[2], (int) a[3]), text((int) a[4], (int) a[5]));
			return NOTHING;
		}));
		l.add(fn("input", "held", p(I32), p(), a -> {
			int r = (int) a[0];
			HorizonHost.HeldItem h = host.held();
			mem.writeByte(r, (byte) (h == null ? 0 : 1));
			if (h != null) {
				putHeld(r + 4, h);
			}
			return NOTHING;
		}));
		l.add(fn("input", "poll", p(I32), p(), a -> {
			int r = (int) a[0];
			List<HorizonHost.Event> ev = host.poll();
			int base = alloc(4, ev.size() * 48);
			for (int i = 0; i < ev.size(); i++) {
				int q = base + i * 48;
				switch (ev.get(i)) {
					case HorizonHost.UseStart u -> {
						mem.writeByte(q, (byte) 0);
						putHeld(q + 4, u.item());
						mem.writeI32(q + 44, u.ticks());
					}
					case HorizonHost.UseStop u -> {
						mem.writeByte(q, (byte) 1);
						putHeld(q + 4, u.item());
						mem.writeI32(q + 44, u.ticks());
					}
					case HorizonHost.KeyDown k -> {
						mem.writeByte(q, (byte) 2);
						putString(q + 4, k.name());
					}
					case HorizonHost.KeyUp k -> {
						mem.writeByte(q, (byte) 3);
						putString(q + 4, k.name());
					}
					case HorizonHost.ScreenClick c -> {
						mem.writeByte(q, (byte) 4);
						mem.writeF32(q + 4, c.x());
						mem.writeF32(q + 8, c.y());
						mem.writeI32(q + 12, c.button());
					}
					case HorizonHost.ScreenClosed c -> mem.writeByte(q, (byte) 5);
				}
			}
			mem.writeI32(r, base);
			mem.writeI32(r + 4, ev.size());
			return NOTHING;
		}));
		l.add(fn("input", "poll-typed", p(I32), p(), a -> {
			int r = (int) a[0];
			List<HorizonHost.Typed> ty = host.pollTyped();
			int base = alloc(4, ty.size() * 12);
			for (int i = 0; i < ty.size(); i++) {
				int q = base + i * 12;
				mem.writeByte(q, (byte) (ty.get(i).key() ? 1 : 0));
				putString(q + 4, ty.get(i).value());
			}
			mem.writeI32(r, base);
			mem.writeI32(r + 4, ty.size());
			return NOTHING;
		}));
		// ui
		l.add(fn("ui", "show", p(I32, I32), p(), a -> {
			List<HorizonHost.Draw> draws = new ArrayList<>((int) a[1]);
			for (int i = 0; i < a[1]; i++) {
				int q = (int) a[0] + i * 32;
				int k = mem.read(q);
				int s = q + 4;
				switch (k) {
					case 0 -> draws.add(new HorizonHost.Fill(mem.readFloat(s), mem.readFloat(s + 4), mem.readFloat(s + 8), mem.readFloat(s + 12), mem.readInt(s + 16)));
					case 1 -> {
						int pp = mem.readInt(s), pn = mem.readInt(s + 4);
						float[] xy = new float[pn * 2];
						for (int j = 0; j < pn * 2; j++) {
							xy[j] = mem.readFloat(pp + j * 4);
						}
						draws.add(new HorizonHost.Quad(xy, mem.readInt(s + 8)));
					}
					case 2 -> draws.add(new HorizonHost.Sprite(str(s), mem.readFloat(s + 8), mem.readFloat(s + 12), mem.readFloat(s + 16), mem.readFloat(s + 20), mem.readInt(s + 24)));
					case 3 -> draws.add(new HorizonHost.Item(str(s), str(s + 8), mem.readFloat(s + 16), mem.readFloat(s + 20), mem.readFloat(s + 24)));
					case 4 -> draws.add(new HorizonHost.Text(str(s), mem.readFloat(s + 8), mem.readFloat(s + 12), mem.readInt(s + 16), mem.read(s + 20) != 0));
					default -> {}
				}
			}
			host.uiShow(draws);
			return NOTHING;
		}));
		l.add(fn("ui", "close", p(), p(), a -> {
			host.uiClose();
			return NOTHING;
		}));
		l.add(fn("ui", "cursor", p(I32), p(), a -> {
			int r = (int) a[0];
			float[] c = host.uiCursor();
			mem.writeByte(r, (byte) (c == null ? 0 : 1));
			if (c != null) {
				mem.writeF32(r + 4, c[0]);
				mem.writeF32(r + 8, c[1]);
			}
			return NOTHING;
		}));
		// atlas
		l.add(fn("atlas", "resources-version", p(), p(I64), a -> one(host.resourcesVersion())));
		l.add(fn("atlas", "block-sprites", p(I32, I32, I32), p(), a -> {
			int r = (int) a[2];
			List<HorizonHost.AtlasFaces> faces = host.blockSprites(strings((int) a[0], (int) a[1]));
			int base = alloc(4, faces.size() * 32);
			for (int i = 0; i < faces.size(); i++) {
				int q = base + i * 32;
				HorizonHost.AtlasFaces bf = faces.get(i);
				mem.writeByte(q, (byte) (bf == null ? 0 : 1));
				if (bf == null) {
					continue;
				}
				int b = q + 4;
				int sides = alloc(4, bf.sides().size() * 8);
				for (int s = 0; s < bf.sides().size(); s++) {
					List<HorizonHost.AtlasFace> side = bf.sides().get(s);
					int fl = alloc(4, side.size() * 68);
					for (int j = 0; j < side.size(); j++) {
						HorizonHost.AtlasFace fc = side.get(j);
						int fq = fl + j * 68;
						putSprite(fq, fc.sprite());
						for (int k = 0; k < 4; k++) {
							mem.writeF32(fq + 12 + k * 4, fc.rect()[k]);
						}
						mem.writeF32(fq + 28, fc.inset());
						for (int k = 0; k < 6; k++) {
							mem.writeF32(fq + 32 + k * 4, fc.uv()[k]);
						}
						mem.writeByte(fq + 56, (byte) fc.tint());
						mem.writeI32(fq + 60, fc.tintColor());
						mem.writeByte(fq + 64, (byte) (fc.translucent() ? 1 : 0));
					}
					mem.writeI32(sides + s * 8, fl);
					mem.writeI32(sides + s * 8 + 4, side.size());
				}
				mem.writeI32(b, sides);
				mem.writeI32(b + 4, bf.sides().size());
				mem.writeByte(b + 8, (byte) (bf.particle() == null ? 0 : 1));
				if (bf.particle() != null) {
					putSprite(b + 12, bf.particle());
				}
				mem.writeByte(b + 24, (byte) (bf.cube() ? 1 : 0));
			}
			mem.writeI32(r, base);
			mem.writeI32(r + 4, faces.size());
			return NOTHING;
		}));
		// render
		l.add(fn("render", "set-post", p(I32, I32), p(), a -> {
			host.setPost(text((int) a[0], (int) a[1]));
			return NOTHING;
		}));
		l.add(fn("render", "set-params", p(I32, I32), p(), a -> {
			float[] v = new float[(int) a[1]];
			for (int i = 0; i < v.length; i++) {
				v[i] = mem.readFloat((int) a[0] + i * 4);
			}
			host.setParams(v);
			return NOTHING;
		}));
		l.add(fn("render", "clear-post", p(), p(), a -> {
			host.clearPost();
			return NOTHING;
		}));
		l.add(fn("render", "set-data", p(I32, I32), p(), a -> {
			int[] v = new int[(int) a[1]];
			java.nio.ByteBuffer bb = java.nio.ByteBuffer.wrap(mem.readBytes((int) a[0], v.length * 4)).order(java.nio.ByteOrder.LITTLE_ENDIAN);
			bb.asIntBuffer().get(v);
			host.setData(v);
			return NOTHING;
		}));
		l.add(fn("render", "set-warp", p(I32, I32), p(), a -> {
			host.setWarp(text((int) a[0], (int) a[1]));
			return NOTHING;
		}));
		l.add(fn("render", "warp-on", p(I32, F64, F64, F64, I32, F32), p(), a -> {
			host.warpOn(a[0] != 0, d(a[1]), d(a[2]), d(a[3]), (int) a[4], f(a[5]));
			return NOTHING;
		}));
		l.add(fn("render", "hold-world", p(I32), p(), a -> {
			host.holdWorld(a[0] != 0);
			return NOTHING;
		}));
		l.add(fn("render", "hold-world-within", p(I32, I32), p(), a -> {
			double[] v = new double[(int) a[1] * 3];
			for (int i = 0; i < v.length; i++) {
				v[i] = mem.readDouble((int) a[0] + i * 8);
			}
			host.holdWorldWithin(v);
			return NOTHING;
		}));
		l.add(fn("render", "set-hand-tint", p(F32, F32, F32), p(), a -> {
			host.setHandTint(f(a[0]), f(a[1]), f(a[2]));
			return NOTHING;
		}));
		l.add(fn("render", "shake", p(F32, F32), p(), a -> {
			host.shake(f(a[0]), f(a[1]));
			return NOTHING;
		}));
		// world
		l.add(fn("world", "raycast", p(F32, I32), p(), a -> {
			int r = (int) a[1];
			HorizonHost.Hit h = host.raycast(f(a[0]));
			mem.writeByte(r, (byte) (h == null ? 0 : 1));
			if (h != null) {
				int q = r + 8;
				mem.writeI32(q, h.blockX());
				mem.writeI32(q + 4, h.blockY());
				mem.writeI32(q + 8, h.blockZ());
				mem.writeF64(q + 16, h.x());
				mem.writeF64(q + 24, h.y());
				mem.writeF64(q + 32, h.z());
				putString(q + 40, h.block());
			}
			return NOTHING;
		}));
		l.add(fn("world", "run-commands", p(I32, I32), p(), a -> {
			host.runCommands(strings((int) a[0], (int) a[1]));
			return NOTHING;
		}));
		l.add(fn("world", "play-sound", p(I32, I32, I32, F64, F64, F64, F32, F32), p(), a -> {
			double[] at = a[2] == 0 ? null : new double[] {d(a[3]), d(a[4]), d(a[5])};
			host.playSound(text((int) a[0], (int) a[1]), at, f(a[6]), f(a[7]));
			return NOTHING;
		}));
		l.add(fn("world", "set-flying-speed", p(I32, F32), p(), a -> {
			host.setFlyingSpeed(a[0] == 0 ? Float.NaN : f(a[1]));
			return NOTHING;
		}));
		l.add(fn("world", "push-player", p(F32, F32, F32), p(), a -> {
			host.pushPlayer(f(a[0]), f(a[1]), f(a[2]));
			return NOTHING;
		}));
		l.add(fn("world", "carry-player", p(F32, F32, F32, F32), p(I32), a -> one(host.carryPlayer(f(a[0]), f(a[1]), f(a[2]), f(a[3])) ? 1 : 0)));
		l.add(fn("world", "edit-blocks", p(I32, I32, I32, I32, I32, I32), p(), a -> {
			List<String> palette = strings((int) a[0], (int) a[1]);
			List<String> filters = strings((int) a[2], (int) a[3]);
			int n = (int) a[5];
			java.nio.ByteBuffer bb = java.nio.ByteBuffer.wrap(mem.readBytes((int) a[4], n * 32)).order(java.nio.ByteOrder.LITTLE_ENDIAN);
			HorizonHost.BlockRun[] runs = new HorizonHost.BlockRun[n];
			for (int i = 0; i < n; i++) {
				int q = i * 32;
				int surface = bb.get(q + 16) == 0 ? -1 : bb.get(q + 17);
				int only = bb.get(q + 24) == 0 ? -1 : bb.getInt(q + 28);
				runs[i] = new HorizonHost.BlockRun(bb.getInt(q), bb.getInt(q + 4), bb.getInt(q + 8), bb.getInt(q + 12), surface, bb.getInt(q + 20), only);
			}
			host.editBlocks(new HorizonHost.BlockEdit(palette, filters, runs));
			return NOTHING;
		}));
		l.add(fn("world", "surface-height", p(I32, I32, I32, I32), p(), a -> {
			host.surfaceHeight((int) a[0], ints((int) a[1], (int) a[2] * 2), (int) a[3]);
			return NOTHING;
		}));
		l.add(fn("world", "read-columns", p(I32, I32, I32, I32, I32, I32), p(), a -> {
			host.readColumns((int) a[0], ints((int) a[1], (int) a[2] * 2), (int) a[3], (int) a[4], (int) a[5]);
			return NOTHING;
		}));
		l.add(fn("world", "poll-surface-heights", p(I32), p(), a -> {
			int r = (int) a[0];
			List<HorizonHost.SurfaceHeights> list = host.pollSurfaceHeights();
			int base = alloc(4, list.size() * 12);
			for (int i = 0; i < list.size(); i++) {
				HorizonHost.SurfaceHeights s = list.get(i);
				int q = base + i * 12;
				mem.writeI32(q, s.tag());
				mem.writeI32(q + 4, putOptInts(s.heights()));
				mem.writeI32(q + 8, s.heights().length);
			}
			mem.writeI32(r, base);
			mem.writeI32(r + 4, list.size());
			return NOTHING;
		}));
		l.add(fn("world", "poll-columns", p(I32), p(), a -> {
			int r = (int) a[0];
			List<HorizonHost.ColumnBlocks> list = host.pollColumns();
			int base = alloc(4, list.size() * 36);
			for (int i = 0; i < list.size(); i++) {
				HorizonHost.ColumnBlocks c = list.get(i);
				int q = base + i * 36;
				mem.writeI32(q, c.tag());
				int pal = alloc(4, c.palette().size() * 8);
				for (int j = 0; j < c.palette().size(); j++) {
					putString(pal + j * 8, c.palette().get(j));
				}
				mem.writeI32(q + 4, pal);
				mem.writeI32(q + 8, c.palette().size());
				mem.writeI32(q + 12, putOptInts(c.bases()));
				mem.writeI32(q + 16, c.bases().length);
				java.nio.ByteBuffer bb = java.nio.ByteBuffer.allocate(c.blocks().length * 2).order(java.nio.ByteOrder.LITTLE_ENDIAN);
				bb.asShortBuffer().put(c.blocks());
				int bl = alloc(2, c.blocks().length * 2);
				mem.write(bl, bb.array());
				mem.writeI32(q + 20, bl);
				mem.writeI32(q + 24, c.blocks().length);
				java.nio.ByteBuffer tb = java.nio.ByteBuffer.allocate(c.tints().length * 4).order(java.nio.ByteOrder.LITTLE_ENDIAN);
				tb.asIntBuffer().put(c.tints());
				int tl = alloc(4, c.tints().length * 4);
				mem.write(tl, tb.array());
				mem.writeI32(q + 28, tl);
				mem.writeI32(q + 32, c.tints().length);
			}
			mem.writeI32(r, base);
			mem.writeI32(r + 4, list.size());
			return NOTHING;
		}));
		return l;
	}

	private int[] ints(int ptr, int n) {
		int[] v = new int[n];
		if (n > 0) {
			java.nio.ByteBuffer.wrap(mem.readBytes(ptr, n * 4)).order(java.nio.ByteOrder.LITTLE_ENDIAN).asIntBuffer().get(v);
		}
		return v;
	}

	/** list<option<s32>> laid out in the mod's memory: its pointer. */
	private int putOptInts(int[] v) {
		java.nio.ByteBuffer bb = java.nio.ByteBuffer.allocate(v.length * 8).order(java.nio.ByteOrder.LITTLE_ENDIAN);
		for (int x : v) {
			bb.putInt(x == HorizonHost.NONE ? 0 : 1);
			bb.putInt(x == HorizonHost.NONE ? 0 : x);
		}
		int p = alloc(4, v.length * 8);
		mem.write(p, bb.array());
		return p;
	}
}
