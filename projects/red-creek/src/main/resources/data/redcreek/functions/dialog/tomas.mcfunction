scoreboard players set @s rc_ok 1
scoreboard players set @s rc_ctx 4
scoreboard players set @s rc_ttl 600
scoreboard players enable @s rc_choice
tellraw @s {"text":"토마스 | 노동자 야영지","color":"gold"}
execute if score @s rc_stage matches 0 run tellraw @s {"text":"마을에서 왔나? 우릴 또 쫓아낼 셈이면 돌아가.","color":"white"}
execute if score @s rc_stage matches 1 run tellraw @s {"text":"약을 가져간 건 우리야. 광산에서 다친 사람들을 회사가 버렸어.","color":"white"}
execute if score @s rc_stage matches 1 run tellraw @s {"text":"  [ 무슨 일이 있었는지 듣는다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 21"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 2 run tellraw @s {"text":"아이의 열이 내리질 않아. 하지만 마을에도 환자가 있다는 건 알아.","color":"white"}
execute if score @s rc_stage matches 2 run tellraw @s {"text":"  [ 약을 회수한다 — 마을을 우선한다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 22"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 2 run tellraw @s {"text":"  [ 약을 남긴다 — 노동자들을 돕는다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 23"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 2 run tellraw @s {"text":"  [ 회사에서 추가 의약품을 구해 본다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 24"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 3 run tellraw @s {"text":"가져가. 대신 누구의 약을 빼앗았는지는 잊지 마.","color":"red"}
execute if score @s rc_stage matches 4 run tellraw @s {"text":"고맙네. 보안관에게 설명하기가 쉽지는 않겠지.","color":"green"}
execute if score @s rc_stage matches 5..6 run tellraw @s {"text":"회사 창고는 북쪽이야. 사일러스는 돈 되는 말만 듣지.","color":"white"}
execute if score @s rc_stage matches 10 run tellraw @s {"text":"아이를 다른 마을로 보냈어. 네가 도울 사람은 여기엔 없네.","color":"red"}
execute if score @s rc_stage matches 11..12 run tellraw @s {"text":"열이 내렸어. 오늘 밤엔 우리 모닥불 곁에 앉아도 좋아.","color":"green"}
