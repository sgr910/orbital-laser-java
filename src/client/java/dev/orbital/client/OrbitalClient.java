package dev.orbital.client;

import com.mojang.blaze3d.platform.InputConstants;
import dev.orbital.OrbitalMod;
import dev.orbital.net.Wire;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientLevelEvents;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keymapping.v1.KeyMappingHelper;
import net.fabricmc.fabric.api.client.networking.v1.ClientPlayConnectionEvents;
import net.fabricmc.fabric.api.client.networking.v1.ClientPlayNetworking;
import net.fabricmc.fabric.api.client.rendering.v1.hud.HudElementRegistry;
import net.fabricmc.fabric.api.client.rendering.v1.level.LevelRenderEvents;
import net.minecraft.client.DeltaTracker;
import net.minecraft.client.KeyMapping;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;

/**
 * The client's part: the original Orbital Laser runs on the server (dev.orbital.server), one copy for each player; this
 * side sends it what the player does and draws what it asks for (ClientBridge), with the strikes' passes (PostPass).
 */
public class OrbitalClient implements ClientModInitializer {
	@Override
	public void onInitializeClient() {
		// (the original's own key: Horizon's input.register-key("wheel", ..., "key.keyboard.r"))
		ClientBridge.wheelKey = KeyMappingHelper.registerKeyMapping(new KeyMapping("key.orbital.wheel", InputConstants.KEY_R,
				KeyMapping.Category.register(OrbitalMod.id("orbital"))));
		ClientPlayNetworking.registerGlobalReceiver(Wire.ToClient.TYPE, (payload, ctx) -> {
			try {
				ClientBridge.receive(new Wire.In(payload.body()));
			} catch (RuntimeException e) {
				OrbitalMod.LOGGER.warn("a bad message from the server: {}", e.toString());
			}
		});
		ClientTickEvents.END_CLIENT_TICK.register(mc -> {
			if (AutoTest.on()) {
				AutoTest.tick(mc);
			}
			ClientBridge.tick(mc);
		});
		// compiling every laser's effect at the title screen, a pass a tick, with how far it has got (ClientSettings.precompile)
		net.fabricmc.fabric.api.client.screen.v1.ScreenEvents.AFTER_INIT.register((mc, screen, w, h) -> {
			if (screen instanceof net.minecraft.client.gui.screens.TitleScreen) {
				net.fabricmc.fabric.api.client.screen.v1.ScreenEvents.afterTick(screen).register(sc -> PostPass.precompileStep());
				net.fabricmc.fabric.api.client.screen.v1.ScreenEvents.afterExtract(screen).register((sc, g, mx, my, pt) -> {
					if (PostPass.precompiling()) {
						String t = "Orbital Laser: compiling the lasers' effects " + PostPass.precompiled + "/" + Math.max(1, PostPass.precompileTotal);
						g.text(mc.font, t, 4, 4, 0xFFFFFF55, true);
					}
				});
			}
		});
		// (this computer's own setting: how sharp the strikes' effects are drawn)
		net.fabricmc.fabric.api.client.command.v2.ClientCommandRegistrationCallback.EVENT.register((dispatcher, ctx) -> dispatcher.register(
				net.fabricmc.fabric.api.client.command.v2.ClientCommands.literal("orbitalfx")
						.executes(c -> {
							c.getSource().sendFeedback(net.minecraft.network.chat.Component.literal("Effect resolution: " + ClientSettings.resolution()
									+ " (now " + Math.round(ClientSettings.scale() * 100) + "%), precompile " + (ClientSettings.precompile() ? "on" : "off")
									+ ". /orbitalfx resolution auto|100|50|25, /orbitalfx precompile on|off"));
							return 1;
						})
						.then(net.fabricmc.fabric.api.client.command.v2.ClientCommands.literal("precompile")
								.then(net.fabricmc.fabric.api.client.command.v2.ClientCommands.literal("on").executes(c -> {
									ClientSettings.setPrecompile(true);
									c.getSource().sendFeedback(net.minecraft.network.chat.Component.literal("Every laser's effect will be compiled at the title screen"));
									return 1;
								}))
								.then(net.fabricmc.fabric.api.client.command.v2.ClientCommands.literal("off").executes(c -> {
									ClientSettings.setPrecompile(false);
									c.getSource().sendFeedback(net.minecraft.network.chat.Component.literal("Each laser's effect will be compiled when it is picked"));
									return 1;
								})))
						.then(net.fabricmc.fabric.api.client.command.v2.ClientCommands.literal("resolution")
								.then(net.fabricmc.fabric.api.client.command.v2.ClientCommands.argument("value", com.mojang.brigadier.arguments.StringArgumentType.word())
										.suggests((c, b) -> {
											for (String v : new String[] {"auto", "100", "50", "25"}) {
												b.suggest(v);
											}
											return b.buildFuture();
										})
										.executes(c -> {
											String v = com.mojang.brigadier.arguments.StringArgumentType.getString(c, "value");
											if (!ClientSettings.set(v, true)) {
												c.getSource().sendError(net.minecraft.network.chat.Component.literal("auto, 100, 50 or 25"));
												return 0;
											}
											c.getSource().sendFeedback(net.minecraft.network.chat.Component.literal("Effect resolution: " + v
													+ " (now " + Math.round(ClientSettings.scale() * 100) + "%)"));
											return 1;
										})))));
		ClientTickEvents.END_CLIENT_TICK.register(ClientFx::tick);
		LevelRenderEvents.END_MAIN.register(PostPass::render);
		HudElementRegistry.addFirst(OrbitalMod.id("fx"), ClientFx::render);
		HudElementRegistry.addLast(OrbitalMod.id("panel"), OrbitalClient::panel);
		ClientPlayConnectionEvents.DISCONNECT.register((handler, mc) -> ClientBridge.left());
		ClientLevelEvents.AFTER_CLIENT_LEVEL_CHANGE.register((mc, level) -> {
			if (level == null) {
				ClientBridge.left();
			}
		});
	}

	/** Horizon's hud panel: the mod's lines in a corner of the screen. */
	private static void panel(GuiGraphicsExtractor g, DeltaTracker dt) {
		if (ClientBridge.hudCorner < 0 || ClientBridge.hudLines.isEmpty()) {
			return;
		}
		Minecraft mc = Minecraft.getInstance();
		var font = mc.font;
		int w = g.guiWidth(), h = g.guiHeight();
		int lineH = font.lineHeight + 1;
		var lines = ClientBridge.hudLines;
		boolean right = ClientBridge.hudCorner == 1 || ClientBridge.hudCorner == 3, bottom = ClientBridge.hudCorner >= 2;
		int y = bottom ? h - 4 - lineH * lines.size() : 4;
		for (var line : lines) {
			String text = line.text().length() > 256 ? line.text().substring(0, 256) : line.text();
			int x = right ? w - 4 - font.width(text) : 4;
			g.text(font, text, x, y, 0xFF000000 | (line.color() & 0xFFFFFF), true);
			y += lineH;
		}
	}
}
