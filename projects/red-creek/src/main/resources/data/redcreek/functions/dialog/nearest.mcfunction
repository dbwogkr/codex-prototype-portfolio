scoreboard players set @s rc_talk 0
scoreboard players set @s rc_ok 0
execute if entity @s[tag=rc_active] if dimension redcreek:frontier if entity @e[tag=rc_hale,type=minecraft:villager,distance=..5,limit=1] run function redcreek:dialog/hale
execute if entity @s[tag=rc_active] if dimension redcreek:frontier if entity @e[tag=rc_rose,type=minecraft:villager,distance=..5,limit=1] run function redcreek:dialog/rose
execute if entity @s[tag=rc_active] if dimension redcreek:frontier if entity @e[tag=rc_ada,type=minecraft:villager,distance=..5,limit=1] run function redcreek:dialog/ada
execute if entity @s[tag=rc_active] if dimension redcreek:frontier if entity @e[tag=rc_tomas,type=minecraft:villager,distance=..5,limit=1] run function redcreek:dialog/tomas
execute if entity @s[tag=rc_active] if dimension redcreek:frontier if entity @e[tag=rc_silas,type=minecraft:villager,distance=..5,limit=1] run function redcreek:dialog/silas
execute if score @s rc_ok matches 0 run tellraw @s {"text":"대화할 인물의 5블록 안으로 다가가세요.","color":"gray"}
