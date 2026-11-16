package kr.redcreek;

import com.mojang.brigadier.CommandDispatcher;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;
import net.minecraft.entity.Entity;
import net.minecraft.entity.passive.VillagerEntity;
import net.minecraft.item.ItemStack;
import net.minecraft.scoreboard.Scoreboard;
import net.minecraft.scoreboard.ScoreboardObjective;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.command.ServerCommandSource;
import net.minecraft.server.network.ServerPlayerEntity;
import net.minecraft.server.world.ServerWorld;
import net.minecraft.text.ClickEvent;
import net.minecraft.text.Text;
import net.minecraft.util.Formatting;
import net.minecraft.util.math.BlockPos;
import net.minecraft.world.Difficulty;
import static net.minecraft.server.command.CommandManager.literal;

public final class FrontierService {
    public static boolean active(ServerPlayerEntity p) {
        return p.getCommandTags().contains("rc_active") && p.getWorld().getRegistryKey().getValue().toString().equals("redcreek:frontier");
    }
    static boolean nearHale(ServerPlayerEntity p) {
        return active(p) && !p.getWorld().getEntitiesByClass(VillagerEntity.class,
            p.getBoundingBox().expand(5), e -> e.getCommandTags().contains("rc_hale") && e.squaredDistanceTo(p) <= 25).isEmpty();
    }
    static int money(ServerPlayerEntity p) {
        Scoreboard board = p.getScoreboard();
        ScoreboardObjective objective = board.getObjective("rc_money");
        return objective == null ? 0 : board.getPlayerScore(p.getEntityName(), objective).getScore();
    }
    static void money(ServerPlayerEntity p, int value) {
        ScoreboardObjective objective = p.getScoreboard().getObjective("rc_money");
        if (objective == null) throw new IllegalStateException("Red Creek data pack is not loaded");
        p.getScoreboard().getPlayerScore(p.getEntityName(), objective).setScore(value);
    }
    static void say(ServerPlayerEntity p, String text) { p.sendMessage(Text.literal(text).formatted(Formatting.GOLD), false); }
    static void button(ServerPlayerEntity p, String label, String command) {
        p.sendMessage(Text.literal("[ " + label + " ]").formatted(Formatting.YELLOW)
            .styled(s -> s.withClickEvent(new ClickEvent(ClickEvent.Action.RUN_COMMAND, "/redcreek " + command))), false);
    }
    public static void commands(CommandDispatcher<ServerCommandSource> dispatcher) {
        var root = literal("redcreek").executes(ctx -> action(ctx.getSource(), "status"));
        for (String command : List.of("board", "accept", "claim", "ammo", "gun", "pay", "cancel", "status", "map")) {
            root.then(literal(command).executes(ctx -> action(ctx.getSource(), command)));
        }
        dispatcher.register(root);
    }
    static int action(ServerCommandSource source, String command) {
        if (!(source.getEntity() instanceof ServerPlayerEntity p)) {
            source.sendError(Text.literal("플레이어 전용 명령입니다.")); return 0;
        }
        if (!active(p) || !p.isAlive() || p.isSpectator()) {
            say(p, "먼저 /trigger rc_start 로 레드 크릭에 입장하세요."); return 0;
        }
        FrontierState state = FrontierState.get(p.getServer());
        FrontierRules.Hunter h = state.hunter(p.getUuid());
        if (command.equals("status")) { status(p, h); return 1; }
        if (command.equals("map")) {
            say(p,"━━ 서부 여행 지도 · 북쪽은 Z 감소 ━━");
            for(var place:WesternLayout.PLACES) say(p,place.name()+"  X "+place.x()+" / Z "+place.z()+"  · 현재 거리 "+(int)Math.hypot(p.getX()-place.x(),p.getZ()-place.z())+"블록");
            say(p,"마구간 X 22 / Z -5에서 말을 타세요. 흙길과 다리를 따라 이동할 수 있습니다.");
            say(p,"철도는 일반 레일 탐험 노선입니다. 자동 운행 열차는 없습니다.");
            return 1;
        }
        if (!nearHale(p)) { say(p, "보안관 헤일의 5블록 안에서 이용하세요. 사무소: X -20 / Z 0"); return 0; }
        switch (command) {
            case "board" -> {
                say(p, "━━ 현상수배: 붉은 협곡의 무법자들 · $30 ━━");
                say(p, "도적 3명 · 야영지 X -8 / Z 83 · 남쪽 길을 따라 이동");
                status(p, h);
                button(p, "현상수배 임무 수락", "accept");
                button(p, "처치 보고 · 현상금 $30 수령", "claim");
                button(p, "탄약 18발 구매 · $4", "ammo");
                button(p, "분실 리볼버 구매 · $8", "gun");
                button(p, "수배 벌금 납부 · $" + h.wanted, "pay");
                button(p, "현재 임무 포기 · 보상 없음", "cancel");
            }
            case "accept" -> accept(p, h);
            case "claim" -> {
                int reward = h.claim();
                if (reward == 0) say(p, "도적 3명을 모두 처치하고 수배를 해제해야 보상을 받을 수 있습니다.");
                else { money(p, money(p) + reward); say(p, "현상금 $30을 받았습니다. 다음 공고까지 60초입니다."); }
            }
            case "ammo" -> {
                if (h.wanted > 0) say(p, "수배 중에는 탄약을 구매할 수 없습니다.");
                else if (money(p) < FrontierRules.AMMO_PRICE) say(p, "탄약 가격은 $4입니다. 소지금이 부족합니다.");
                else {
                    money(p, money(p) - FrontierRules.AMMO_PRICE);
                    p.getInventory().offerOrDrop(new ItemStack(RedCreek.CARTRIDGE, FrontierRules.AMMO_BUNDLE));
                    say(p, "탄약 18발을 구매했습니다. -$4");
                }
            }
            case "gun" -> {
                if (h.wanted > 0 || money(p) < 8) say(p, "수배가 없는 상태에서 $8이 필요합니다.");
                else { money(p, money(p) - 8); p.getInventory().offerOrDrop(new ItemStack(RedCreek.REVOLVER)); say(p, "빈 리볼버를 구매했습니다. 탄약을 넣어 재장전하세요."); }
            }
            case "pay" -> {
                int fine = h.wanted;
                if (h.pay(money(p))) { money(p, money(p) - fine); say(p, "벌금 $" + fine + "을 납부했습니다. 추격이 종료됩니다."); }
                else say(p, "납부할 수배 벌금이 없거나 소지금이 부족합니다. 현재 벌금: $" + h.wanted);
            }
            case "cancel" -> {
                if (h.contract == null) say(p, "진행 중인 현상수배 임무가 없습니다.");
                else { h.clearContract(); say(p, "임무를 포기했습니다. 남은 도적은 로딩될 때 제거됩니다. 다시 수락할 수 있습니다."); }
            }
            default -> { return 0; }
        }
        state.markDirty();
        return 1;
    }
    static void status(ServerPlayerEntity p, FrontierRules.Hunter h) {
        String quest = h.contract == null ? "미수락" : h.ready() ? "완료 · 헤일에게 보고" : "도적 " + h.defeated + "/3 처치";
        say(p, "현상수배 임무: " + quest + " | 소지금 $" + money(p) + " | 내 수배 $" + h.wanted);
        if (h.cooldown > 0) say(p, "새 공고까지 " + ((h.cooldown + 19) / 20) + "초");
        if (h.wanted > 0) say(p, "주민과 추격자의 시야에서 60초간 벗어나거나 헤일에게 벌금을 납부하세요.");
        say(p, "리볼버 우클릭: 발사 / 웅크리기+우클릭: 재장전 / 다른 물건 선택: 재장전 취소");
    }
    static void accept(ServerPlayerEntity p, FrontierRules.Hunter h) {
        if (!h.canAccept()) { say(p, "진행 중인 임무·수배·공고 대기 시간을 확인하세요."); return; }
        if (p.getWorld().getDifficulty() == Difficulty.PEACEFUL) { say(p, "도적 전투는 쉬움 이상 난이도에서 시작할 수 있습니다."); return; }
        ServerWorld world = p.getServerWorld();
        UUID contract = UUID.randomUUID();
        List<GunmanEntity> spawned = new ArrayList<>();
        double[][] spots = {{-8.5, 83.5}, {-13.5, 78.5}, {.5, 88.5}};
        for (int i = 0; i < spots.length; i++) {
            double x = spots[i][0], z = spots[i][1];
            world.getChunk(new BlockPos((int)Math.floor(x), 64, (int)Math.floor(z)));
            GunmanEntity e = RedCreek.GUNMAN.create(world);
            if (e == null) break;
            e.owner = p.getUuid(); e.contract = contract;
            e.refreshPositionAndAngles(x, 64, z, 180, 0);
            e.setCustomName(Text.literal(i == 0 ? "더스티 콜 · 현상수배" : "협곡의 무법자"));
            e.setCustomNameVisible(true);
            if (!world.isSpaceEmpty(e) || !world.spawnEntity(e)) break;
            spawned.add(e);
        }
        if (spawned.size() != 3) {
            spawned.forEach(Entity::discard);
            say(p, "야영지의 생성 위치가 막혔습니다. X -14~-1 / Z 78~89의 장애물을 확인하세요."); return;
        }
        HashSet<UUID> ids = new HashSet<>(); spawned.forEach(e -> ids.add(e.getUuid()));
        h.accept(contract, ids);
        say(p, "현상수배 임무 수락! 남쪽 야영지 X -8 / Z 83에서 도적 3명을 처치하세요.");
        say(p, "적 머리 위 붉은 표시 뒤 총격이 옵니다. 상자와 벽 뒤에 숨고 재장전하세요.");
    }
    public static void targetDied(GunmanEntity e) {
        FrontierState state = FrontierState.get(e.getServer());
        FrontierRules.Hunter h = state.hunter(e.owner);
        if (e.contract == null || !e.contract.equals(h.contract) || !h.recordDeath(e.getUuid())) return;
        state.markDirty();
        ServerPlayerEntity p = e.getServer().getPlayerManager().getPlayer(e.owner);
        if (p != null) say(p, h.ready() ? "도적 3명을 처치했습니다! 보안관 헤일에게 돌아가 $30을 받으세요." : "도적 처치: " + h.defeated + "/3");
    }
    static boolean protectedNpc(Entity e) {
        return (e instanceof VillagerEntity && e.getCommandTags().contains("rc_world"))
            || e.getCommandTags().contains("rc_hit") || (e instanceof GunmanEntity g && g.deputy);
    }
    public static void crime(ServerPlayerEntity p, Entity victim) {
        if (!active(p) || p.isCreative() || p.isSpectator() || !protectedNpc(victim)) return;
        // The attacked resident is a witness when in range and able to see the attacker.
        boolean seen = victim instanceof net.minecraft.entity.LivingEntity living && living.squaredDistanceTo(p) <= 64 * 64 && living.canSee(p);
        if (!seen) seen = witnessed(p);
        if (!seen) return;
        FrontierState state = FrontierState.get(p.getServer());
        FrontierRules.Hunter h = state.hunter(p.getUuid());
        h.crime(); state.markDirty();
        say(p, "주민/보안관 공격이 목격되었습니다! 수배액 $" + h.wanted + " · 마을을 벗어나세요.");
    }
    static boolean witnessed(ServerPlayerEntity p) {
        return !p.getWorld().getEntitiesByClass(VillagerEntity.class, p.getBoundingBox().expand(32),
            e -> e.getCommandTags().contains("rc_world") && e.squaredDistanceTo(p) <= 32 * 32 && e.canSee(p)).isEmpty()
            || !p.getWorld().getEntitiesByClass(GunmanEntity.class, p.getBoundingBox().expand(40),
                e -> e.deputy && p.getUuid().equals(e.owner) && e.isAlive() && e.canSee(p) && e.squaredDistanceTo(p) <= 40 * 40).isEmpty();
    }
    public static void tick(MinecraftServer server) {
        FrontierState state = FrontierState.get(server);
        for (ServerPlayerEntity p : server.getPlayerManager().getPlayerList()) {
            if (!active(p) || !p.isAlive() || p.isSpectator()) continue;
            FrontierRules.Hunter h = state.hunter(p.getUuid());
            if (!h.kit) {
                h.kit = true;
                ItemStack gun = new ItemStack(RedCreek.REVOLVER); gun.getOrCreateNbt().putInt("Rounds", 6);
                p.getInventory().offerOrDrop(gun);
                p.getInventory().offerOrDrop(new ItemStack(RedCreek.CARTRIDGE, 36));
                say(p, "리볼버와 예비 탄약 36발을 받았습니다. 헤일 앞에서 /redcreek board 로 현상수배를 시작하세요.");
            }
            int oldWanted = h.wanted;
            h.tick(h.wanted > 0 && witnessed(p));
            if (oldWanted > 0 && h.wanted == 0) say(p, "추격을 따돌렸습니다. 수배가 해제되었습니다.");
            if (h.wanted > 0 && !h.patrol && server.getTicks() % 20 == 0 && !p.isCreative()) spawnPatrol(p, h);
            if (h.contract != null && p.getWorld().getDifficulty() == Difficulty.PEACEFUL) {
                h.clearContract(); say(p, "평화로움 난이도로 변경되어 전투 임무가 취소되었습니다. 쉬움 이상에서 다시 수락하세요.");
            }
            if (server.getTicks() % 5 == 0 && (p.getMainHandStack().isOf(RedCreek.REVOLVER) || h.wanted > 0)) {
                ItemStack gun = p.getMainHandStack();
                String ammo = gun.isOf(RedCreek.REVOLVER) ? (gun.getOrCreateNbt().getInt("Reload") > 0 ? "재장전 중…" : "탄창 " + RevolverItem.loaded(gun) + "/6") + " · 예비 " + RevolverItem.reserve(p) : "";
                String mission = h.contract == null ? "" : " | 도적 " + h.defeated + "/3";
                String wanted = h.wanted == 0 ? "" : " | 수배 $" + h.wanted + " · 도주 " + h.unseenTicks / 20 + "/60초";
                p.sendMessage(Text.literal(ammo + mission + wanted).formatted(h.wanted > 0 ? Formatting.RED : Formatting.GOLD), true);
            }
            state.markDirty();
        }
    }
    static void spawnPatrol(ServerPlayerEntity p, FrontierRules.Hunter h) {
        if (p.getWorld().getDifficulty() == Difficulty.PEACEFUL) return;
        ServerWorld world = p.getServerWorld();
        int spawned = 0;
        for (int i = 0; i < 2; i++) {
            // Search nearby ground, never place a deputy inside a wall or on the player.
            for (int attempt = 0; attempt < 12; attempt++) {
                double angle = (attempt + i * 6) * Math.PI / 6;
                int x = (int)Math.floor(p.getX() + Math.cos(angle) * 14), z = (int)Math.floor(p.getZ() + Math.sin(angle) * 14);
                BlockPos base = new BlockPos(x, 64, z);
                if (!world.isChunkLoaded(base) || !world.getBlockState(base.down()).isSolidBlock(world, base.down())) continue;
                GunmanEntity e = RedCreek.GUNMAN.create(world);
                if (e == null) continue;
                e.owner = p.getUuid(); e.deputy = true;
                e.refreshPositionAndAngles(x + .5, 64, z + .5, 0, 0);
                e.setCustomName(Text.literal("보안관 대원").formatted(Formatting.BLUE)); e.setCustomNameVisible(true);
                if (!world.isSpaceEmpty(e) || !world.spawnEntity(e)) continue;
                e.setTarget(p); spawned++; break;
            }
        }
        if (spawned > 0) { h.patrol = true; say(p, "보안관 대원들이 추격을 시작했습니다!"); }
    }
    private FrontierService() {}
}
