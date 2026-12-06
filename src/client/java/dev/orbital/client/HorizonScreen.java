package dev.orbital.client;

import dev.orbital.client.mixin.GuiGraphicsAccessor;
import dev.orbital.horizon.HorizonHost;
import dev.orbital.net.Wire;
import java.util.List;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.navigation.ScreenRectangle;
import net.minecraft.client.gui.render.TextureSetup;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.input.CharacterEvent;
import net.minecraft.client.input.KeyEvent;
import net.minecraft.client.input.MouseButtonEvent;
import net.minecraft.client.renderer.RenderPipelines;
import net.minecraft.client.renderer.state.gui.GuiElementRenderState;
import net.minecraft.core.component.DataComponents;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import org.joml.Matrix3x2f;
import org.joml.Matrix3x2fc;

/**
 * Horizon's ui interface: the one screen the mod owns (the laser wheel). The mod hands over what to draw, in GUI pixels from
 * the screen's centre; clicks, Escape and typing go back to it as input events. It doesn't pause the game.
 */
public final class HorizonScreen extends Screen {
	List<HorizonHost.Draw> draws = List.of();
	private boolean closedByMod;

	HorizonScreen() {
		super(Component.literal("Orbital Laser"));
	}

	@Override
	public boolean isPauseScreen() {
		return false;
	}

	void closeByMod() {
		closedByMod = true;
		Minecraft.getInstance().gui.setScreen(null);
	}

	@Override
	public void removed() {
		ClientBridge.screenGone(this, closedByMod);
	}

	float[] cursor(double mx, double my) {
		return new float[] {(float) (mx - width / 2.0), (float) (my - height / 2.0)};
	}

	@Override
	public boolean mouseClicked(MouseButtonEvent e, boolean doubleClick) {
		float[] c = cursor(e.x(), e.y());
		// (Minecraft 26.3 numbers the buttons from 1, left 1, middle 2, right 3; Horizon's clicks from 0: left 0, right 1,
		// middle 2)
		int b = switch (e.button()) {
			case com.mojang.blaze3d.platform.InputConstants.MOUSE_BUTTON_LEFT -> 0;
			case com.mojang.blaze3d.platform.InputConstants.MOUSE_BUTTON_RIGHT -> 1;
			case com.mojang.blaze3d.platform.InputConstants.MOUSE_BUTTON_MIDDLE -> 2;
			default -> -1;
		};
		if (b >= 0) {
			ClientBridge.send(new Wire.Out(Wire.C_CLICK).f(c[0]).f(c[1]).i(b));
		}
		return true;
	}

	@Override
	public boolean keyPressed(KeyEvent e) {
		if (e.key() == com.mojang.blaze3d.platform.InputConstants.KEY_ESCAPE) {
			onClose();
			return true;
		}
		String name = keyName(e.key());
		if (name != null) {
			ClientBridge.send(new Wire.Out(Wire.C_TYPED).bool(true).s(name));
		}
		return true;
	}

	@Override
	public boolean charTyped(CharacterEvent e) {
		String s = e.codepointAsString();
		if (!s.isEmpty() && e.codepoint() >= 32) {
			ClientBridge.send(new Wire.Out(Wire.C_TYPED).bool(false).s(s));
		}
		return true;
	}

	@Override
	public void extractBackground(GuiGraphicsExtractor g, int mouseX, int mouseY, float partialTick) {
		// (no darkening or blur: the wheel is drawn over the world as it is)
	}

	@Override
	public void extractRenderState(GuiGraphicsExtractor g, int mouseX, int mouseY, float partialTick) {
		float cx = width / 2f, cy = height / 2f;
		var pose = g.pose();
		for (HorizonHost.Draw d : draws) {
			switch (d) {
				case HorizonHost.Fill f -> {
					pose.pushMatrix();
					pose.translate(cx + f.x(), cy + f.y());
					// (fractional rectangles: scaled from a unit square so a half pixel stays a half pixel)
					pose.scale(f.w() / 64f, f.h() / 64f);
					g.fill(0, 0, 64, 64, f.argb());
					pose.popMatrix();
				}
				case HorizonHost.Quad q -> {
					if (q.xy().length >= 8) {
						float[] p = new float[8];
						for (int i = 0; i < 4; i++) {
							p[i * 2] = cx + q.xy()[i * 2];
							p[i * 2 + 1] = cy + q.xy()[i * 2 + 1];
						}
						// (the GUI culls shapes wound the other way: the corners as a rectangle has them, else reversed)
						float area = 0;
						for (int i = 0; i < 4; i++) {
							int j = (i + 1) % 4;
							area += p[i * 2] * p[j * 2 + 1] - p[j * 2] * p[i * 2 + 1];
						}
						if (area > 0) {
							float[] r = new float[8];
							for (int i = 0; i < 4; i++) {
								r[i * 2] = p[(3 - i) * 2];
								r[i * 2 + 1] = p[(3 - i) * 2 + 1];
							}
							p = r;
						}
						((GuiGraphicsAccessor) g).orbital$renderState().addGuiElement(new QuadState(new Matrix3x2f(pose), p, q.argb()));
					}
				}
				case HorizonHost.Sprite s -> {
					Identifier id = Identifier.tryParse(s.name().replaceFirst("^gui/sprites/", "").replaceFirst("\\.png$", ""));
					if (id != null) {
						g.blitSprite(RenderPipelines.GUI_TEXTURED, id, Math.round(cx + s.x()), Math.round(cy + s.y()),
								Math.round(s.w()), Math.round(s.h()), s.argb());
					}
				}
				case HorizonHost.Item it -> {
					ItemStack stack = stack(it.id(), it.model());
					pose.pushMatrix();
					pose.translate(cx + it.x(), cy + it.y());
					pose.scale(it.scale(), it.scale());
					g.item(stack, 0, 0);
					pose.popMatrix();
				}
				case HorizonHost.Text t -> {
					int color = 0xFF000000 | (t.rgb() & 0xFFFFFF);
					int w = font.width(t.text());
					float x = cx + t.x() - (t.centred() ? w / 2f : 0f);
					pose.pushMatrix();
					pose.translate(x - Math.round(x), cy + t.y() - Math.round(cy + t.y()));
					g.text(font, t.text(), Math.round(x), Math.round(cy + t.y()), color, true);
					pose.popMatrix();
				}
			}
		}
	}

	static String keyName(int key) {
		try {
			return com.mojang.blaze3d.platform.InputConstants.Type.KEYBOARD.getOrCreate(key).getName();
		} catch (Exception e) {
			return null;
		}
	}

	private static ItemStack stack(String id, String model) {
		Identifier iid = Identifier.tryParse(id);
		var item = iid == null ? Items.PAPER : BuiltInRegistries.ITEM.getValue(iid);
		ItemStack s = new ItemStack(item);
		if (model != null && !model.isEmpty()) {
			Identifier m = Identifier.tryParse(model);
			if (m != null) {
				s.set(DataComponents.ITEM_MODEL, m);
			}
		}
		return s;
	}

	/** A four-cornered shape, filled with one colour (the wheel's segments and arrows). */
	private record QuadState(Matrix3x2fc pose, float[] p, int argb) implements GuiElementRenderState {
		@Override
		public void buildVertices(com.mojang.blaze3d.vertex.VertexConsumer vc) {
			for (int i = 0; i < 4; i++) {
				vc.addVertexWith2DPose(pose, p[i * 2], p[i * 2 + 1]).setColor(argb);
			}
		}

		@Override
		public com.mojang.renderpearl.api.pipeline.RenderPipeline pipeline() {
			return RenderPipelines.GUI;
		}

		@Override
		public TextureSetup textureSetup() {
			return TextureSetup.noTexture();
		}

		@Override
		public ScreenRectangle scissorArea() {
			return null;
		}

		@Override
		public ScreenRectangle bounds() {
			float x0 = Float.MAX_VALUE, y0 = Float.MAX_VALUE, x1 = -Float.MAX_VALUE, y1 = -Float.MAX_VALUE;
			for (int i = 0; i < 4; i++) {
				x0 = Math.min(x0, p[i * 2]);
				x1 = Math.max(x1, p[i * 2]);
				y0 = Math.min(y0, p[i * 2 + 1]);
				y1 = Math.max(y1, p[i * 2 + 1]);
			}
			return new ScreenRectangle((int) Math.floor(x0), (int) Math.floor(y0), (int) Math.ceil(x1 - x0) + 1, (int) Math.ceil(y1 - y0) + 1)
					.transformMaxBounds(pose);
		}
	}
}
