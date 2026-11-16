package kr.redcreek;

import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.rendering.v1.EntityRendererRegistry;
import net.minecraft.client.render.entity.PillagerEntityRenderer;

public final class RedCreekClient implements ClientModInitializer {
    @Override public void onInitializeClient() {
        EntityRendererRegistry.register(RedCreek.GUNMAN, PillagerEntityRenderer::new);
    }
}
