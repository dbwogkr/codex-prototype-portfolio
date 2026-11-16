scoreboard players set @s rc_ok 1
scoreboard players set @s rc_stage 10
scoreboard players add @s rc_law 2
scoreboard players remove @s rc_folk 2
scoreboard players add @s rc_money 18
title @s times 20 80 30
title @s subtitle {"text":"첫 번째 이야기 완료","color":"gray"}
title @s title {"text":"법의 편","color":"gold"}
tellraw @s {"text":"마을은 당신을 믿는다. 야영지의 모닥불 곁에는 빈자리가 생겼다.","color":"white"}
tellraw @s {"text":"보상 $18 · 인물들을 다시 만나 후일담을 확인하세요.","color":"green"}
data merge entity @e[type=minecraft:text_display,tag=rc_notice,limit=1] {text:'{"text":"의약품 도착 · 보안관의 질서가 유지되었다.","color":"gold","italic":false}'}
