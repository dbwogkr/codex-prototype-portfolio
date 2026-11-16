scoreboard players set #phase rc_sys 4
fill 96 64 -34 114 75 -28 minecraft:red_terracotta
fill 103 64 -34 109 68 -28 minecraft:air
fill 102 64 -28 102 69 -28 minecraft:oak_log
fill 110 64 -28 110 69 -28 minecraft:oak_log
fill 102 69 -28 110 69 -28 minecraft:oak_log[axis=x]
setblock 106 67 -29 minecraft:lantern
setblock 106 64 -26 minecraft:barrel
summon minecraft:text_display 106.5 67 -25 {Tags:["rc_world","rc_label"],text:'{"text":"OLD MINE · 잃어버린 장부","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
setblock -23 64 53 minecraft:hay_block
setblock -23 65 53 minecraft:target
setblock -19 64 53 minecraft:hay_block
setblock -19 65 53 minecraft:target
setblock -15 64 53 minecraft:hay_block
setblock -15 65 53 minecraft:target
summon minecraft:text_display -19 67 52 {Tags:["rc_world","rc_label"],text:'{"text":"사격 연습 · 기본 석궁","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
fill -8 64 -17 -8 67 -17 minecraft:dark_oak_fence
setblock -8 68 -17 minecraft:lantern
fill 8 64 -17 8 67 -17 minecraft:dark_oak_fence
setblock 8 68 -17 minecraft:lantern
fill -8 64 8 -8 67 8 minecraft:dark_oak_fence
setblock -8 68 8 minecraft:lantern
fill 8 64 8 8 67 8 minecraft:dark_oak_fence
setblock 8 68 8 minecraft:lantern
fill -8 64 36 -8 67 36 minecraft:dark_oak_fence
setblock -8 68 36 minecraft:lantern
fill 8 64 36 8 67 36 minecraft:dark_oak_fence
setblock 8 68 36 minecraft:lantern
fill 35 64 43 35 67 43 minecraft:dark_oak_fence
setblock 35 68 43 minecraft:lantern
fill 86 64 44 86 67 44 minecraft:dark_oak_fence
setblock 86 68 44 minecraft:lantern
schedule function redcreek:world/next4 2t replace
