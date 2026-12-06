package dev.orbital.client;

import dev.orbital.OrbitalMod;
import dev.orbital.horizon.HorizonHost;
import dev.orbital.net.Wire;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import net.fabricmc.fabric.api.client.networking.v1.ClientPlayNetworking;
import net.minecraft.client.KeyMapping;
import net.minecraft.client.Minecraft;
import net.minecraft.client.player.LocalPlayer;
import net.minecraft.client.resources.sounds.SimpleSoundInstance;
import net.minecraft.client.resources.sounds.SoundInstance;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.resources.Identifier;
import net.minecraft.sounds.SoundSource;
import net.minecraft.util.RandomSource;
import net.minecraft.world.level.ClipContext;
import net.minecraft.world.phys.BlockHitResult;
import net.minecraft.world.phys.HitResult;
import net.minecraft.world.phys.Vec3;

/**
 * The client's side of the mod: the original runs on the server (dev.orbital.server.Session); this sends it what the player
 * does (the use button with the designator, the wheel's key and clicks, where the crosshair lands) and does what only the
 * player's own game can (the pass, the wheel, the panel, the shake, carrying them).
 */
public final class ClientBridge {
	private ClientBridge() {}

	static KeyMapping wheelKey;
	private static final Minecraft mc = Minecraft.getInstance();
	private static final RandomSource random = RandomSource.create();
	private static final Set<String> claimed = new HashSet<>();
	private static boolean wheelWasDown, using;
	private static int useTicks, useSlot;
	private static String useId;
	/** Ticks the use button counts as held (AutoTest). */
	static int forceUse;
	private static HorizonScreen screen;
	static int hudCorner = -1;
	static List<HorizonHost.HudLine> hudLines = List.of();
	private static float frameAvg = 1f / 60f;
	private static long lastFrameNs;
	private static int ticks;

	// carrying
	private static Vec3 carry;
	private static float carryTurn;
	private static boolean carriedLastTick, broke;
	private static int sneakTicks;
	private static Vec3 thrown;

	static void send(Wire.Out m) {
		if (mc.getConnection() != null && ClientPlayNetworking.canSend(Wire.ToServer.TYPE)) {
			ClientPlayNetworking.send(new Wire.ToServer(m.bytes()));
		}
	}

	/** Every frame: how long frames take (the mod paces its edits by it). */
	static void frame() {
		long now = System.nanoTime();
		if (lastFrameNs != 0) {
			float dt = Math.min(0.2f, (now - lastFrameNs) / 1e9f);
			frameAvg += (dt - frameAvg) * 0.1f;
		}
		lastFrameNs = now;
	}

	static void left() {
		claimed.clear();
		using = false;
		hudCorner = -1;
		hudLines = List.of();
		carry = null;
		carriedLastTick = false;
		PostPass.clearAll();
		ClientFx.clear();
	}

	static void tick(Minecraft mc) {
		LocalPlayer p = mc.player;
		if (p == null) {
			return;
		}
		ticks++;
		boolean playing = mc.gui.screen() == null;
		// the wheel's key
		boolean wheel = playing && wheelKey.isDown();
		if (wheel != wheelWasDown) {
			wheelWasDown = wheel;
			send(new Wire.Out(Wire.C_KEY).s("wheel").bool(wheel));
		}
		while (wheelKey.consumeClick()) {
			// (read above)
		}
		// the use button with a claimed item in the main hand
		var stack = p.getMainHandItem();
		String id = stack.isEmpty() ? "" : BuiltInRegistries.ITEM.getKey(stack.getItem()).toString();
		boolean holding = claimed.contains(id);
		boolean forced = forceUse > 0;
		if (forced) {
			forceUse--;
		}
		boolean down = playing && holding && (mc.options.keyUse.isDown() || forced);
		int slot = p.getInventory().getSelectedSlot();
		if (using && (!down || slot != useSlot || !id.equals(useId))) {
			send(new Wire.Out(Wire.C_USE_STOP).i(useTicks));
			using = false;
		}
		if (down && !using) {
			using = true;
			useTicks = 0;
			useSlot = slot;
			useId = id;
			send(new Wire.Out(Wire.C_USE_START));
		} else if (using) {
			useTicks++;
		}
		// where the crosshair lands, while the designator is in hand (the server's own world may not reach that far)
		if (holding) {
			Wire.Out m = new Wire.Out(Wire.C_AIM);
			float pt = mc.getDeltaTracker().getGameTimeDeltaPartialTick(false);
			Vec3 eye = p.getEyePosition(pt), to = eye.add(p.getViewVector(pt).scale(1024));
			BlockHitResult hit = mc.level.clip(new ClipContext(eye, to, ClipContext.Block.OUTLINE, ClipContext.Fluid.NONE, p));
			if (hit != null && hit.getType() == HitResult.Type.BLOCK) {
				var bp = hit.getBlockPos();
				var loc = hit.getLocation();
				m.bool(true).i(bp.getX()).i(bp.getY()).i(bp.getZ()).dbl(loc.x).dbl(loc.y).dbl(loc.z)
						.s(BuiltInRegistries.BLOCK.getKey(mc.level.getBlockState(bp).getBlock()).toString());
			} else {
				m.bool(false);
			}
			send(m);
		}
		// the cursor, while the wheel is open
		if (screen != null && mc.gui.screen() == screen) {
			var w = mc.getWindow();
			double mx = mc.mouseHandler.xpos() * w.getGuiScaledWidth() / w.getScreenWidth();
			double my = mc.mouseHandler.ypos() * w.getGuiScaledHeight() / w.getScreenHeight();
			float[] c = screen.cursor(mx, my);
			send(new Wire.Out(Wire.C_CURSOR).bool(true).f(c[0]).f(c[1]));
		}
		if (ticks % 10 == 0) {
			send(new Wire.Out(Wire.C_FRAME).f(frameAvg));
		}
		carryTick(p);
		BlockSprites.checkResources();
	}

	// ---- carrying: Horizon's carry-player, done here a tick at a time as the server asks ----

	private static void carryTick(LocalPlayer p) {
		boolean now = carry != null;
		if (now) {
			sneakTicks = mc.options.keyShift.isDown() ? sneakTicks + 1 : 0;
			if (sneakTicks >= 10 && !broke) {
				broke = true;
				send(new Wire.Out(Wire.C_CARRY).bool(true));
			}
			if (!broke) {
				p.getAbilities().flying = false;
				p.setDeltaMovement(Vec3.ZERO);
				p.move(net.minecraft.world.entity.MoverType.SELF, carry);
				p.resetFallDistance();
				float t = Math.max(-6f, Math.min(6f, carryTurn));
				if (t != 0f) {
					p.setYRot(p.getYRot() + t);
				}
			}
		} else if (carriedLastTick) {
			p.setDeltaMovement(thrown != null ? thrown : p.getDeltaMovement().scale(0.2));
			thrown = null;
			sneakTicks = 0;
			if (broke) {
				broke = false;
				send(new Wire.Out(Wire.C_CARRY).bool(false));
			}
		}
		carriedLastTick = now;
		carry = null;
	}

	private static float c4(float v) {
		return Float.isNaN(v) ? 0f : Math.max(-4f, Math.min(4f, v));
	}

	// ---- what the server sends ----

	static void receive(Wire.In in) {
		LocalPlayer p = mc.player;
		switch (in.op) {
			case Wire.S_CLAIM -> {
				claimed.clear();
				int n = in.i();
				for (int i = 0; i < n; i++) {
					claimed.add(in.s());
				}
			}
			case Wire.S_UI_SHOW -> {
				int n = in.i();
				List<HorizonHost.Draw> draws = new ArrayList<>(n);
				for (int i = 0; i < n; i++) {
					switch (in.b()) {
						case 0 -> draws.add(new HorizonHost.Fill(in.f(), in.f(), in.f(), in.f(), in.i()));
						case 1 -> {
							float[] xy = new float[in.i()];
							for (int j = 0; j < xy.length; j++) {
								xy[j] = in.f();
							}
							draws.add(new HorizonHost.Quad(xy, in.i()));
						}
						case 2 -> draws.add(new HorizonHost.Sprite(in.s(), in.f(), in.f(), in.f(), in.f(), in.i()));
						case 3 -> draws.add(new HorizonHost.Item(in.s(), in.s(), in.f(), in.f(), in.f()));
						default -> draws.add(new HorizonHost.Text(in.s(), in.f(), in.f(), in.i(), in.bool()));
					}
				}
				if (screen == null || mc.gui.screen() != screen) {
					screen = new HorizonScreen();
					screen.draws = draws;
					mc.gui.setScreen(screen);
				} else {
					screen.draws = draws;
				}
			}
			case Wire.S_UI_CLOSE -> {
				if (screen != null && mc.gui.screen() == screen) {
					HorizonScreen s = screen;
					screen = null;
					s.closeByMod();
				}
			}
			case Wire.S_HUD -> {
				int corner = in.i(), n = in.i();
				List<HorizonHost.HudLine> lines = new ArrayList<>(n);
				for (int i = 0; i < n; i++) {
					lines.add(new HorizonHost.HudLine(in.s(), in.i()));
				}
				hudCorner = corner;
				hudLines = lines;
			}
			case Wire.S_PASS -> PostPass.setPass(in.s(), in.s());
			case Wire.S_PARAMS -> {
				String src = in.s();
				float[] v = new float[16];
				for (int i = 0; i < 16; i++) {
					v[i] = in.f();
				}
				PostPass.setParams(src, v);
			}
			case Wire.S_DATA -> PostPass.setData(in.s(), in.words());
			case Wire.S_CLEAR -> PostPass.clear(in.s());
			case Wire.S_SHAKE -> ClientFx.shake(Math.max(0f, Math.min(1f, in.f())), Math.min(30f, in.f()));
			case Wire.S_HAND -> {
				in.f();
				in.f();
				in.f();
			}
			case Wire.S_CARRY -> {
				carry = new Vec3(c4(in.f()), c4(in.f()), c4(in.f()));
				carryTurn = in.f();
			}
			case Wire.S_PUSH -> {
				Vec3 v = new Vec3(c4(in.f()), c4(in.f()), c4(in.f()));
				if (p != null && !p.isSpectator()) {
					if (carriedLastTick) {
						thrown = thrown == null ? v : thrown.add(v);
					} else {
						p.addDeltaMovement(v);
						if (v.y > 0) {
							p.setOnGround(false);
						}
					}
				}
			}
			case Wire.S_ATLAS_NAMES -> BlockSprites.names(in);
			case Wire.S_ATLAS_ASK -> BlockSprites.ask(in);
			case Wire.S_SOUND -> {
				Identifier id = Identifier.tryParse(in.s());
				float vol = in.f(), pitch = in.f();
				if (id != null) {
					mc.getSoundManager().play(new SimpleSoundInstance(id, SoundSource.MASTER, vol, pitch, random, false, 0,
							SoundInstance.Attenuation.NONE, 0, 0, 0, true));
				}
			}
			default -> OrbitalMod.LOGGER.debug("unknown message {}", in.op);
		}
	}

	static void screenGone(HorizonScreen s, boolean byMod) {
		if (!byMod) {
			send(new Wire.Out(Wire.C_CLOSED));
		}
		if (screen == s) {
			screen = null;
		}
	}
}
