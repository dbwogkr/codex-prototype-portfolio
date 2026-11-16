package kr.widehome.settings;

/** A local visual plan. Never writes Samsung launcher or secure system settings. */
public final class LayoutPlan {
    public int homeColumns, homeRows, appsColumns, appsRows, iconPercent, margin;
    public boolean labels;

    public LayoutPlan(int hc, int hr, int ac, int ar, int icons, int margin, boolean labels) {
        homeColumns = clamp(hc, 4, 6); homeRows = clamp(hr, 5, 8);
        appsColumns = clamp(ac, 4, 6); appsRows = clamp(ar, 5, 8);
        iconPercent = clamp(icons, 70, 110); this.margin = clamp(margin, 0, 24);
        this.labels = labels;
    }
    public static int clamp(int value, int min, int max) { return Math.max(min, Math.min(max, value)); }
    public int capacity(boolean apps) { return apps ? appsColumns * appsRows : homeColumns * homeRows; }
    public void preset(int choice) {
        homeColumns = choice == 0 ? 4 : 5; homeRows = 6;
        appsColumns = choice == 2 ? 6 : choice == 1 ? 5 : 4; appsRows = choice == 2 ? 7 : 6;
        iconPercent = choice == 0 ? 100 : choice == 1 ? 85 : 75;
        margin = choice == 0 ? 16 : choice == 1 ? 10 : 4;
    }
}
