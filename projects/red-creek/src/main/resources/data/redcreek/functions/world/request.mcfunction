scoreboard players set #building rc_sys 1
scoreboard players set #phase rc_sys 0
execute in redcreek:frontier run forceload add -48 -48 127 127
schedule function redcreek:world/wait 40t replace
