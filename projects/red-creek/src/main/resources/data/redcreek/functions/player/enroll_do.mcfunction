execute in minecraft:overworld run kill @e[type=minecraft:marker,tag=rc_return]
summon minecraft:marker ~ ~ ~ {Tags:["rc_return"]}
execute store success score #return_owned rc_sys run forceload add ~ ~
tag @s add rc_active
tag @s add rc_pending
execute if score #built rc_sys matches 1 run function redcreek:player/enter
execute unless score #built rc_sys matches 1 unless score #building rc_sys matches 1 run function redcreek:world/request
execute unless score #built rc_sys matches 1 run tellraw @s {"text":"레드 크릭을 준비 중입니다. 잠시 기다려 주세요.","color":"gray"}
