scoreboard players set @s rc_start 0
execute if entity @s[tag=rc_active] run function redcreek:player/reenter
execute unless entity @s[tag=rc_active] if dimension minecraft:overworld run function redcreek:player/enroll
execute unless entity @s[tag=rc_active] unless dimension minecraft:overworld run tellraw @s {"text":"첫 출발은 오버월드에서 해주세요.","color":"red"}
