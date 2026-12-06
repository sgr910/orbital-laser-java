package dev.orbital.client;

import dev.orbital.OrbitalMod;
import dev.orbital.horizon.HorizonHost;
import dev.orbital.net.Wire;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import net.minecraft.client.Minecraft;
import net.minecraft.client.model.geom.builders.UVPair;
import net.minecraft.client.renderer.block.dispatch.BlockStateModel;
import net.minecraft.client.renderer.block.dispatch.BlockStateModelPart;
import net.minecraft.client.renderer.chunk.ChunkSectionLayer;
import net.minecraft.client.renderer.texture.TextureAtlasSprite;
import net.minecraft.client.resources.model.geometry.BakedQuad;
import net.minecraft.commands.arguments.blocks.BlockStateParser;
import net.minecraft.core.Direction;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.tags.BlockTags;
import net.minecraft.util.RandomSource;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import org.joml.Vector3fc;

/**
 * Horizon's atlas.block-sprites: what each block's model draws, side by side, as faces on the block's six sides with their
 * textures (tiles of BlockAtlas), where each lies, how its texture runs across it and how it is tinted.
 */
final class BlockSprites {
	private static final Direction[] SIDES = {Direction.DOWN, Direction.UP, Direction.NORTH, Direction.SOUTH, Direction.WEST, Direction.EAST};
	private static final Map<String, HorizonHost.AtlasFaces> CACHE = new HashMap<>();

	private BlockSprites() {}

	/** The blocks named so far, the same list on every client (dev.orbital.server.Atlas): the tiles go in its order. */
	private static final List<String> NAMES = new ArrayList<>();
	private static int done;

	static void reset() {
		CACHE.clear();
		BlockAtlas.reset();
		done = 0;
	}

	/** Wire.S_ATLAS_NAMES: names from START on. */
	static void names(Wire.In in) {
		int start = in.i(), n = in.i();
		if (start == 0) {
			NAMES.clear();
			reset();
		}
		while (NAMES.size() > start) {
			NAMES.remove(NAMES.size() - 1);
		}
		for (int i = 0; i < n; i++) {
			NAMES.add(in.s());
		}
	}

	/** Works out the faces of the names not yet worked out, in order: so the tiles are laid out as on every other client. */
	private static void catchUp() {
		while (done < NAMES.size()) {
			String n = NAMES.get(done++);
			if (!CACHE.containsKey(n)) {
				HorizonHost.AtlasFaces f;
				try {
					f = faces(n);
				} catch (Throwable e) {
					f = null;
				}
				CACHE.put(n, f);
			}
		}
	}

	/** Wire.S_ATLAS_ASK: the faces of these, back to the server. */
	static void ask(Wire.In in) {
		catchUp();
		int n = in.i();
		Wire.Out m = new Wire.Out(Wire.C_ATLAS).i(n);
		for (int i = 0; i < n; i++) {
			String name = in.s();
			HorizonHost.AtlasFaces f = CACHE.get(name);
			m.s(name).bool(f != null);
			if (f == null) {
				continue;
			}
			m.i(f.sides().size());
			for (List<HorizonHost.AtlasFace> side : f.sides()) {
				m.i(side.size());
				for (HorizonHost.AtlasFace fc : side) {
					sprite(m, fc.sprite());
					for (float v : fc.rect()) {
						m.f(v);
					}
					m.f(fc.inset());
					for (float v : fc.uv()) {
						m.f(v);
					}
					m.b(fc.tint()).i(fc.tintColor()).bool(fc.translucent());
				}
			}
			m.bool(f.particle() != null);
			if (f.particle() != null) {
				sprite(m, f.particle());
			}
			m.bool(f.cube());
		}
		ClientBridge.send(m);
	}

	private static void sprite(Wire.Out m, HorizonHost.AtlasSprite s) {
		m.i(s.array()).i(s.layer()).bool(s.animated()).bool(s.cutout());
	}

	private static Object lastStone;

	/** The textures loaded anew (a resource pack turned on or off): laid out again, and the server told. */
	static void checkResources() {
		try {
			Minecraft mc = Minecraft.getInstance();
			var atlas = (net.minecraft.client.renderer.texture.TextureAtlas) mc.getTextureManager()
					.getTexture(net.minecraft.client.renderer.texture.TextureAtlas.LOCATION_BLOCKS);
			Object stone = atlas.getSprite(net.minecraft.resources.Identifier.withDefaultNamespace("block/stone"));
			if (stone != lastStone) {
				boolean changed = lastStone != null;
				lastStone = stone;
				if (changed) {
					reset();
					ClientBridge.send(new Wire.Out(Wire.C_RESOURCES));
				}
			}
		} catch (Throwable ignored) {
		}
	}

	private static HorizonHost.AtlasFaces faces(String name) throws Exception {
		BlockState state = BlockStateParser.parseForBlock(BuiltInRegistries.BLOCK, name, false).blockState();
		Minecraft mc = Minecraft.getInstance();
		BlockStateModel model = mc.getModelManager().getBlockStateModelSet().get(state);
		List<BlockStateModelPart> parts = new ArrayList<>();
		model.collectParts(RandomSource.create(42), parts);
		List<List<HorizonHost.AtlasFace>> sides = new ArrayList<>();
		for (int s = 0; s < 6; s++) {
			sides.add(new ArrayList<>());
		}
		boolean leftOut = false;
		for (BlockStateModelPart part : parts) {
			List<BakedQuad> quads = new ArrayList<>(part.getQuads(null));
			for (Direction d : SIDES) {
				quads.addAll(part.getQuads(d));
			}
			for (BakedQuad q : quads) {
				HorizonHost.AtlasFace f = face(state, q);
				if (f == null) {
					leftOut = true;
					continue;
				}
				sides.get(q.direction().ordinal()).add(f);
			}
		}
		HorizonHost.AtlasSprite particle = null;
		var pm = model.particleMaterial();
		if (pm != null && pm.sprite() != null) {
			particle = sprite(pm.sprite(), false);
		}
		boolean cube = !leftOut;
		for (List<HorizonHost.AtlasFace> side : sides) {
			boolean whole = false;
			for (HorizonHost.AtlasFace f : side) {
				float[] r = f.rect();
				whole |= f.inset() == 0f && r[0] <= 0.001f && r[1] <= 0.001f && r[2] >= 0.999f && r[3] >= 0.999f;
			}
			cube &= whole;
		}
		if (state.getFluidState().isEmpty() && parts.isEmpty() && particle == null) {
			return null;
		}
		return new HorizonHost.AtlasFaces(sides, particle, cube);
	}

	private static HorizonHost.AtlasSprite sprite(TextureAtlasSprite s, boolean cutout) {
		int tile = BlockAtlas.tile(s);
		return new HorizonHost.AtlasSprite(0, Math.max(0, tile), s.isAnimated(), cutout);
	}

	/** The side's axes (a, b) and the distance from the side's plane, of a point in the block. */
	private static float[] onSide(Direction d, float x, float y, float z) {
		return switch (d) {
			case DOWN -> new float[] {x, z, y};
			case UP -> new float[] {x, z, 1 - y};
			case NORTH -> new float[] {x, y, z};
			case SOUTH -> new float[] {x, y, 1 - z};
			case WEST -> new float[] {z, y, x};
			case EAST -> new float[] {z, y, 1 - x};
		};
	}

	private static HorizonHost.AtlasFace face(BlockState state, BakedQuad q) {
		Direction d = q.direction();
		TextureAtlasSprite sp = q.materialInfo().sprite();
		float[][] p = new float[4][];
		float[][] uv = new float[4][];
		float su = sp.getU1() - sp.getU0(), sv = sp.getV1() - sp.getV0();
		for (int i = 0; i < 4; i++) {
			Vector3fc v = q.position(i);
			p[i] = onSide(d, v.x(), v.y(), v.z());
			long packed = q.packedUV(i);
			uv[i] = new float[] {(UVPair.unpackU(packed) - sp.getU0()) / su, (UVPair.unpackV(packed) - sp.getV0()) / sv};
		}
		// (only faces that lie flat on the side)
		for (int i = 1; i < 4; i++) {
			if (Math.abs(p[i][2] - p[0][2]) > 1e-4f) {
				return null;
			}
		}
		float a0 = Float.MAX_VALUE, b0 = Float.MAX_VALUE, a1 = -Float.MAX_VALUE, b1 = -Float.MAX_VALUE;
		for (float[] v : p) {
			a0 = Math.min(a0, v[0]);
			a1 = Math.max(a1, v[0]);
			b0 = Math.min(b0, v[1]);
			b1 = Math.max(b1, v[1]);
		}
		// the texture across the side: u = u0 + a * duu + b * dvu, v = v0 + a * duv + b * dvv, from three corners
		float[] m = solve(p[0], p[1], p[2], uv[0], uv[1], uv[2]);
		if (m == null) {
			m = solve(p[0], p[1], p[3], uv[0], uv[1], uv[3]);
		}
		if (m == null) {
			return null;
		}
		var info = q.materialInfo();
		boolean translucent = info.layer() == ChunkSectionLayer.TRANSLUCENT;
		boolean cutout = info.layer() == ChunkSectionLayer.CUTOUT;
		int tint = 0, tintColor = 0;
		if (info.isTinted()) {
			if (state.is(Blocks.WATER) || state.is(Blocks.BUBBLE_COLUMN)) {
				tint = 4;
			} else if (state.is(Blocks.SPRUCE_LEAVES)) {
				tint = 5;
				tintColor = 0x619961;
			} else if (state.is(Blocks.BIRCH_LEAVES)) {
				tint = 5;
				tintColor = 0x80A755;
			} else if (state.is(Blocks.LEAF_LITTER)) {
				tint = 3;
			} else if (state.is(BlockTags.LEAVES) || state.is(Blocks.VINE)) {
				tint = 2;
			} else {
				tint = 1;
			}
		}
		return new HorizonHost.AtlasFace(sprite(sp, cutout), new float[] {a0, b0, a1, b1}, p[0][2], m, tint, tintColor, translucent);
	}

	/** u0, v0, du-u, du-v, dv-u, dv-v from three corners (a, b) -> (u, v); null when they don't span the side. */
	private static float[] solve(float[] p0, float[] p1, float[] p2, float[] t0, float[] t1, float[] t2) {
		float a1 = p1[0] - p0[0], b1 = p1[1] - p0[1], a2 = p2[0] - p0[0], b2 = p2[1] - p0[1];
		float det = a1 * b2 - a2 * b1;
		if (Math.abs(det) < 1e-6f) {
			return null;
		}
		float u1 = t1[0] - t0[0], u2 = t2[0] - t0[0], v1 = t1[1] - t0[1], v2 = t2[1] - t0[1];
		float duu = (u1 * b2 - u2 * b1) / det, dvu = (a1 * u2 - a2 * u1) / det;
		float duv = (v1 * b2 - v2 * b1) / det, dvv = (a1 * v2 - a2 * v1) / det;
		float u0 = t0[0] - p0[0] * duu - p0[1] * dvu, v0 = t0[1] - p0[0] * duv - p0[1] * dvv;
		return new float[] {u0, v0, duu, duv, dvu, dvv};
	}

	static {
		OrbitalMod.LOGGER.debug("block sprites ready");
	}
}
