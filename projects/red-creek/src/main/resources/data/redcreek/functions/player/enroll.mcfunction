# This prototype intentionally supports ONE enrolled player per world.
execute if entity @a[tag=rc_active] run tellraw @s {"text":"이 알파 버전은 싱글플레이 전용입니다.","color":"red"}
execute unless entity @a[tag=rc_active] run function redcreek:player/enroll_do
