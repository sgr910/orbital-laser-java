package dev.orbital;

import net.fabricmc.api.ModInitializer;
import net.minecraft.core.Registry;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.core.registries.Registries;
import net.minecraft.resources.Identifier;
import net.minecraft.resources.ResourceKey;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.Rarity;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Orbital Laser on Minecraft Java Edition: the original mod (Stink-O's Orbital Laser, written for Horizon in Rust) runs here
 * unchanged, compiled to WebAssembly, and this mod plays the part of Horizon for it (see dev.orbital.client.FabricHost).
 * What lives here is what the game needs on both sides: the Designator item and the mod's sounds.
 */
public class OrbitalMod implements ModInitializer {
	public static final String ID = "orbital";
	public static final Logger LOGGER = LoggerFactory.getLogger("Orbital Laser");
	public static Item DESIGNATOR;

	public static Identifier id(String path) {
		return Identifier.fromNamespaceAndPath(ID, path);
	}

	@Override
	public void onInitialize() {
		ResourceKey<Item> key = ResourceKey.create(Registries.ITEM, id("laser_designator"));
		DESIGNATOR = Registry.register(BuiltInRegistries.ITEM, key,
				new DesignatorItem(new Item.Properties().stacksTo(1).rarity(Rarity.EPIC).setId(key)));
		OrbitalSounds.register();
		dev.orbital.world.WorldOps.init();
		dev.orbital.server.OrbitalServer.register();
	}
}
