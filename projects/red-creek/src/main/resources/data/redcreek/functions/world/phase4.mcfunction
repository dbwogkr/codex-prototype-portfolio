scoreboard players set #phase rc_sys 5
summon minecraft:villager -20.5 64 0.5 {Tags:["rc_world","rc_hale"],NoAI:1b,Invulnerable:1b,Silent:1b,PersistenceRequired:1b,CustomName:'{"text":"보안관 헤일","color":"gold","italic":false}',CustomNameVisible:1b,VillagerData:{type:"minecraft:desert",profession:"minecraft:armorer",level:2},Offers:{Recipes:[]},Rotation:[180f,0f]}
summon minecraft:interaction -20.5 64 0.5 {Tags:["rc_world","rc_hit","rc_hit_hale"],width:1.05f,height:2.1f,response:1b}
summon minecraft:villager -20.5 64 22.5 {Tags:["rc_world","rc_rose"],NoAI:1b,Invulnerable:1b,Silent:1b,PersistenceRequired:1b,CustomName:'{"text":"술집 주인 로즈","color":"gold","italic":false}',CustomNameVisible:1b,VillagerData:{type:"minecraft:desert",profession:"minecraft:butcher",level:2},Offers:{Recipes:[]},Rotation:[180f,0f]}
summon minecraft:interaction -20.5 64 22.5 {Tags:["rc_world","rc_hit","rc_hit_rose"],width:1.05f,height:2.1f,response:1b}
summon minecraft:villager 22.5 64 18.5 {Tags:["rc_world","rc_ada"],NoAI:1b,Invulnerable:1b,Silent:1b,PersistenceRequired:1b,CustomName:'{"text":"의사 에이다","color":"gold","italic":false}',CustomNameVisible:1b,VillagerData:{type:"minecraft:desert",profession:"minecraft:cleric",level:2},Offers:{Recipes:[]},Rotation:[180f,0f]}
summon minecraft:interaction 22.5 64 18.5 {Tags:["rc_world","rc_hit","rc_hit_ada"],width:1.05f,height:2.1f,response:1b}
summon minecraft:villager 94.5 64 80.5 {Tags:["rc_world","rc_tomas"],NoAI:1b,Invulnerable:1b,Silent:1b,PersistenceRequired:1b,CustomName:'{"text":"노동자 토마스","color":"gold","italic":false}',CustomNameVisible:1b,VillagerData:{type:"minecraft:desert",profession:"minecraft:mason",level:2},Offers:{Recipes:[]},Rotation:[180f,0f]}
summon minecraft:interaction 94.5 64 80.5 {Tags:["rc_world","rc_hit","rc_hit_tomas"],width:1.05f,height:2.1f,response:1b}
summon minecraft:villager 77.5 64 -18.5 {Tags:["rc_world","rc_silas"],NoAI:1b,Invulnerable:1b,Silent:1b,PersistenceRequired:1b,CustomName:'{"text":"회사 대리인 사일러스","color":"gold","italic":false}',CustomNameVisible:1b,VillagerData:{type:"minecraft:desert",profession:"minecraft:cartographer",level:2},Offers:{Recipes:[]},Rotation:[180f,0f]}
summon minecraft:interaction 77.5 64 -18.5 {Tags:["rc_world","rc_hit","rc_hit_silas"],width:1.05f,height:2.1f,response:1b}
fill -48 64 9 -31 68 15 minecraft:air
fill -48 63 9 -31 63 15 minecraft:coarse_dirt
fill 110 64 9 127 68 15 minecraft:air
fill 110 63 9 127 63 15 minecraft:coarse_dirt
fill -17 64 74 4 67 94 minecraft:air
fill -17 63 74 4 63 94 minecraft:coarse_dirt
fill 1 63 44 3 63 74 minecraft:coarse_dirt
fill -17 64 91 -9 65 91 minecraft:spruce_planks
fill -17 64 85 -17 65 91 minecraft:spruce_planks
fill -5 64 77 -3 65 78 minecraft:barrel
fill -3 64 85 -2 65 86 minecraft:barrel
fill -12 64 81 -11 64 82 minecraft:hay_block
fill 1 64 69 3 64 69 minecraft:hay_block
setblock -7 64 88 minecraft:campfire
summon minecraft:text_display 1 67 73 {Tags:["rc_world"],text:'{"text":"현상수배 · 무법자 야영지","color":"red"}',billboard:"center",line_width:200}
schedule function redcreek:world/finish 2t replace
