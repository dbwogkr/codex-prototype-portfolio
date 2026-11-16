package kr.redcreek;

import java.util.List;
import net.minecraft.client.item.TooltipContext;
import net.minecraft.entity.Entity;
import net.minecraft.entity.LivingEntity;
import net.minecraft.entity.damage.DamageSource;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.entity.projectile.ProjectileUtil;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NbtCompound;
import net.minecraft.particle.ParticleTypes;
import net.minecraft.registry.RegistryKey;
import net.minecraft.registry.RegistryKeys;
import net.minecraft.server.network.ServerPlayerEntity;
import net.minecraft.server.world.ServerWorld;
import net.minecraft.sound.SoundCategory;
import net.minecraft.sound.SoundEvents;
import net.minecraft.text.Text;
import net.minecraft.util.Hand;
import net.minecraft.util.Identifier;
import net.minecraft.util.TypedActionResult;
import net.minecraft.util.hit.EntityHitResult;
import net.minecraft.util.hit.HitResult;
import net.minecraft.util.math.Vec3d;
import net.minecraft.world.RaycastContext;
import net.minecraft.world.World;

public final class RevolverItem extends Item {
    public RevolverItem() { super(new Item.Settings().maxCount(1)); }
    public static int loaded(ItemStack stack) { return Math.max(0, Math.min(6, stack.getOrCreateNbt().getInt("Rounds"))); }
    public static int reserve(PlayerEntity p) {
        int count = 0;
        for (int i = 0; i < p.getInventory().size(); i++) {
            ItemStack stack = p.getInventory().getStack(i);
            if (stack.isOf(RedCreek.CARTRIDGE)) count += stack.getCount();
        }
        return count;
    }
    @Override public TypedActionResult<ItemStack> use(World world, PlayerEntity user, Hand hand) {
        ItemStack stack = user.getStackInHand(hand);
        if (hand != Hand.MAIN_HAND) return TypedActionResult.pass(stack);
        if (world.isClient) return TypedActionResult.success(stack);
        ServerPlayerEntity p = (ServerPlayerEntity) user;
        if (!FrontierService.active(p)) {
            p.sendMessage(Text.literal("레드 크릭에 입장한 뒤 사용할 수 있습니다."), true);
            return TypedActionResult.fail(stack);
        }
        if (p.getItemCooldownManager().isCoolingDown(this)) return TypedActionResult.consume(stack);
        NbtCompound n = stack.getOrCreateNbt();
        if (n.getInt("Reload") > 0) return TypedActionResult.consume(stack);
        if (user.isSneaking() || loaded(stack) == 0) {
            if (loaded(stack) == 6) return TypedActionResult.consume(stack);
            if (reserve(p) == 0) {
                p.sendMessage(Text.literal("예비 탄약이 없습니다. 보안관에게 보급받으세요."), true);
                p.getItemCooldownManager().set(this, 10);
            } else {
                n.putInt("Reload", FrontierRules.RELOAD_TICKS);
                world.playSound(null, user.getBlockPos(), SoundEvents.BLOCK_IRON_TRAPDOOR_OPEN, SoundCategory.PLAYERS, .5f, 1.4f);
            }
            return TypedActionResult.consume(stack);
        }
        n.putInt("Rounds", loaded(stack) - 1);
        user.getItemCooldownManager().set(this, FrontierRules.SHOT_TICKS);
        Vec3d from = user.getEyePos(), direction = user.getRotationVec(1);
        shoot((ServerWorld) world, user, from, direction, 48, 7f, true);
        return TypedActionResult.success(stack);
    }
    @Override public void inventoryTick(ItemStack stack, World world, Entity entity, int slot, boolean selected) {
        if (world.isClient || !(entity instanceof ServerPlayerEntity p)) return;
        NbtCompound n = stack.getOrCreateNbt();
        int left = n.getInt("Reload");
        if (left <= 0) return;
        if (!selected || !FrontierService.active(p)) { n.putInt("Reload", 0); return; }
        n.putInt("Reload", --left);
        if (left != 0) return;
        int amount = FrontierRules.reloadAmount(loaded(stack), reserve(p)), needed = amount;
        for (int i = 0; i < p.getInventory().size() && needed > 0; i++) {
            ItemStack ammo = p.getInventory().getStack(i);
            if (!ammo.isOf(RedCreek.CARTRIDGE)) continue;
            int take = Math.min(needed, ammo.getCount()); ammo.decrement(take); needed -= take;
        }
        n.putInt("Rounds", loaded(stack) + amount);
        p.getInventory().markDirty();
        world.playSound(null, p.getBlockPos(), SoundEvents.BLOCK_IRON_TRAPDOOR_CLOSE, SoundCategory.PLAYERS, .6f, 1.2f);
    }
    /** Intersect blocks first, then entities only up to the first wall. */
    public static void shoot(ServerWorld world, LivingEntity shooter, Vec3d from, Vec3d direction,
                             double range, float damage, boolean playerShot) {
        Vec3d far = from.add(direction.multiply(range));
        HitResult wall = world.raycast(new RaycastContext(from, far, RaycastContext.ShapeType.COLLIDER,
            RaycastContext.FluidHandling.NONE, shooter));
        Vec3d end = wall.getPos();
        EntityHitResult hit = ProjectileUtil.raycast(shooter, from, end,
            shooter.getBoundingBox().stretch(direction.multiply(range)).expand(1),
            e -> e instanceof LivingEntity && e != shooter && e.isAlive() && !e.isSpectator(),
            from.squaredDistanceTo(end));
        if (hit != null) {
            end = hit.getPos();
            LivingEntity victim = (LivingEntity) hit.getEntity();
            DamageSource bullet = new DamageSource(world.getRegistryManager().get(RegistryKeys.DAMAGE_TYPE)
                .entryOf(RegistryKey.of(RegistryKeys.DAMAGE_TYPE, new Identifier("redcreek:bullet"))), shooter);
            if (playerShot && shooter instanceof ServerPlayerEntity player) {
                FrontierService.crime(player, victim);
                boolean head = end.y >= victim.getEyeY() - .15;
                boolean hurt = victim.damage(bullet, head ? 12f : damage);
                if (hurt) player.playSound(SoundEvents.ENTITY_ARROW_HIT_PLAYER, .35f, head ? 1.8f : 1.2f);
            } else if (victim instanceof PlayerEntity) {
                victim.damage(bullet, damage);
            }
        }
        world.playSound(null, shooter.getX(), shooter.getY(), shooter.getZ(), SoundEvents.ENTITY_GENERIC_EXPLODE,
            SoundCategory.HOSTILE, .55f, 1.65f);
        world.spawnParticles(ParticleTypes.SMOKE, from.x + direction.x * .6, from.y + direction.y * .6,
            from.z + direction.z * .6, 4, .03, .03, .03, .01);
        double length = from.distanceTo(end);
        for (double d = .7; d < length; d += 1.2) {
            Vec3d point = from.add(direction.multiply(d));
            world.spawnParticles(ParticleTypes.CRIT, point.x, point.y, point.z, 1, 0, 0, 0, 0);
        }
    }
    @Override public void appendTooltip(ItemStack stack, World world, List<Text> tooltip, TooltipContext context) {
        tooltip.add(Text.literal("우클릭: 발사 · 웅크리기+우클릭: 재장전"));
        tooltip.add(Text.literal("장전 " + loaded(stack) + "/6 · 재장전 2초 · 사거리 48블록"));
    }
}
