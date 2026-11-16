package kr.redcreek;

import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import net.minecraft.nbt.NbtCompound;
import net.minecraft.nbt.NbtElement;
import net.minecraft.nbt.NbtList;
import net.minecraft.nbt.NbtString;
import net.minecraft.server.MinecraftServer;
import net.minecraft.world.PersistentState;

public final class FrontierState extends PersistentState {
    final Map<UUID, FrontierRules.Hunter> hunters = new HashMap<>();
    public static FrontierState get(MinecraftServer server) {
        return server.getOverworld().getPersistentStateManager()
            .getOrCreate(FrontierState::read, FrontierState::new, "redcreek_combat");
    }
    public FrontierRules.Hunter hunter(UUID id) {
        return hunters.computeIfAbsent(id, key -> { markDirty(); return new FrontierRules.Hunter(); });
    }
    static FrontierState read(NbtCompound root) {
        FrontierState state = new FrontierState();
        NbtCompound players = root.getCompound("Hunters");
        for (String key : players.getKeys()) {
            NbtCompound n = players.getCompound(key);
            FrontierRules.Hunter h = new FrontierRules.Hunter();
            h.kit = n.getBoolean("Kit"); h.patrol = n.getBoolean("Patrol"); h.wanted = Math.max(0, n.getInt("Wanted"));
            h.unseenTicks = Math.max(0, n.getInt("Unseen")); h.cooldown = Math.max(0, n.getInt("Cooldown"));
            h.defeated = n.getInt("Defeated");
            if (n.containsUuid("Contract")) h.contract = n.getUuid("Contract");
            NbtList targets = n.getList("Remaining", NbtElement.STRING_TYPE);
            for (int i = 0; i < targets.size(); i++) h.remaining.add(UUID.fromString(targets.getString(i)));
            state.hunters.put(UUID.fromString(key), h);
        }
        return state;
    }
    @Override public NbtCompound writeNbt(NbtCompound root) {
        root.putInt("Schema", 1);
        NbtCompound players = new NbtCompound();
        hunters.forEach((id, h) -> {
            NbtCompound n = new NbtCompound();
            n.putBoolean("Kit", h.kit); n.putBoolean("Patrol", h.patrol); n.putInt("Wanted", h.wanted); n.putInt("Unseen", h.unseenTicks);
            n.putInt("Cooldown", h.cooldown); n.putInt("Defeated", h.defeated);
            if (h.contract != null) n.putUuid("Contract", h.contract);
            NbtList targets = new NbtList();
            h.remaining.forEach(target -> targets.add(NbtString.of(target.toString())));
            n.put("Remaining", targets); players.put(id.toString(), n);
        });
        root.put("Hunters", players);
        return root;
    }
}
