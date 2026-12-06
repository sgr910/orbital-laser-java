package dev.orbital.client;

import com.mojang.blaze3d.buffers.Std140Builder;
import com.mojang.blaze3d.pipeline.RenderTarget;
import com.mojang.blaze3d.pipeline.TextureTarget;
import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.renderpearl.api.GpuFormat;
import com.mojang.renderpearl.api.buffers.GpuBufferSlice;
import com.mojang.renderpearl.api.commands.CommandEncoder;
import com.mojang.renderpearl.api.commands.RenderPass;
import com.mojang.renderpearl.api.pipeline.BindGroupLayout;
import com.mojang.renderpearl.api.pipeline.ColorTargetState;
import com.mojang.renderpearl.api.pipeline.RenderPipeline;
import com.mojang.renderpearl.api.pipeline.UniformType;
import com.mojang.renderpearl.api.textures.FilterMode;
import com.mojang.renderpearl.api.textures.GpuTexture;
import com.mojang.renderpearl.api.textures.GpuTextureView;
import dev.orbital.OrbitalMod;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.HashMap;
import java.util.HexFormat;
import java.util.Map;
import java.util.Optional;
import java.util.OptionalDouble;
import net.fabricmc.fabric.api.client.rendering.v1.level.LevelRenderContext;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.MappableRingBuffer;
import net.minecraft.client.renderer.RenderPipelines;
import net.minecraft.client.renderer.state.level.CameraRenderState;
import org.joml.Matrix4f;

/**
 * Horizon's render interface: the mod's post pass, drawn over the finished world every frame while it has one. The
 * original's WGSL passes were translated to GLSL ahead of time (tools/convert_passes.py); the mod hands over its WGSL as
 * ever, and the pass is found by the WGSL's SHA-1 (assets/orbital/passes.txt). The pass is given what Horizon gives it: the
 * world's picture and depth, the Frame uniform (camera, time, sun, sixteen numbers from the mod), the mod's words, and for a
 * few lasers the block textures.
 */
public final class PostPass {
	private static final String SCENE = "_group_0_binding_0_fs";
	private static final String DEPTH = "_group_0_binding_1_fs";
	private static final String FRAME = "Frame_block_0Fragment";
	private static final String DATA = "_group_0_binding_5_fs";
	private static final String BLOCKS = "_group_0_binding_8_fs";
	/** 4 mat4, 7 vec4, mod_params[4], camera_rest, previous_view, previous_projection, previous_camera_position. */
	private static final int FRAME_SIZE = 4 * 64 + 7 * 16 + 4 * 16 + 16 + 2 * 64 + 16;
	private static final int DATA_WIDTH = 4096;
	private static final long T0 = System.nanoTime();

	private static final Map<String, Pipe> PIPES = new HashMap<>();

	private static final class Pipe {
		final String name;
		boolean data, blocks, failed;
		RenderPipeline pipeline;

		Pipe(String name) {
			this.name = name;
		}
	}

	/** One player's pass (the server sends ours and those of the players near us): what their copy of the mod set. */
	private static final class Src {
		String pass = "";
		float[] params;
		int[] words = {0};
		boolean wordsDirty = true;
		GpuTexture dataTex;
		GpuTextureView dataView;
		int dataRows;
		int failures;
		// the strike's clock as drawn: the server sends it in whole ticks (params[3], in seconds), and between them it is
		// carried on here at the game's tick rate, never backwards and never more than two ticks past the last one sent
		float clockSent = Float.NaN;
		long sentAt;
		double shown;

		float partial(float[] params) {
			float c = params[3];
			long now = System.nanoTime();
			if (c != clockSent) {
				clockSent = c;
				sentAt = now;
			}
			Minecraft mc = Minecraft.getInstance();
			double rate = mc.level != null ? mc.level.tickRateManager().tickrate() / 20.0 : 1.0;
			if (mc.level != null && mc.level.tickRateManager().isFrozen()) {
				rate = 0;
			}
			double target = c + Math.min((now - sentAt) / 1e9 * rate, 0.1);
			if (target < shown - 1.0 || target > shown + 1.0) {
				shown = target;                     // a new strike, or one joined late: no easing across that
			} else if (target > shown) {
				shown = target;
			}
			return (float) ((shown - c) / 0.05);
		}

		void release() {
			if (dataView != null) {
				dataView.close();
				dataTex.close();
				dataView = null;
				dataTex = null;
			}
		}
	}

	private static final Map<String, Src> SOURCES = new java.util.LinkedHashMap<>();
	private static final java.util.List<MappableRingBuffer> RINGS = new java.util.ArrayList<>();

	// on the GPU
	private static TextureTarget scratch;
	private static long frames;
	private static final Matrix4f prevView = new Matrix4f(), prevProj = new Matrix4f();
	private static final double[] prevCam = new double[3];
	private static boolean havePrev;

	private PostPass() {}

	private static Src src(String id) {
		return SOURCES.computeIfAbsent(id, k -> new Src());
	}

	static void setPass(String id, String name) {
		Src s0 = src(id);
		if (!name.equals(s0.pass)) {
			s0.clockSent = Float.NaN;
			s0.shown = -1e9;
		}
		s0.pass = name;
		compileNow(name);
	}

	static void setParams(String id, float[] v) {
		src(id).params = v;
	}

	static void setData(String id, int[] w) {
		Src s = src(id);
		s.words = w.length == 0 ? new int[] {0} : w;
		s.wordsDirty = true;
	}

	static void clear(String id) {
		Src s = SOURCES.remove(id);
		if (s != null) {
			s.release();
		}
	}

	static void clearAll() {
		for (Src s : SOURCES.values()) {
			s.release();
		}
		SOURCES.clear();
	}

	// ---- drawing ----

	/** The projection the level was drawn with this frame, bob and tilt included (GameRendererMixin). */
	private static final Matrix4f levelProjection = new Matrix4f();
	private static boolean haveLevelProjection;

	public static void captureProjection(Matrix4f projection) {
		levelProjection.set(projection);
		haveLevelProjection = true;
	}

	private static java.lang.reflect.Method irisInUse;
	private static Object irisApi;
	private static boolean irisChecked;

	static boolean shaderPackActive() {
		if (!irisChecked) {
			irisChecked = true;
			try {
				Class<?> api = Class.forName("net.irisshaders.iris.api.v0.IrisApi");
				irisApi = api.getMethod("getInstance").invoke(null);
				irisInUse = api.getMethod("isShaderPackInUse");
			} catch (Throwable ignored) {
				irisInUse = null;
			}
		}
		if (irisInUse == null) {
			return false;
		}
		try {
			return (boolean) irisInUse.invoke(irisApi);
		} catch (Throwable e) {
			return false;
		}
	}

	/** At the end of the level's main rendering, every frame. */
	public static void render(LevelRenderContext ctx) {
		ClientBridge.frame();
		if (!shaderPackActive()) {
			run(ctx.gameRenderer().mainRenderTarget(), ctx.levelState().cameraRenderState);
		}
	}

	/** Right after the level (and a shader pack's own picture), before the hand: with a shader pack. */
	public static void renderLate(net.minecraft.client.renderer.GameRenderer gameRenderer, CameraRenderState cam) {
		if (shaderPackActive()) {
			run(gameRenderer.mainRenderTarget(), cam);
		}
	}

	private static void run(RenderTarget main, CameraRenderState cam) {
		frames++;
		int slot = 0;
		for (Src src : new java.util.ArrayList<>(SOURCES.values())) {
			if (src.pass.isEmpty() || src.params == null) {
				continue;
			}
			Pipe p = PIPES.computeIfAbsent(src.pass, Pipe::new);
			if (p.failed) {
				continue;
			}
			try {
				draw(main, cam, p, src, slot++);
				src.failures = 0;
			} catch (Throwable e) {
				if (String.valueOf(e.getMessage()).contains("did not compile")) {
					p.failed = true;
					OrbitalMod.LOGGER.error("[pass] the {} pass did not compile and is left off until the game restarts", p.name, e);
				} else if (src.failures++ == 0) {
					OrbitalMod.LOGGER.error("[pass] the {} pass failed to draw a frame", p.name, e);
				}
			}
		}
		remember(cam);
	}

	private static void remember(CameraRenderState cam) {
		if (cam == null || cam.viewRotationMatrix == null) {
			return;
		}
		prevView.set(cam.viewRotationMatrix);
		prevProj.set(haveLevelProjection ? levelProjection : cam.projectionMatrix);
		prevCam[0] = cam.pos.x;
		prevCam[1] = cam.pos.y;
		prevCam[2] = cam.pos.z;
		havePrev = true;
	}

	private static String resource(String name) {
		try (InputStream in = PostPass.class.getResourceAsStream("/assets/orbital/shaders/post/" + name + ".fsh")) {
			return in == null ? "" : new String(in.readAllBytes(), StandardCharsets.UTF_8);
		} catch (Exception e) {
			return "";
		}
	}

	private static Pipe pipeline(Pipe p) {
		if (p.pipeline != null) {
			return p;
		}
		String src = resource(p.name);
		p.data = src.contains(DATA);
		p.blocks = src.contains(BLOCKS);
		BindGroupLayout.Builder layout = BindGroupLayout.builder()
				.withUniform(SCENE, UniformType.COMBINED_IMAGE_SAMPLER)
				.withUniform(DEPTH, UniformType.COMBINED_IMAGE_SAMPLER)
				.withUniform(FRAME, UniformType.UNIFORM_BUFFER);
		if (p.data) {
			layout.withUniform(DATA, UniformType.COMBINED_IMAGE_SAMPLER);
		}
		if (p.blocks) {
			layout.withUniform(BLOCKS, UniformType.COMBINED_IMAGE_SAMPLER);
		}
		RenderPipeline pipe = RenderPipeline.builder(RenderPipelines.POST_PROCESSING_SNIPPET)
				.withVertexShader(OrbitalMod.id("post/strike"))
				.withFragmentShader(OrbitalMod.id("post/" + p.name))
				.withLocation(OrbitalMod.id("pipeline/" + p.name + "_post"))
				.withBindGroupLayout(layout.build())
				.withColorTargetState(ColorTargetState.DEFAULT)
				.build();
		long t = System.nanoTime();
		if (RenderSystem.getCompiledPipelineNullable(pipe) == null) {
			throw new IllegalStateException("the " + p.name + " pass did not compile (see the log above for the shader's errors)");
		}
		p.pipeline = pipe;
		OrbitalMod.LOGGER.info("[pass] the {} pass compiled in {} ms", p.name, (System.nanoTime() - t) / 1_000_000);
		return p;
	}

	private static void uploadData(Src s) {
		// (one texel more than the words, the last of the texture: the words' count, which the passes read as arrayLength)
		int rows = Math.max(1, (s.words.length + 1 + DATA_WIDTH - 1) / DATA_WIDTH);
		if (s.dataTex == null || rows != s.dataRows) {
			s.release();
			s.dataTex = RenderSystem.getDevice().createTexture("orbital mod data", GpuTexture.USAGE_COPY_DST | GpuTexture.USAGE_TEXTURE_BINDING,
					GpuFormat.RGBA8_UNORM, DATA_WIDTH, rows, 1, 1);
			s.dataView = RenderSystem.getDevice().createTextureView(s.dataTex);
			s.dataRows = rows;
		}
		// (a word's bytes, low first, in a texel's red, green, blue and alpha)
		ByteBuffer buf = ByteBuffer.allocateDirect(DATA_WIDTH * rows * 4).order(ByteOrder.LITTLE_ENDIAN);
		buf.asIntBuffer().put(s.words);
		buf.putInt((DATA_WIDTH * rows - 1) * 4, s.words.length);
		buf.clear();
		RenderSystem.getDevice().createCommandEncoder().writeToTexture(s.dataTex, buf, 0, 0, 0, 0, DATA_WIDTH, rows);
		s.wordsDirty = false;
	}

	/**
	 * The near and far planes the projection really has (the passes' linear_depth works depth back to distance with them):
	 * the distances at depth 1 (near: the depth is reversed) and depth 0 (far; a projection with no far plane gives a huge one).
	 */
	private static float[] nearFar(Matrix4f invProj) {
		org.joml.Vector4f a = invProj.transform(new org.joml.Vector4f(0, 0, 1, 1));
		org.joml.Vector4f b = invProj.transform(new org.joml.Vector4f(0, 0, 0, 1));
		float n = Math.abs(a.z / a.w);
		float f = Math.abs(b.w) < 1e-9f ? 1e9f : Math.abs(b.z / b.w);
		if (!(n > 0) || !Float.isFinite(n)) {
			n = 0.05f;
		}
		if (!(f > n) || !Float.isFinite(f)) {
			f = 1e9f;
		}
		if (!loggedNf) {
			loggedNf = true;
			OrbitalMod.LOGGER.info("[pass] the projection's near and far: {} and {}", n, f);
		}
		return new float[] {n, f};
	}

	private static boolean loggedNf;

	private static void draw(RenderTarget main, CameraRenderState cam, Pipe p, Src src, int slot) {
		Minecraft mc = Minecraft.getInstance();
		pipeline(p);
		if (p.data && (src.wordsDirty || src.dataView == null)) {
			uploadData(src);
		}
		float[] params = src.params;
		GpuTextureView blocks = p.blocks ? BlockAtlas.view() : null;
		if (p.blocks && blocks == null) {
			return;
		}
		while (RINGS.size() <= slot) {
			RINGS.add(new MappableRingBuffer(() -> "orbital frame", 130, FRAME_SIZE));
		}
		MappableRingBuffer ring = RINGS.get(slot);
		if (scratch == null || scratch.width != main.width || scratch.height != main.height) {
			if (scratch != null) {
				scratch.destroyBuffers();
			}
			scratch = new TextureTarget("orbital scene copy", main.width, main.height, GpuFormat.RGBA8_UNORM, null);
		}
		scratch.copyColorFrom(main);
		// (on a weaker card the pass can be drawn at a lower resolution and put back over the sharp picture: ClientSettings)
		float scale = ClientSettings.scale();
		int sw = Math.max(16, Math.round(main.width * scale)), sh = Math.max(16, Math.round(main.height * scale));
		boolean low = scale < 0.99f;
		if (low) {
			lowScene = target(lowScene, "orbital low scene", sw, sh);
			lowOut = target(lowOut, "orbital low pass", sw, sh);
			simple(blit(), lowScene, new String[] {"OrbSource"}, new GpuTextureView[] {scratch.getColorTextureView()});
		}

		Matrix4f proj = new Matrix4f(haveLevelProjection ? levelProjection : cam.projectionMatrix);
		Matrix4f view = new Matrix4f(cam.viewRotationMatrix);
		Matrix4f invView = new Matrix4f(view).invert();
		Matrix4f invProj = new Matrix4f(proj).invert();
		float fov = (float) (2.0 * Math.atan(1.0 / cam.projectionMatrix.m11()));
		float day = 0.25f;
		if (mc.level != null) {
			day = (mc.level.getDefaultClockTime() % 24000L) / 24000f;
		}
		float sunA = (float) (day * Math.PI * 2.0);
		float w = low ? sw : main.width, h = low ? sh : main.height;
		float partial = src.partial(src.params);
		float cx = (float) cam.pos.x, cy = (float) cam.pos.y, cz = (float) cam.pos.z;
		Matrix4f pv = havePrev ? prevView : view, pp = havePrev ? prevProj : proj;
		float[] nf = nearFar(invProj);

		try (GpuBufferSlice.MappedView mv = ring.currentBuffer().map(false, true)) {
			Std140Builder b = Std140Builder.intoBuffer(mv.data());
			b.putMat4f(view).putMat4f(proj).putMat4f(invView).putMat4f(invProj);
			b.putVec4(cx, cy, cz, 0f);                                                          // camera_position
			b.putVec4(w, h, 1f / w, 1f / h);                                                    // resolution
			b.putVec4((System.nanoTime() - T0) / 1e9f, frames, day, partial);                   // time
			b.putVec4((float) Math.cos(sunA), (float) Math.sin(sunA), 0f, sunA);               // sun
			b.putVec4(0.47f, 0.65f, 1.0f, 1f);                                                  // sky_color
			b.putVec4(0.75f, 0.82f, 0.95f, 1f);                                                 // fog_color
			b.putVec4(nf[0], nf[1], mc.options.getEffectiveRenderDistance() * 16f, fov);       // view_params
			for (int i = 0; i < 4; i++) {
				b.putVec4(params[i * 4], params[i * 4 + 1], params[i * 4 + 2], params[i * 4 + 3]);
			}
			b.putVec4((float) (cam.pos.x - cx), (float) (cam.pos.y - cy), (float) (cam.pos.z - cz), 0f); // camera_rest
			b.putMat4f(pv).putMat4f(pp);
			b.putVec4((float) (havePrev ? prevCam[0] : cam.pos.x), (float) (havePrev ? prevCam[1] : cam.pos.y),
					(float) (havePrev ? prevCam[2] : cam.pos.z), 0f);
		}

		CommandEncoder enc = RenderSystem.getDevice().createCommandEncoder();
		try (RenderPass rp = enc.createRenderPass(() -> "Orbital Laser pass", (low ? lowOut : main).getColorTextureView(), Optional.empty(), null,
				OptionalDouble.empty())) {
			rp.setPipeline(RenderSystem.getCompiledPipeline(p.pipeline));
			RenderSystem.bindDefaultUniforms(rp);
			rp.setUniform(FRAME, ring.currentBuffer());
			rp.setUniform(SCENE, (low ? lowScene : scratch).getColorTextureView(), RenderSystem.getSamplerCache().getClampToEdge(FilterMode.LINEAR));
			rp.setUniform(DEPTH, main.getDepthTextureView(), RenderSystem.getSamplerCache().getClampToEdge(FilterMode.NEAREST));
			if (p.data) {
				rp.setUniform(DATA, src.dataView, RenderSystem.getSamplerCache().getClampToEdge(FilterMode.NEAREST));
			}
			if (p.blocks) {
				rp.setUniform(BLOCKS, blocks, RenderSystem.getSamplerCache().getClampToEdge(FilterMode.NEAREST));
			}
			rp.draw(3, 1, 0, 0);
		}
		ring.rotate();
		if (low) {
			simple(join(), main, new String[] {"OrbFull", "OrbLowScene", "OrbLowOut"},
					new GpuTextureView[] {scratch.getColorTextureView(), lowScene.getColorTextureView(), lowOut.getColorTextureView()});
		}
	}

	// ---- drawing at a lower resolution ----

	private static TextureTarget lowScene, lowOut;
	private static RenderPipeline blitPipe, joinPipe;

	private static TextureTarget target(TextureTarget t, String name, int w, int h) {
		if (t != null && t.width == w && t.height == h) {
			return t;
		}
		if (t != null) {
			t.destroyBuffers();
		}
		return new TextureTarget(name, w, h, GpuFormat.RGBA8_UNORM, null);
	}

	private static RenderPipeline simplePipeline(String name, String... samplers) {
		BindGroupLayout.Builder layout = BindGroupLayout.builder();
		for (String sm : samplers) {
			layout.withUniform(sm, UniformType.COMBINED_IMAGE_SAMPLER);
		}
		return RenderPipeline.builder(RenderPipelines.POST_PROCESSING_SNIPPET)
				.withVertexShader(OrbitalMod.id("post/strike"))
				.withFragmentShader(OrbitalMod.id("post/" + name))
				.withLocation(OrbitalMod.id("pipeline/" + name))
				.withBindGroupLayout(layout.build())
				.withColorTargetState(ColorTargetState.DEFAULT)
				.build();
	}

	private static RenderPipeline blit() {
		if (blitPipe == null) {
			blitPipe = simplePipeline("orbital_blit", "OrbSource");
		}
		return blitPipe;
	}

	private static RenderPipeline join() {
		if (joinPipe == null) {
			joinPipe = simplePipeline("orbital_join", "OrbFull", "OrbLowScene", "OrbLowOut");
		}
		return joinPipe;
	}

	private static void simple(RenderPipeline pipe, RenderTarget into, String[] names, GpuTextureView[] views) {
		CommandEncoder enc = RenderSystem.getDevice().createCommandEncoder();
		try (RenderPass rp = enc.createRenderPass(() -> "Orbital Laser resize", into.getColorTextureView(), Optional.empty(), null,
				OptionalDouble.empty())) {
			rp.setPipeline(RenderSystem.getCompiledPipeline(pipe));
			RenderSystem.bindDefaultUniforms(rp);
			for (int i = 0; i < names.length; i++) {
				rp.setUniform(names[i], views[i], RenderSystem.getSamplerCache().getClampToEdge(FilterMode.LINEAR));
			}
			rp.draw(3, 1, 0, 0);
		}
	}

	// ---- compiling them all at the title screen (ClientSettings.precompile) ----

	private static java.util.List<String> pending;
	static int precompiled, precompileTotal;

	/** Every pass's name, from the index. */
	private static java.util.List<String> allNames() {
		java.util.Set<String> names = new java.util.TreeSet<>();
		try (InputStream in = PostPass.class.getResourceAsStream("/assets/orbital/passes.txt")) {
			for (String line : new String(in.readAllBytes(), StandardCharsets.UTF_8).split("\n")) {
				String[] q = line.trim().split(" ");
				if (q.length == 2) {
					names.add(q[1]);
				}
			}
		} catch (Exception e) {
			OrbitalMod.LOGGER.warn("could not read the pass index: {}", e.toString());
		}
		return new java.util.ArrayList<>(names);
	}

	/** One more pass compiled, each tick the title screen is up, as a shader pack's programs are while the game loads. */
	static void precompileStep() {
		if (!ClientSettings.precompile()) {
			return;
		}
		if (pending == null) {
			pending = allNames();
			precompileTotal = pending.size() + 2;
			precompiled = 0;
			OrbitalMod.LOGGER.info("[pass] compiling every laser's effect ahead ({} of them)", pending.size());
		}
		if (pending.isEmpty()) {
			if (precompiled < precompileTotal) {
				try {
					RenderSystem.getCompiledPipeline(blit());
					RenderSystem.getCompiledPipeline(join());
				} catch (Throwable e) {
					OrbitalMod.LOGGER.warn("[pass] the resize passes did not compile: {}", e.toString());
				}
				precompiled = precompileTotal;
				OrbitalMod.LOGGER.info("[pass] every laser's effect is compiled");
			}
			return;
		}
		compileNow(pending.remove(0));
		precompiled++;
	}

	/** Compiling ahead isn't finished. */
	static boolean precompiling() {
		return ClientSettings.precompile() && (pending == null || precompiled < precompileTotal);
	}

	/**
	 * A pass the server says is coming, compiled now rather than at its first frame: the original hands the game the loaded
	 * laser's pass while the wheel is still up, a few seconds into play, for this (its `warm`), so the hitch of building it
	 * falls on the pick and not on the strike.
	 */
	static void compileNow(String name) {
		if (name.isEmpty()) {
			return;
		}
		Pipe p = PIPES.computeIfAbsent(name, Pipe::new);
		if (p.pipeline == null && !p.failed) {
			try {
				pipeline(p);
			} catch (Throwable e) {
				p.failed = true;
				OrbitalMod.LOGGER.error("[pass] the {} pass did not compile and is left off until the game restarts", name, e);
			}
		}
	}
}
