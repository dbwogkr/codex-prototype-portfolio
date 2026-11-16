scoreboard players set @s rc_home 0
execute if entity @s[tag=rc_active] if score #built rc_sys matches 1 in redcreek:frontier run tp @s 0.5 64 20.5 180 0
