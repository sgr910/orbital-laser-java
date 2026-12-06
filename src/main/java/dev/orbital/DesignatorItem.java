package dev.orbital;

import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.context.UseOnContext;
import net.minecraft.world.level.Level;

/**
 * The Orbital Laser Designator. The original mod claims its use (Horizon's input.claim-items): holding right-click with it is
 * read on the client and handed to the mod as use-start and use-stop, so the item itself does nothing with the click.
 */
public class DesignatorItem extends Item {
	public DesignatorItem(Item.Properties properties) {
		super(properties);
	}

	@Override
	public InteractionResult use(Level level, Player player, InteractionHand hand) {
		return InteractionResult.FAIL;
	}

	@Override
	public InteractionResult useOn(UseOnContext context) {
		return InteractionResult.FAIL;
	}
}
