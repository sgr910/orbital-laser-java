package dev.orbital.client;

import com.mojang.blaze3d.platform.NativeImage;
import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.renderpearl.api.GpuFormat;
import com.mojang.renderpearl.api.textures.GpuTexture;
import com.mojang.renderpearl.api.textures.GpuTextureView;
import dev.orbital.client.mixin.SpriteContentsAccessor;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.HashMap;
import java.util.Map;
import net.minecraft.client.renderer.texture.TextureAtlasSprite;

/**
 * The block textures the passes of a few lasers draw blocks with (Horizon's atlas interface: its block sprite arrays). The
 * game's OpenGL backend has no texture arrays, so the passes read one atlas of 64 x 64 tiles of 16 x 16 instead, layer n
 * the tile n (tools/convert_passes.py rewrites their reads to match). A tile is filled the first time block-sprites names
 * a block that uses its texture.
 */
public final class BlockAtlas {
	public static final int TILES = 64, TILE = 16, SIZE = TILES * TILE;
	private static GpuTexture texture;
	private static GpuTextureView view;
	private static final ByteBuffer pixels = ByteBuffer.allocateDirect(SIZE * SIZE * 4).order(ByteOrder.nativeOrder());
	private static final Map<TextureAtlasSprite, Integer> tiles = new HashMap<>();
	private static boolean dirty = true;

	private BlockAtlas() {}

	/** Everything forgotten: the resource packs changed. */
	static void reset() {
		tiles.clear();
		dirty = true;
	}

	/** The sprite's tile, its pixels copied in the first time (-1 when the atlas is full). */
	static int tile(TextureAtlasSprite sprite) {
		Integer t = tiles.get(sprite);
		if (t != null) {
			return t;
		}
		if (tiles.size() >= TILES * TILES) {
			return -1;
		}
		int n = tiles.size();
		tiles.put(sprite, n);
		NativeImage img = null;
		try {
			img = ((SpriteContentsAccessor) sprite.contents()).orbital$image();
		} catch (Throwable ignored) {
		}
		int w = sprite.contents().width(), h = sprite.contents().height();
		int ox = (n % TILES) * TILE, oy = (n / TILES) * TILE;
		for (int y = 0; y < TILE; y++) {
			for (int x = 0; x < TILE; x++) {
				int argb = 0xFFFF00FF;
				if (img != null) {
					argb = img.getPixel(x * w / TILE, y * h / TILE);
				}
				int i = ((oy + y) * SIZE + ox + x) * 4;
				pixels.put(i, (byte) (argb >> 16));
				pixels.put(i + 1, (byte) (argb >> 8));
				pixels.put(i + 2, (byte) argb);
				pixels.put(i + 3, (byte) (argb >>> 24));
			}
		}
		dirty = true;
		return n;
	}

	static GpuTextureView view() {
		if (view == null) {
			texture = RenderSystem.getDevice().createTexture("orbital block atlas", GpuTexture.USAGE_COPY_DST | GpuTexture.USAGE_TEXTURE_BINDING,
					GpuFormat.RGBA8_UNORM, SIZE, SIZE, 1, 1);
			view = RenderSystem.getDevice().createTextureView(texture);
			dirty = true;
		}
		if (dirty) {
			dirty = false;
			pixels.clear();
			RenderSystem.getDevice().createCommandEncoder().writeToTexture(texture, pixels, 0, 0, 0, 0, SIZE, SIZE);
		}
		return view;
	}
}
