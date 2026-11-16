scoreboard players set @s rc_ok 1
scoreboard players set @s rc_stage 11
scoreboard players remove @s rc_law 2
scoreboard players add @s rc_folk 2
scoreboard players add @s rc_money 3
title @s times 20 80 30
title @s subtitle {"text":"첫 번째 이야기 완료","color":"gray"}
title @s title {"text":"황야의 이웃","color":"gold"}
tellraw @s {"text":"야영지의 아이는 살아났다. 마을에서는 아직도 약을 기다린다.","color":"white"}
tellraw @s {"text":"보상 $3 · 인물들을 다시 만나 후일담을 확인하세요.","color":"green"}
data merge entity @e[type=minecraft:text_display,tag=rc_notice,limit=1] {text:'{"text":"의약품 부족 · 주민들 사이에 불만이 번진다.","color":"gold","italic":false}'}
