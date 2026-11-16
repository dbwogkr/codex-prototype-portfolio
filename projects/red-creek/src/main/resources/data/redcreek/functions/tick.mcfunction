execute as @a[tag=!rc_known] run function redcreek:player/init
scoreboard players enable @a rc_start
scoreboard players enable @a rc_talk
scoreboard players enable @a rc_choice
scoreboard players enable @a rc_journal
scoreboard players enable @a rc_home
scoreboard players enable @a rc_exit
execute as @a[scores={rc_start=1..}] at @s run function redcreek:player/start
execute as @a[scores={rc_exit=1..}] at @s run function redcreek:player/exit
execute as @a[scores={rc_home=1..}] at @s run function redcreek:player/home
execute as @a[scores={rc_journal=1..}] run function redcreek:ui/journal
execute as @a[scores={rc_talk=1..}] at @s run function redcreek:dialog/nearest
execute as @a[scores={rc_choice=1..}] at @s run function redcreek:quest/choose
scoreboard players remove @a[scores={rc_ttl=1..}] rc_ttl 1
execute as @a[scores={rc_ttl=0}] run scoreboard players set @s rc_ctx 0
execute in redcreek:frontier as @e[type=minecraft:interaction,tag=rc_hit] if data entity @s interaction run function redcreek:dialog/click
execute as @a[tag=rc_active,scores={rc_side=1}] at @s if dimension redcreek:frontier positioned 106 64 -26 if entity @s[distance=..4] run function redcreek:side/find
scoreboard players add #clock rc_sys 1
execute if score #clock rc_sys matches 40.. run function redcreek:ui/pulse
