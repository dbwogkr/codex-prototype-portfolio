package kr.widehome.settings;

public final class LayoutPlanCheck {
    private static void check(boolean condition, String reason) {
        if (!condition) throw new AssertionError(reason);
    }
    public static void main(String[] args) {
        LayoutPlan repaired = new LayoutPlan(Integer.MAX_VALUE, -9, 0, 9000, -1, 700, true);
        check(repaired.homeColumns == 6 && repaired.homeRows == 5, "Corrupt home preferences must be bounded");
        check(repaired.appsColumns == 4 && repaired.appsRows == 8, "Corrupt apps preferences must be bounded");
        check(repaired.iconPercent == 70 && repaired.margin == 24, "Corrupt preview dimensions must be bounded");
        repaired.preset(1);
        int homeSlots = repaired.capacity(false), appsSlots = repaired.capacity(true);
        repaired.appsColumns = 6;
        check(repaired.capacity(false) == homeSlots, "Changing apps grid must preserve home grid");
        check(repaired.capacity(true) > appsSlots, "Adding apps column must add visible slots");
        repaired.preset(0); int basic = repaired.capacity(true);
        repaired.preset(2); check(repaired.capacity(true) > basic, "Dense preset must show more slots");
        System.out.println("PASS: corrupt preference recovery, independent grids, capacity comparisons");
    }
}
