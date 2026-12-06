package dev.orbital.mixin;

import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.entity.item.FallingBlockEntity;
import net.minecraft.world.phys.Vec3;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/**
 * The strikes throw debris (falling blocks) far and fast. One flying into land that isn't loaded makes the server stop and
 * load (or generate) it there and then, for seconds a chunk: a falling block about to leave the loaded land is let go
 * instead, as Horizon's world lets it.
 */
@Mixin(FallingBlockEntity.class)
public abstract class FallingBlockEntityMixin {
	@Inject(method = "tick", at = @At("HEAD"), cancellable = true)
	private void orbital$stayInLoadedLand(CallbackInfo ci) {
		FallingBlockEntity self = (FallingBlockEntity) (Object) this;
		if (!(self.level() instanceof ServerLevel level)) {
			return;
		}
		Vec3 v = self.getDeltaMovement();
		double x = self.getX() + v.x * 2, z = self.getZ() + v.z * 2;
		var src = level.getChunkSource();
		if (src.getChunkNow((int) Math.floor(x) >> 4, (int) Math.floor(z) >> 4) == null
				|| src.getChunkNow((int) Math.floor(self.getX()) >> 4, (int) Math.floor(self.getZ()) >> 4) == null) {
			self.discard();
			ci.cancel();
		}
	}
}
