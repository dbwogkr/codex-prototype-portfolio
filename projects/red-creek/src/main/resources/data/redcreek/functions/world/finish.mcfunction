scoreboard players set #built rc_sys 1
scoreboard players set #building rc_sys 0
execute as @a[tag=rc_pending] run function redcreek:player/enter
execute in redcreek:frontier run forceload remove -48 -48 127 127
