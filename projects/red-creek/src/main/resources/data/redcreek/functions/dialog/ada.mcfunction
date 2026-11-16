scoreboard players set @s rc_ok 1
scoreboard players set @s rc_ctx 3
scoreboard players set @s rc_ttl 600
scoreboard players enable @s rc_choice
tellraw @s {"text":"에이다 | 진료소","color":"gold"}
execute if score @s rc_stage matches 0..5 run tellraw @s {"text":"환자에게 필요한 건 어느 편이 이겼다는 소식이 아니라 약이에요.","color":"white"}
execute if score @s rc_stage matches 6 run tellraw @s {"text":"  [ 회사에서 구한 의약품을 전달한다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 61"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 10 run tellraw @s {"text":"약은 잘 받았어요. 야영지 아이도 무사했으면 좋겠네요.","color":"white"}
execute if score @s rc_stage matches 11 run tellraw @s {"text":"남은 약으로 버티고 있어요. 누구를 구할지 고르는 일은 늘 잔인하죠.","color":"gray"}
execute if score @s rc_stage matches 12 run tellraw @s {"text":"양쪽 모두 치료할 수 있겠어요. 이번에는 아무도 버리지 않았군요.","color":"green"}
