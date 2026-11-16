package kr.redcreek;

import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

/** Game-independent transitions; only the server may apply these rules. */
public final class FrontierRules {
    public static final int REWARD = 30, AMMO_PRICE = 4, AMMO_BUNDLE = 18;
    public static final int CYLINDER = 6, RELOAD_TICKS = 40, SHOT_TICKS = 7;
    public static final int CONTRACT_COOLDOWN = 1200, ESCAPE_TICKS = 1200;

    public static final class Hunter {
        public boolean kit, patrol;
        public int wanted, unseenTicks, cooldown;
        public UUID contract;
        public final Set<UUID> remaining = new HashSet<>();
        public int defeated;

        public boolean canAccept() { return contract == null && wanted == 0 && cooldown == 0; }
        public void accept(UUID id, Set<UUID> targets) {
            if (!canAccept() || targets.size() != 3) throw new IllegalStateException("Invalid contract");
            contract = id;
            remaining.clear(); remaining.addAll(targets); defeated = 0;
        }
        public boolean recordDeath(UUID id) {
            if (contract == null || !remaining.remove(id)) return false;
            defeated++;
            return true;
        }
        public boolean ready() { return contract != null && defeated == 3 && remaining.isEmpty(); }
        public int claim() {
            if (!ready() || wanted != 0) return 0;
            clearContract(); cooldown = CONTRACT_COOLDOWN;
            return REWARD;
        }
        public void clearContract() { contract = null; remaining.clear(); defeated = 0; }
        public void crime() { wanted = Math.min(1000, wanted + 15); unseenTicks = 0; }
        public void tick(boolean seen) {
            if (cooldown > 0) cooldown--;
            if (wanted == 0) { unseenTicks = 0; return; }
            unseenTicks = seen ? 0 : unseenTicks + 1;
            if (unseenTicks >= ESCAPE_TICKS) { wanted = 0; unseenTicks = 0; patrol = false; }
        }
        public boolean pay(int money) {
            if (wanted == 0 || money < wanted) return false;
            wanted = 0; unseenTicks = 0; patrol = false; return true;
        }
    }
    public static int reloadAmount(int loaded, int reserve) {
        return Math.max(0, Math.min(CYLINDER - loaded, reserve));
    }
    private FrontierRules() {}
}
