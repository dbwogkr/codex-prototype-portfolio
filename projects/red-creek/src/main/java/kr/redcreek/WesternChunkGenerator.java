package kr.redcreek;

import com.mojang.serialization.Codec;
import java.util.*;
import java.util.concurrent.*;
import net.minecraft.block.*;
import net.minecraft.util.math.BlockPos;
import net.minecraft.world.*;
import net.minecraft.world.biome.source.*;
import net.minecraft.world.chunk.Chunk;
import net.minecraft.world.gen.*;
import net.minecraft.world.gen.chunk.*;
import net.minecraft.world.gen.noise.NoiseConfig;
import net.minecraft.world.gen.StructureAccessor;
import net.minecraft.block.enums.RailShape;

/** Deterministic, chunk-local generation. Never loads neighbors or edits existing chunks. */
public final class WesternChunkGenerator extends ChunkGenerator {
    public static final Codec<WesternChunkGenerator> CODEC = BiomeSource.CODEC.fieldOf("biome_source")
        .xmap(WesternChunkGenerator::new,WesternChunkGenerator::getBiomeSource).codec();
    public WesternChunkGenerator(BiomeSource source) {super(source);}
    @Override protected Codec<? extends ChunkGenerator> getCodec(){return CODEC;}
    @Override public int getWorldHeight(){return 256;}
    @Override public int getMinimumY(){return 0;}
    @Override public int getSeaLevel(){return 58;}
    @Override public void carve(ChunkRegion r,long seed,NoiseConfig n,BiomeAccess b,StructureAccessor s,Chunk c,GenerationStep.Carver step){}
    @Override public void buildSurface(ChunkRegion r,StructureAccessor s,NoiseConfig n,Chunk c){}
    @Override public void populateEntities(ChunkRegion r){}
    @Override public void generateFeatures(StructureWorldAccess w,Chunk c,StructureAccessor s){}
    @Override public void getDebugHudText(List<String> lines,NoiseConfig n,BlockPos p){lines.add("Western frontier: "+WesternLayout.region(p.getX(),p.getZ()));}
    @Override public int getHeight(int x,int z,Heightmap.Type t,HeightLimitView w,NoiseConfig n){
        return Math.max(WesternLayout.ground(x,z),t==Heightmap.Type.OCEAN_FLOOR_WG||t==Heightmap.Type.OCEAN_FLOOR?0:58)+1;
    }
    @Override public VerticalBlockSample getColumnSample(int x,int z,HeightLimitView w,NoiseConfig n){return new VerticalBlockSample(0,column(x,z));}
    private static BlockState[] column(int x,int z) {
        BlockState[] out=new BlockState[256];Arrays.fill(out,Blocks.AIR.getDefaultState());
        int h=WesternLayout.ground(x,z);String region=WesternLayout.region(x,z);
        double road=WesternLayout.road(x,z),rail=WesternLayout.rail(x,z),river=WesternLayout.river(x,z);
        boolean bridge=river<30&&(road<=5||rail<=3)&&!WesternLayout.legacy(x,z);
        int solid=bridge?50:h;
        for(int y=0;y<=solid;y++) {
            Block block=y==0?Blocks.BEDROCK:Blocks.STONE;
            if(y>solid-5) block=region.equals("green")||region.equals("highlands")?Blocks.DIRT:Blocks.TERRACOTTA;
            if(region.equals("canyon")&&y>40)block=y%14<3?Blocks.RED_TERRACOTTA:y%14<5?Blocks.YELLOW_TERRACOTTA:Blocks.ORANGE_TERRACOTTA;
            if(y==solid)block=solid<58?Blocks.GRAVEL:solid>165?Blocks.SNOW_BLOCK:region.equals("ash")?Blocks.STONE:
                region.equals("highlands")&&solid>125?Blocks.STONE:region.equals("green")||region.equals("highlands")?Blocks.GRASS_BLOCK:
                region.equals("canyon")?Blocks.RED_SANDSTONE:Blocks.SANDSTONE;
            out[y]=block.getDefaultState();
        }
        for(int y=solid+1;y<=58;y++)out[y]=Blocks.WATER.getDefaultState();
        if(road<=5||rail<=3)out[63]=(bridge?Blocks.DARK_OAK_PLANKS:rail<=3?Blocks.GRAVEL:Blocks.COARSE_DIRT).getDefaultState();
        String shape=WesternLayout.RAILS.get(WesternLayout.key(x,z));
        if(shape!=null)out[64]=Blocks.RAIL.getDefaultState().with(RailBlock.SHAPE,RailShape.valueOf(shape.toUpperCase(Locale.ROOT)));
        // Narrow bridge parapets leave a seven-block-wide horse route.
        if(bridge&&road>4&&rail>3)out[64]=Blocks.OAK_FENCE.getDefaultState();
        return out;
    }
    @Override public CompletableFuture<Chunk> populateNoise(Executor executor,Blender blender,NoiseConfig n,StructureAccessor s,Chunk c){
        // Called by the generation worker; only this chunk's blocks are touched.
        BlockPos.Mutable p=new BlockPos.Mutable();int x0=c.getPos().getStartX(),z0=c.getPos().getStartZ();
        for(int x=x0;x<x0+16;x++)for(int z=z0;z<z0+16;z++) {
            BlockState[] col=column(x,z);
            for(int y=0;y<256;y++)if(!col[y].isAir())c.setBlockState(p.set(x,y,z),col[y],false);
        }
        decorate(c);
        Heightmap.populateHeightmaps(c,EnumSet.of(Heightmap.Type.WORLD_SURFACE_WG,Heightmap.Type.OCEAN_FLOOR_WG));
        return CompletableFuture.completedFuture(c);
    }
    public record Box(int x1,int y1,int z1,int x2,int y2,int z2,BlockState state) {}
    public static final List<Box> BUILDINGS = structures();
    private static final Map<Long,List<Box>> BY_CHUNK=index();
    private static Map<Long,List<Box>> index(){
        Map<Long,List<Box>> m=new HashMap<>();for(Box b:BUILDINGS)
            for(int x=b.x1>>4;x<=b.x2>>4;x++)for(int z=b.z1>>4;z<=b.z2>>4;z++)m.computeIfAbsent(WesternLayout.key(x,z),k->new ArrayList<>()).add(b);
        return m;
    }
    private static void box(List<Box> a,int x,int y,int z,int xx,int yy,int zz,Block b){a.add(new Box(x,y,z,xx,yy,zz,b.getDefaultState()));}
    private static void house(List<Box> a,int x,int z,int w,int d,Block wall){
        for(int xx=x-1;xx<=x+w+1;xx++)for(int zz=z-1;zz<=z+d+3;zz++)
            if(WesternLayout.road(xx,zz)<7||WesternLayout.rail(xx,zz)<5)return;
        box(a,x-1,63,z-1,x+w+1,63,z+d+3,Blocks.OAK_PLANKS);
        box(a,x,64,z,x+w,69,z+d,wall);box(a,x+1,64,z+1,x+w-1,68,z+d-1,Blocks.AIR);
        box(a,x-1,70,z-1,x+w+1,70,z+d+1,Blocks.DARK_OAK_PLANKS);
        box(a,x,71,z+d,x+w,73,z+d,wall);
        box(a,x+w/2,64,z+d,x+w/2+1,66,z+d,Blocks.AIR);
        for(int k=2;k<w-1;k+=5)box(a,x+k,65,z+d,x+k+1,66,z+d,Blocks.GLASS_PANE);
        box(a,x+2,64,z+2,x+3,64,z+2,Blocks.BARREL);
        box(a,x+w-2,64,z+2,x+w-2,64,z+2,Blocks.CRAFTING_TABLE);
        box(a,x+w/2,68,z+d+1,x+w/2,68,z+d+1,Blocks.LANTERN);
    }
    private static List<Box> structures(){
        List<Box>a=new ArrayList<>();
        // Ash Hollow: scattered mining cabins, ore tunnel, trestle and smelter.
        for(int i=0;i<6;i++)house(a,-1080+(i%3)*52,-1680+(i/3)*110,15,17,Blocks.SPRUCE_PLANKS);
        box(a,-1022,63,-1710,-994,85,-1688,Blocks.STONE);
        box(a,-1011,64,-1711,-1005,69,-1687,Blocks.AIR);
        for(int z=-1708;z<=-1688;z+=5){box(a,-1012,64,z,-1012,69,z,Blocks.DARK_OAK_LOG);box(a,-1004,64,z,-1004,69,z,Blocks.DARK_OAK_LOG);box(a,-1012,70,z,-1004,70,z,Blocks.DARK_OAK_LOG);}
        box(a,-1011,66,-1709,-1011,67,-1695,Blocks.GOLD_ORE);
        box(a,-1020,64,-1620,-1015,79,-1615,Blocks.BRICKS);
        // Iron Crossing: warehouses, factories, loading yards and tall chimneys.
        for(int i=0;i<8;i++)house(a,770+(i%4)*43,-1730+(i/4)*130,24,28,Blocks.BRICKS);
        for(int i=0;i<4;i++){box(a,775+i*43,71,-1725,779+i*43,94+i%2*9,-1721,Blocks.BRICKS);box(a,776+i*43,94+i%2*9,-1724,778+i*43,94+i%2*9,-1722,Blocks.CAMPFIRE);}
        box(a,792,63,-1668,910,63,-1642,Blocks.STONE_BRICKS);
        for(int i=0;i<5;i++)box(a,790+i*21,64,-1658,798+i*21,66,-1652,Blocks.IRON_BLOCK);
        // Willow Bend: farmhouses, barns and irrigated wheat fields.
        for(int i=0;i<6;i++) {
            int x=866+(i%3)*61,z=-181+(i/3)*133;
            house(a,x,z,18,18,i%2==0?Blocks.OAK_PLANKS:Blocks.RED_TERRACOTTA);
            box(a,x,63,z+30,x+24,63,z+54,Blocks.FARMLAND);
            for(int xx=x;xx<=x+24;xx++)for(int zz=z+30;zz<=z+54;zz++){
                if((xx-x)%8==4)box(a,xx,63,zz,xx,63,zz,Blocks.WATER);
                else a.add(new Box(xx,64,zz,xx,64,zz,Blocks.WHEAT.getDefaultState().with(CropBlock.AGE,7)));
            }
        }
        // Red Hau: isolated canyon outpost, camp and watchtower.
        house(a,-1155,-155,19,20,Blocks.ACACIA_PLANKS);house(a,-1065,-155,15,18,Blocks.SPRUCE_PLANKS);
        box(a,-1104,63,-82,-1096,63,-74,Blocks.COARSE_DIRT);box(a,-1100,64,-78,-1100,64,-78,Blocks.CAMPFIRE);
        for(int x:new int[]{-1140,-1134})for(int z:new int[]{-70,-64})box(a,x,64,z,x,80,z,Blocks.DARK_OAK_LOG);
        box(a,-1141,80,-71,-1133,80,-63,Blocks.OAK_PLANKS);
        // Station platforms adjacent to (not on top of) the connected railway.
        house(a,-100,155,16,23,Blocks.SPRUCE_PLANKS);
        house(a,-1065,-1799,18,16,Blocks.SPRUCE_PLANKS);
        house(a,815,-1800,20,16,Blocks.BRICKS);
        house(a,1185,-140,18,22,Blocks.OAK_PLANKS);
        return List.copyOf(a);
    }
    private static void put(Chunk c,int x,int y,int z,BlockState state){
        if((x>>4)==c.getPos().x&&(z>>4)==c.getPos().z&&y>=0&&y<256)c.setBlockState(new BlockPos(x,y,z),state,false);
    }
    private static void decorate(Chunk c){
        int x0=c.getPos().getStartX(),z0=c.getPos().getStartZ();
        // Roots on a world grid, including neighbors, make canopies seamless at chunk edges.
        for(int gx=Math.floorDiv(x0-4,13);gx<=Math.floorDiv(x0+19,13);gx++)for(int gz=Math.floorDiv(z0-4,13);gz<=Math.floorDiv(z0+19,13);gz++){
            long hash=(gx*73428767L)^(gz*912931L);int x=gx*13+(int)Math.floorMod(hash,5),z=gz*13+(int)Math.floorMod(hash>>7,5);
            if(WesternLayout.legacy(x,z)||WesternLayout.road(x,z)<13||WesternLayout.rail(x,z)<10||WesternLayout.river(x,z)<70)continue;
            if(WesternLayout.PLACES.stream().anyMatch(p->Math.hypot(x-p.x(),z-p.z())<145))continue;
            int y=WesternLayout.ground(x,z)+1;String region=WesternLayout.region(x,z);
            if((region.equals("green")||region.equals("highlands"))&&y<145&&Math.floorMod(hash,4)!=0){
                for(int dy=3;dy<=6;dy++)for(int dx=-3;dx<=3;dx++)for(int dz=-3;dz<=3;dz++)
                    if(Math.abs(dx)+Math.abs(dz)<(dy==6?3:5))put(c,x+dx,y+dy,z+dz,Blocks.OAK_LEAVES.getDefaultState().with(LeavesBlock.PERSISTENT,true));
                for(int dy=0;dy<6;dy++)put(c,x,y+dy,z,Blocks.OAK_LOG.getDefaultState());
            } else if(region.equals("desert")&&Math.floorMod(hash,9)==0) {
                put(c,x,y-1,z,Blocks.SAND.getDefaultState());for(int dy=0;dy<3;dy++)put(c,x,y+dy,z,Blocks.CACTUS.getDefaultState());
            }
        }
        for(Box b:BY_CHUNK.getOrDefault(WesternLayout.key(c.getPos().x,c.getPos().z),List.of()))
            for(int x=Math.max(x0,b.x1);x<=Math.min(x0+15,b.x2);x++)for(int z=Math.max(z0,b.z1);z<=Math.min(z0+15,b.z2);z++){
                if(WesternLayout.road(x,z)<7||WesternLayout.rail(x,z)<5)continue;
                // Foundations support buildings even where the river/land slopes nearby.
                if(b.y1==63)for(int y=WesternLayout.ground(x,z);y<63;y++)put(c,x,y,z,Blocks.STONE_BRICKS.getDefaultState());
                for(int y=b.y1;y<=b.y2;y++)put(c,x,y,z,b.state);
            }
    }
}
