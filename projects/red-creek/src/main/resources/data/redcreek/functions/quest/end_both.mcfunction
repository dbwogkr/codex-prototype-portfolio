scoreboard players set @s rc_ok 1
scoreboard players set @s rc_stage 12
scoreboard players add @s rc_law 1
scoreboard players add @s rc_folk 2
scoreboard players add @s rc_money 5
title @s times 20 80 30
title @s subtitle {"text":"첫 번째 이야기 완료","color":"gray"}
title @s title {"text":"대가 있는 타협","color":"gold"}
tellraw @s {"text":"두 곳에 약이 도착했다. 회사 장부에는 또 하나의 이익이 기록되었다.","color":"white"}
tellraw @s {"text":"보상 $5 · 인물들을 다시 만나 후일담을 확인하세요.","color":"green"}
data merge entity @e[type=minecraft:text_display,tag=rc_notice,limit=1] {text:'{"text":"진료소 정상 운영 · 두 곳의 환자들이 치료받았다.","color":"gold","italic":false}'}
