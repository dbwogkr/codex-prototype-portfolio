package kr.redcreek;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;
import java.nio.file.*;
import java.io.*;

class WesternLayoutTest {
    @Test void townsAreDistantAndAccessible() {
        var places=WesternLayout.PLACES;
        for(int i=0;i<places.size();i++) {
            var p=places.get(i);assertEquals(63,WesternLayout.ground(p.x(),p.z()));
            for(int j=i+1;j<places.size();j++)assertTrue(Math.hypot(p.x()-places.get(j).x(),p.z()-places.get(j).z())>=900);
        }
        for(int[][] line:WesternLayout.ROADS)for(int i=1;i<line.length;i++) {
            int[] a=line[i-1],b=line[i];int steps=(int)Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1]));
            for(int t=0;t<=steps;t++)assertEquals(63,WesternLayout.ground((int)Math.round(a[0]+(b[0]-a[0])*t/(double)steps),(int)Math.round(a[1]+(b[1]-a[1])*t/(double)steps)));
        }
    }
    @Test void railIsOneContinuousLevelLoop() {
        var rails=WesternLayout.RAILS;assertTrue(rails.size()>8000);
        for(var e:rails.entrySet()) {
            int x=(int)(e.getKey()>>32),z=(int)(long)e.getKey(),neighbors=0;
            for(int[] d:new int[][]{{1,0},{-1,0},{0,1},{0,-1}})if(rails.containsKey(WesternLayout.key(x+d[0],z+d[1])))neighbors++;
            assertEquals(2,neighbors,"Disconnected or branching rail at "+x+","+z);
            assertEquals(63,WesternLayout.ground(x,z));
        }
    }
    @Test void riverMountainsAndLegacyTerrainArePreserved() {
        assertTrue(WesternLayout.ground(-1300,-2000)>140);
        assertTrue(WesternLayout.ground(1550,-1900)>150);
        assertTrue(WesternLayout.ground((int)WesternLayout.riverX(-1250),-1250)<58);
        for(int x=-48;x<=127;x++)for(int z=-48;z<=127;z++)assertEquals(63,WesternLayout.ground(x,z));
    }
    @Test void exportActualTerrainPreview() throws Exception {
        int w=800,h=650;Path dir=Path.of("build");Files.createDirectories(dir);
        try(var out=new BufferedOutputStream(Files.newOutputStream(dir.resolve("western-terrain.ppm")))) {
            out.write(("P6\n"+w+" "+h+"\n255\n").getBytes());
            for(int j=0;j<h;j++)for(int i=0;i<w;i++) {
                int x=-1500+i*4,z=-2200+j*4,y=WesternLayout.ground(x,z);
                String r=WesternLayout.region(x,z);int[] c=y<58?new int[]{48,104,155}:r.equals("ash")?new int[]{111,111,105}:
                    r.equals("canyon")?new int[]{178,91,49}:r.equals("green")||r.equals("highlands")?new int[]{100,128,66}:new int[]{203,180,119};
                if(y>125&&(r.equals("highlands")||r.equals("ash")))c=new int[]{175,176,166};if(y>165)c=new int[]{232,232,223};
                double light=Math.max(.64,Math.min(1.24,1+(y-WesternLayout.ground(x-4,z-4))*.035));
                if(y%10==0)light*=.88;
                if(WesternLayout.road(x,z)<6){c=new int[]{143,93,52};light=1;}
                if(WesternLayout.rail(x,z)<4){c=new int[]{51,44,38};light=1;}
                for(int k:c)out.write(Math.min(255,(int)(k*light)));
            }
        }
    }
}
