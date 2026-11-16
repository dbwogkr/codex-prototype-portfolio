# Persistent scores are created, never reset on reload.
scoreboard objectives add rc_start trigger
scoreboard objectives add rc_talk trigger
scoreboard objectives add rc_choice trigger
scoreboard objectives add rc_journal trigger
scoreboard objectives add rc_home trigger
scoreboard objectives add rc_exit trigger
scoreboard objectives add rc_stage dummy
scoreboard objectives add rc_law dummy
scoreboard objectives add rc_folk dummy
scoreboard objectives add rc_money dummy
scoreboard objectives add rc_ctx dummy
scoreboard objectives add rc_ttl dummy
scoreboard objectives add rc_ok dummy
scoreboard objectives add rc_side dummy
scoreboard objectives add rc_sys dummy
execute unless score #built rc_sys matches 0..1 run scoreboard players set #built rc_sys 0
execute unless score #building rc_sys matches 0..1 run scoreboard players set #building rc_sys 0
scoreboard players set #clock rc_sys 0
execute if score #building rc_sys matches 1 unless score #built rc_sys matches 1 run function redcreek:world/request
