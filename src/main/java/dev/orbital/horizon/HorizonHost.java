package dev.orbital.horizon;

import java.util.List;

/**
 * What a Horizon mod asks of the game (Horizon's horizon:mods@0.1.0 interfaces, wit/horizon.wit in Stink-O/horizon), in
 * plain Java. {@link HorizonMod} runs the original Orbital Laser, compiled to WebAssembly, and turns its calls into these.
 */
public interface HorizonHost {
	// ---- types ----
	record Player(double x, double y, double z, float yaw, float pitch, float health, int food, String dimension) {}
	record Clock(long gameTime, long dayTime) {}
	record HudLine(String text, int color) {}
	record HeldItem(String id, int count, int slot, String customName, String customData) {}

	sealed interface Event permits UseStart, UseStop, KeyDown, KeyUp, ScreenClick, ScreenClosed {}
	record UseStart(HeldItem item, int ticks) implements Event {}
	record UseStop(HeldItem item, int ticks) implements Event {}
	record KeyDown(String name) implements Event {}
	record KeyUp(String name) implements Event {}
	record ScreenClick(float x, float y, int button) implements Event {}
	record ScreenClosed() implements Event {}

	/** Typed on the mod's screen: text (key == false) or a key name such as key.keyboard.backspace (key == true). */
	record Typed(boolean key, String value) {}

	sealed interface Draw permits Fill, Quad, Sprite, Item, Text {}
	record Fill(float x, float y, float w, float h, int argb) implements Draw {}
	record Quad(float[] xy, int argb) implements Draw {}
	record Sprite(String name, float x, float y, float w, float h, int argb) implements Draw {}
	record Item(String id, String model, float x, float y, float scale) implements Draw {}
	record Text(String text, float x, float y, int rgb, boolean centred) implements Draw {}

	record Hit(int blockX, int blockY, int blockZ, double x, double y, double z, String block) {}

	/** heightmap: 0 world-surface, 1 motion-blocking, 2 motion-blocking-no-leaves, 3 ocean-floor; -1 for none. */
	record BlockRun(int x, int z, int y, int height, int surface, int block, int only) {}
	record BlockEdit(List<String> palette, List<String> filters, BlockRun[] runs) {}
	/** heights[i] is Integer.MIN_VALUE where the column is not loaded. */
	record SurfaceHeights(int tag, int[] heights) {}
	/** bases[i] Integer.MIN_VALUE where not loaded; blocks are palette indices (u16). */
	record ColumnBlocks(int tag, List<String> palette, int[] bases, short[] blocks, int[] tints) {}

	int NONE = Integer.MIN_VALUE;

	// ---- log ----
	void log(int level, String message);

	// ---- game ----
	Player player();
	Clock clock();
	boolean playerFlying();

	// ---- chat, hud ----
	void chat(String text);
	void hudPanel(int corner, List<HudLine> lines);
	void hudClear();

	// ---- storage ----
	byte[] storageGet(String key);
	/** null when it went in, else the error. */
	String storageSet(String key, byte[] value);
	void storageDelete(String key);

	// ---- input ----
	void claimItems(List<String> ids);
	void registerKey(String name, String label, String key);
	HeldItem held();
	List<Event> poll();
	List<Typed> pollTyped();

	// ---- ui ----
	void uiShow(List<Draw> draws);
	void uiClose();
	/** {x, y}, or null while the screen is closed. */
	float[] uiCursor();

	// ---- atlas ----
	long resourcesVersion();
	/** For each name its faces, or null: see {@link AtlasFaces}. */
	List<AtlasFaces> blockSprites(List<String> names);

	record AtlasSprite(int array, int layer, boolean animated, boolean cutout) {}
	/** tint: 0 none, 1 grass, 2 foliage, 3 dry foliage, 4 water, 5 fixed (tintColor). */
	record AtlasFace(AtlasSprite sprite, float[] rect, float inset, float[] uv, int tint, int tintColor, boolean translucent) {}
	record AtlasFaces(List<List<AtlasFace>> sides, AtlasSprite particle, boolean cube) {}

	// ---- render ----
	void setPost(String wgsl);
	void setParams(float[] params);
	void clearPost();
	void setData(int[] words);
	void setWarp(String wgsl);
	void warpOn(boolean on, double x, double y, double z, int copies, float radius);
	void holdWorld(boolean on);
	void holdWorldWithin(double[] xzr);
	void setHandTint(float r, float g, float b);
	void shake(float strength, float seconds);

	// ---- world ----
	Hit raycast(float distance);
	void runCommands(List<String> commands);
	/** at == null: following the player. */
	void playSound(String event, double[] at, float volume, float pitch);
	/** speed NaN: vanilla's. */
	void setFlyingSpeed(float speed);
	void pushPlayer(float x, float y, float z);
	boolean carryPlayer(float x, float y, float z, float turn);
	void editBlocks(BlockEdit edit);
	void surfaceHeight(int tag, int[] xz, int heightmap);
	List<SurfaceHeights> pollSurfaceHeights();
	void readColumns(int tag, int[] xz, int heightmap, int below, int above);
	List<ColumnBlocks> pollColumns();
}
