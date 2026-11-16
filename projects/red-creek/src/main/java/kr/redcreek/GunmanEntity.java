package kr.redcreek;

import java.util.EnumSet;
import java.util.UUID;
import net.minecraft.entity.EntityType;
import net.minecraft.entity.EquipmentSlot;
import net.minecraft.entity.LivingEntity;
import net.minecraft.entity.ai.goal.Goal;
import net.minecraft.entity.ai.goal.LookAroundGoal;
import net.minecraft.entity.ai.goal.LookAtEntityGoal;
import net.minecraft.entity.ai.goal.SwimGoal;
import net.minecraft.entity.damage.DamageSource;
import net.minecraft.entity.mob.PillagerEntity;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NbtCompound;
import net.minecraft.particle.ParticleTypes;
import net.minecraft.server.network.ServerPlayerEntity;
import net.minecraft.server.world.ServerWorld;
import net.minecraft.util.math.Vec3d;
import net.minecraft.world.World;

/** Uses the vanilla pillager body, with a dedicated firearm/navigation AI. */
public final class GunmanEntity extends PillagerEntity {
    UUID owner, contract;
    boolean deputy;
    private int idleTicks;
    public GunmanEntity(EntityType<? extends PillagerEntity> type, World world) {
        super(type, world);
        setPersistent();
        setAbleToJoinRaid(false);
        setEquipmentDropChance(EquipmentSlot.MAINHAND, 0);
        equipStack(EquipmentSlot.MAINHAND, new ItemStack(RedCreek.REVOLVER));
    }
    @Override protected void initGoals() {
        goalSelector.add(0, new SwimGoal(this));
        goalSelector.add(1, new GunGoal());
        goalSelector.add(5, new LookAtEntityGoal(this, PlayerEntity.class, 12));
        goalSelector.add(6, new LookAroundGoal(this));
    }
    @Override public void tick() {
        if (!(getWorld() instanceof ServerWorld world) || owner == null) { super.tick(); return; }
        FrontierRules.Hunter h = FrontierState.get(world.getServer()).hunter(owner);
        if ((deputy && h.wanted == 0) || (!deputy && (contract == null || !contract.equals(h.contract)))) {
            discard(); return;
        }
        ServerPlayerEntity p = world.getServer().getPlayerManager().getPlayer(owner);
        if (p != null && FrontierService.active(p) && p.getWorld() == world && p.isAlive()
                && !p.isCreative() && !p.isSpectator() && squaredDistanceTo(p) < 80 * 80) {
            setTarget(p); idleTicks = 0;
        } else {
            setTarget(null); getNavigation().stop(); idleTicks++;
            if (deputy && idleTicks > 200) discard();
        }
        if (!isRemoved()) super.tick();
    }
    @Override public void onDeath(DamageSource source) {
        if (!getWorld().isClient && owner != null && !deputy) FrontierService.targetDied(this);
        super.onDeath(source);
    }
    @Override public void writeCustomDataToNbt(NbtCompound n) {
        super.writeCustomDataToNbt(n);
        if (owner != null) n.putUuid("RcOwner", owner);
        if (contract != null) n.putUuid("RcContract", contract);
        n.putBoolean("RcDeputy", deputy);
    }
    @Override public void readCustomDataFromNbt(NbtCompound n) {
        super.readCustomDataFromNbt(n);
        owner = n.containsUuid("RcOwner") ? n.getUuid("RcOwner") : null;
        contract = n.containsUuid("RcContract") ? n.getUuid("RcContract") : null;
        deputy = n.getBoolean("RcDeputy");
    }
    private final class GunGoal extends Goal {
        private int cooldown = 30, rounds = 6;
        GunGoal() { setControls(EnumSet.of(Control.MOVE, Control.LOOK)); }
        @Override public boolean canStart() { return getTarget() != null && getTarget().isAlive(); }
        @Override public boolean shouldRunEveryTick() { return true; }
        @Override public void stop() { getNavigation().stop(); cooldown = 30; }
        @Override public void tick() {
            LivingEntity target = getTarget();
            if (target == null) return;
            getLookControl().lookAt(target, 30, 30);
            boolean visible = canSee(target);
            if (squaredDistanceTo(target) > 15 * 15 || !visible) getNavigation().startMovingTo(target, 1.0);
            else getNavigation().stop();
            if (cooldown > 0) cooldown--;
            if (!visible || squaredDistanceTo(target) > 32 * 32) return;
            ServerWorld world = (ServerWorld) getWorld();
            if (cooldown == 8) world.spawnParticles(ParticleTypes.ANGRY_VILLAGER, getX(), getEyeY() + .4, getZ(), 1, 0, 0, 0, 0);
            if (cooldown > 0) return;
            Vec3d direction = target.getPos().add(0,target.getHeight() * .65,0).subtract(getEyePos()).normalize()
                .add(random.nextGaussian() * .025, random.nextGaussian() * .025, random.nextGaussian() * .025).normalize();
            RevolverItem.shoot(world, GunmanEntity.this, getEyePos(), direction, 32, 3f, false);
            cooldown = --rounds == 0 ? 70 : 38;
            if (rounds == 0) rounds = 6;
        }
    }
}
