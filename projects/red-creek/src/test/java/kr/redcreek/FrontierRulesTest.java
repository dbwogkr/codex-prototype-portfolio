package kr.redcreek;

import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class FrontierRulesTest {
    @Test void rewardsRequireThreeRegisteredDeathsAndCannotBeDuplicated() {
        var h = new FrontierRules.Hunter();
        UUID a = UUID.randomUUID(), b = UUID.randomUUID(), c = UUID.randomUUID();
        h.accept(UUID.randomUUID(), Set.of(a,b,c));
        assertEquals(0, h.claim());
        assertFalse(h.recordDeath(UUID.randomUUID()));
        assertTrue(h.recordDeath(a)); assertFalse(h.recordDeath(a));
        assertEquals(1, h.defeated); assertEquals(0, h.claim());
        h.recordDeath(b); h.recordDeath(c);
        assertTrue(h.ready()); assertEquals(30, h.claim()); assertEquals(0, h.claim());
        assertFalse(h.canAccept());
        for (int i=0; i<1200; i++) h.tick(false);
        assertTrue(h.canAccept());
    }
    @Test void unloadingDoesNotCountAsADeath() {
        var h = new FrontierRules.Hunter();
        h.accept(UUID.randomUUID(), Set.of(UUID.randomUUID(),UUID.randomUUID(),UUID.randomUUID()));
        for (int i=0; i<3000; i++) h.tick(false);
        assertEquals(0, h.defeated); assertEquals(3, h.remaining.size()); assertEquals(0, h.claim());
    }
    @Test void wantedBlocksContractsAndRewardsUntilPaidOrEscaped() {
        var h = new FrontierRules.Hunter();
        var ids = Set.of(UUID.randomUUID(),UUID.randomUUID(),UUID.randomUUID());
        h.accept(UUID.randomUUID(), ids); ids.forEach(h::recordDeath);
        h.crime(); assertEquals(0,h.claim()); assertFalse(h.pay(14)); assertEquals(15,h.wanted);
        assertTrue(h.pay(15)); assertEquals(30,h.claim());
    }
    @Test void witnessResetsEscapeTimerAndPatrolDoesNotSurviveEscape() {
        var h = new FrontierRules.Hunter(); h.crime(); h.patrol = true;
        for (int i=0; i<1199; i++) h.tick(false);
        assertEquals(15,h.wanted); h.tick(true); assertEquals(0,h.unseenTicks);
        for (int i=0; i<1200; i++) h.tick(false);
        assertEquals(0,h.wanted); assertFalse(h.patrol);
    }
    @Test void cancelledContractCannotBeCompletedByOldTargets() {
        var h = new FrontierRules.Hunter();
        var old = UUID.randomUUID();
        h.accept(UUID.randomUUID(),Set.of(old,UUID.randomUUID(),UUID.randomUUID()));
        h.clearContract();
        h.accept(UUID.randomUUID(),Set.of(UUID.randomUUID(),UUID.randomUUID(),UUID.randomUUID()));
        assertFalse(h.recordDeath(old)); assertEquals(0,h.claim());
    }
    @Test void reloadConsumesOnlyMissingRoundsAndAvailableReserve() {
        assertEquals(6,FrontierRules.reloadAmount(0,36));
        assertEquals(2,FrontierRules.reloadAmount(4,36));
        assertEquals(1,FrontierRules.reloadAmount(0,1));
        assertEquals(0,FrontierRules.reloadAmount(6,36));
        assertEquals(0,FrontierRules.reloadAmount(0,0));
    }
}
