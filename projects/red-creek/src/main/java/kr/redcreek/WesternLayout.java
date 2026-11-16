package kr.redcreek;

import java.util.*;

/** Fixed geography in blocks; north is negative Z. Shared by generation and tests. */
public final class WesternLayout {
    public record Place(String name, int x, int z) {}
    public static final List<Place> PLACES = List.of(new Place("Red Creek · 레드 크리크",0,0),
        new Place("Ash Hollow · 애시 할로 광산",-1000,-1600), new Place("Iron Crossing · 아이언 크로싱",850,-1650),
        new Place("Willow Bend · 윌로 벤드",950,-100),new Place("Red Hau · 붉은 협곡",-1100,-100));
    public static final int[][][] ROADS = {
        {{0,12},{-180,12},{-330,-300},{-450,-800},{-750,-1150},{-1000,-1600}},
        {{-1000,-1600},{-700,-1500},{-350,-1770},{200,-1770},{850,-1650}},
        {{0,12},{180,12},{400,140},{720,140},{950,-100}},
        {{950,-100},{1080,-500},{1000,-1000},{1050,-1400},{850,-1650}},
        {{-330,-300},{-650,-150},{-1100,-100}},
        {{-450,-800},{-50,-1050},{450,-1050},{850,-1650}}
    };
    // Axis-aligned track gives every rail an unambiguous, connected vanilla shape.
    public static final int[][] TRACK = {{-70,110},{-210,110},{-210,-700},{-800,-700},{-800,-1540},
        {-1000,-1540},{-1000,-1810},{850,-1810},{850,-1720},{1220,-1720},{1220,230},{-70,230},{-70,110}};
    public static final Map<Long,String> RAILS = makeRails();
    public static long key(int x,int z) {return ((long)x<<32) ^ (z&0xffffffffL);}
    private static Map<Long,String> makeRails() {
        List<int[]> cells=new ArrayList<>();
        for(int i=1;i<TRACK.length;i++) {
            int x=TRACK[i-1][0],z=TRACK[i-1][1],dx=Integer.signum(TRACK[i][0]-x),dz=Integer.signum(TRACK[i][1]-z);
            while(x!=TRACK[i][0]||z!=TRACK[i][1]) {cells.add(new int[]{x,z});x+=dx;z+=dz;}
        }
        Map<Long,String> result=new HashMap<>();
        for(int i=0;i<cells.size();i++) {
            int[] p=cells.get(i),a=cells.get((i+cells.size()-1)%cells.size()),b=cells.get((i+1)%cells.size());
            boolean n=a[1]<p[1]||b[1]<p[1],s=a[1]>p[1]||b[1]>p[1],e=a[0]>p[0]||b[0]>p[0],w=a[0]<p[0]||b[0]<p[0];
            result.put(key(p[0],p[1]), n&&s?"north_south":e&&w?"east_west":n&&e?"north_east":n&&w?"north_west":s&&e?"south_east":"south_west");
        }
        return Map.copyOf(result);
    }
    public static double segment(double x,double z,int[] a,int[] b) {
        double dx=b[0]-a[0],dz=b[1]-a[1],t=Math.max(0,Math.min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz)));
        return Math.hypot(x-a[0]-t*dx,z-a[1]-t*dz);
    }
    public static double road(double x,double z) {
        double d=1e9;for(int[][] line:ROADS)for(int i=1;i<line.length;i++)d=Math.min(d,segment(x,z,line[i-1],line[i]));return d;
    }
    public static double rail(double x,double z) {
        double d=1e9;for(int i=1;i<TRACK.length;i++)d=Math.min(d,segment(x,z,TRACK[i-1],TRACK[i]));return d;
    }
    public static double riverX(double z) {return 400+210*Math.sin((z+500)/310.0)+90*Math.sin(z/137.0);}
    public static double river(double x,double z) {
        double main=Math.abs(x-riverX(z));
        double branch=z > -600 ? Math.abs(x-(1330+180*Math.sin((z+500)/170.0))) : 1e9;
        // Connect the eastern bend to the main river with a tributary.
        double joining=Math.min(segment(x,z,new int[]{(int)riverX(-550),-550},new int[]{870,-650}),
            Math.min(segment(x,z,new int[]{870,-650},new int[]{1090,-610}),segment(x,z,new int[]{1090,-610},new int[]{1277,-550})));
        return Math.min(main,Math.min(branch,joining));
    }
    public static boolean legacy(int x,int z) {return x>=-48&&x<=127&&z>=-48&&z<=127;}
    public static String region(int x,int z) {
        if(x < -800+65*Math.sin(z/170.0) && z < -1100+120*Math.sin(x/180.0))return "ash";
        if(x < -720+80*Math.sin(z/210.0))return "canyon";
        if(x > riverX(z)+65)return z < -1200?"highlands":"green";
        return "desert";
    }
    private static double mound(double x,double z,double cx,double cz,double sx,double sz) {
        return Math.exp(-Math.pow((x-cx)/sx,2)-Math.pow((z-cz)/sz,2));
    }
    public static int ground(int x,int z) {
        double h=67+5*Math.sin(x/90.0)*Math.cos(z/117.0)+3*Math.sin((x+z)/41.0);
        h+=126*mound(x,z,-1260,-1910,450,430)+142*mound(x,z,1500,-1790,340,690);
        h+=43*mound(x,z,-160,-1000,250,310);
        if(x < -720)h+=30*(.5+.5*Math.sin(z/95.0))*Math.min(1,(-720-x)/240.0);
        if(x < -900 && z > -1100)h-=24*Math.exp(-Math.pow((x+1280+65*Math.sin(z/130.0))/42,2));
        double flat=1;
        for(Place p:PLACES)flat=Math.min(flat,Math.max(0,(Math.hypot(x-p.x,z-p.z)-180)/95));
        for(int[] pad:new int[][]{{-90,166},{-1055,-1790},{825,-1790},{1195,-130}})
            flat=Math.min(flat,Math.max(0,(Math.hypot(x-pad[0],z-pad[1])-30)/35));
        // A blend outside the legacy town prevents a square cliff at its boundary.
        double rect=Math.hypot(Math.max(0,Math.max(-48-x,x-127)),Math.max(0,Math.max(-48-z,z-127)));
        flat=Math.min(flat,Math.min(1,rect/70));h=63+(h-63)*flat;
        double water=river(x,z);
        if(water < 65)h=50+(h-50)*Math.max(0,(water-23)/42);
        double route=Math.min(road(x,z)-5,rail(x,z)-3);
        h=63+(h-63)*Math.max(0,Math.min(1,route/25));
        if(legacy(x,z))h=63;
        return Math.max(30,Math.min(220,(int)Math.floor(h)));
    }
}
