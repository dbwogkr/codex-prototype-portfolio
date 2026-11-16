# Release only the return-chunk lease acquired by this mod, after a successful teleport.
scoreboard players set @s rc_ok 0
execute in minecraft:overworld store success score @s rc_ok run tp @s @e[type=minecraft:marker,tag=rc_return,limit=1]
execute if score @s rc_ok matches 1 if score #return_owned rc_sys matches 1 in minecraft:overworld at @e[type=minecraft:marker,tag=rc_return,limit=1] run forceload remove ~ ~
execute if score @s rc_ok matches 1 in minecraft:overworld run kill @e[type=minecraft:marker,tag=rc_return]
execute if score @s rc_ok matches 1 run tag @s remove rc_active
execute if score @s rc_ok matches 1 run tag @s remove rc_pending
execute if score @s rc_ok matches 1 run tellraw @s {"text":"오버월드로 돌아왔다. 이야기 진행은 저장된다. 다시 시작: /trigger rc_start","color":"gray"}
execute unless score @s rc_ok matches 1 run tellraw @s {"text":"복귀 지점을 찾지 못했습니다. 진행을 저장한 뒤 안내서의 문제 해결을 확인하세요.","color":"red"}
