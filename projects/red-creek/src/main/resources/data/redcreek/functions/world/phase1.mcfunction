scoreboard players set #phase rc_sys 2
fill -28 63 -8 -14 63 6 minecraft:dark_oak_planks
fill -28 64 -8 -14 68 6 minecraft:spruce_planks
fill -27 64 -7 -15 67 5 minecraft:air
fill -29 69 -9 -13 69 7 minecraft:dark_oak_slab[type=bottom]
fill -28 69 6 -14 71 6 minecraft:spruce_planks
fill -21 64 6 -20 66 6 minecraft:air
fill -26 65 6 -26 66 6 minecraft:glass_pane
fill -16 65 6 -16 66 6 minecraft:glass_pane
fill -28 64 -8 -28 68 -8 minecraft:stripped_dark_oak_log
fill -28 64 6 -28 68 6 minecraft:stripped_dark_oak_log
fill -14 64 -8 -14 68 -8 minecraft:stripped_dark_oak_log
fill -14 64 6 -14 68 6 minecraft:stripped_dark_oak_log
fill -29 63 7 -13 63 9 minecraft:spruce_planks
fill -29 68 7 -13 68 9 minecraft:dark_oak_slab[type=bottom]
fill -29 64 9 -29 67 9 minecraft:dark_oak_fence
fill -13 64 9 -13 67 9 minecraft:dark_oak_fence
setblock -26 67 -6 minecraft:lantern
setblock -16 67 -6 minecraft:lantern
summon minecraft:text_display -20.5 70 6.55 {Tags:["rc_world","rc_label"],text:'{"text":"SHERIFF · 보안관","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
fill -29 63 16 -13 63 30 minecraft:dark_oak_planks
fill -29 64 16 -13 68 30 minecraft:oak_planks
fill -28 64 17 -14 67 29 minecraft:air
fill -30 69 15 -12 69 31 minecraft:dark_oak_slab[type=bottom]
fill -29 69 30 -13 71 30 minecraft:oak_planks
fill -21 64 30 -20 66 30 minecraft:air
fill -27 65 30 -27 66 30 minecraft:glass_pane
fill -15 65 30 -15 66 30 minecraft:glass_pane
fill -29 64 16 -29 68 16 minecraft:stripped_dark_oak_log
fill -29 64 30 -29 68 30 minecraft:stripped_dark_oak_log
fill -13 64 16 -13 68 16 minecraft:stripped_dark_oak_log
fill -13 64 30 -13 68 30 minecraft:stripped_dark_oak_log
fill -30 63 31 -12 63 33 minecraft:spruce_planks
fill -30 68 31 -12 68 33 minecraft:dark_oak_slab[type=bottom]
fill -30 64 33 -30 67 33 minecraft:dark_oak_fence
fill -12 64 33 -12 67 33 minecraft:dark_oak_fence
setblock -27 67 18 minecraft:lantern
setblock -15 67 18 minecraft:lantern
summon minecraft:text_display -20.5 70 30.55 {Tags:["rc_world","rc_label"],text:'{"text":"LAST LIGHT · 술집","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
fill 14 63 12 29 63 26 minecraft:dark_oak_planks
fill 14 64 12 29 68 26 minecraft:birch_planks
fill 15 64 13 28 67 25 minecraft:air
fill 13 69 11 30 69 27 minecraft:dark_oak_slab[type=bottom]
fill 14 69 26 29 71 26 minecraft:birch_planks
fill 21 64 26 22 66 26 minecraft:air
fill 16 65 26 16 66 26 minecraft:glass_pane
fill 27 65 26 27 66 26 minecraft:glass_pane
fill 14 64 12 14 68 12 minecraft:stripped_dark_oak_log
fill 14 64 26 14 68 26 minecraft:stripped_dark_oak_log
fill 29 64 12 29 68 12 minecraft:stripped_dark_oak_log
fill 29 64 26 29 68 26 minecraft:stripped_dark_oak_log
fill 13 63 27 30 63 29 minecraft:spruce_planks
fill 13 68 27 30 68 29 minecraft:dark_oak_slab[type=bottom]
fill 13 64 29 13 67 29 minecraft:dark_oak_fence
fill 30 64 29 30 67 29 minecraft:dark_oak_fence
setblock 16 67 14 minecraft:lantern
setblock 27 67 14 minecraft:lantern
summon minecraft:text_display 21.5 70 26.55 {Tags:["rc_world","rc_label"],text:'{"text":"DR. ADA · 진료소","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
fill -26 64 19 -16 64 19 minecraft:dark_oak_planks
setblock -25 64 21 minecraft:spruce_stairs[facing=north]
setblock -22 64 21 minecraft:spruce_stairs[facing=north]
setblock -19 64 21 minecraft:spruce_stairs[facing=north]
setblock -16 64 21 minecraft:spruce_stairs[facing=north]
fill -27 64 -6 -23 66 -6 minecraft:iron_bars
setblock -26 64 -4 minecraft:barrel
setblock 26 64 15 minecraft:white_bed[part=foot,facing=east]
setblock 27 64 15 minecraft:white_bed[part=head,facing=east]
setblock 26 64 19 minecraft:white_bed[part=foot,facing=east]
setblock 27 64 19 minecraft:white_bed[part=head,facing=east]
setblock 26 64 23 minecraft:white_bed[part=foot,facing=east]
setblock 27 64 23 minecraft:white_bed[part=head,facing=east]
fill 16 64 14 18 64 14 minecraft:birch_planks
summon minecraft:text_display 1 67 11 {Tags:["rc_world","rc_label"],text:'{"text":"RED CREEK · 레드 크릭","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
summon minecraft:text_display 1 65 8 {Tags:["rc_world","rc_notice"],text:'{"text":"의약품 수레 실종 · 보안관이 도움을 구함","color":"gold","italic":false}',billboard:"center",background:1207959552,line_width:240,view_range:1.5f}
schedule function redcreek:world/next2 2t replace
