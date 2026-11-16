scoreboard players set #clock rc_sys 0
execute as @a[tag=rc_active] at @s if dimension redcreek:frontier unless entity @s[nbt={SelectedItem:{id:"redcreek:revolver"}}] run function redcreek:ui/hud
