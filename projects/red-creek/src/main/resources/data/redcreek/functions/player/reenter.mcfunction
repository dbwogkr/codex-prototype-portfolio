execute if score #built rc_sys matches 1 in redcreek:frontier run tp @s 0.5 64 20.5 180 0
execute unless score #built rc_sys matches 1 run tag @s add rc_pending
tellraw @s {"text":"진행 상황은 그대로 유지됩니다. /trigger rc_journal 로 목표를 확인하세요.","color":"gray"}
