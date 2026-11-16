package kr.redcreek;

import net.fabricmc.api.ModInitializer;
import net.fabricmc.fabric.api.command.v2.CommandRegistrationCallback;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.event.player.AttackEntityCallback;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricEntityTypeBuilder;
import net.minecraft.entity.EntityDimensions;
import net.minecraft.entity.EntityType;
import net.minecraft.entity.SpawnGroup;
import net.minecraft.entity.attribute.EntityAttributes;
import net.minecraft.entity.mob.PillagerEntity;
import net.minecraft.item.Item;
import net.minecraft.registry.Registries;
import net.minecraft.registry.Registry;
import net.minecraft.server.network.ServerPlayerEntity;
import net.minecraft.util.ActionResult;
import net.minecraft.util.Identifier;

public final class RedCreek implements ModInitializer {
    public static final RevolverItem REVOLVER = new RevolverItem();
    public static final Item CARTRIDGE = new Item(new Item.Settings());
    public static final EntityType<GunmanEntity> GUNMAN = Registry.register(Registries.ENTITY_TYPE,
        new Identifier("redcreek", "gunman"), FabricEntityTypeBuilder.create(SpawnGroup.MONSTER, GunmanEntity::new)
            .dimensions(EntityDimensions.fixed(.6f, 1.95f)).trackRangeBlocks(80).build());
    @Override public void onInitialize() {
        Registry.register(Registries.CHUNK_GENERATOR, new Identifier("redcreek", "western"), WesternChunkGenerator.CODEC);
        Registry.register(Registries.ITEM, new Identifier("redcreek", "revolver"), REVOLVER);
        Registry.register(Registries.ITEM, new Identifier("redcreek", "cartridge"), CARTRIDGE);
        FabricDefaultAttributeRegistry.register(GUNMAN, PillagerEntity.createPillagerAttributes()
            .add(EntityAttributes.GENERIC_MAX_HEALTH, 20).add(EntityAttributes.GENERIC_MOVEMENT_SPEED, .27)
            .add(EntityAttributes.GENERIC_FOLLOW_RANGE, 64));
        CommandRegistrationCallback.EVENT.register((dispatcher, access, env) -> FrontierService.commands(dispatcher));
        ServerTickEvents.END_SERVER_TICK.register(FrontierService::tick);
        AttackEntityCallback.EVENT.register((player, world, hand, entity, hit) -> {
            if (player instanceof ServerPlayerEntity p) FrontierService.crime(p, entity);
            return ActionResult.PASS;
        });
    }
}
