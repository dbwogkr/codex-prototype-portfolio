scoreboard players set @s rc_ok 1
scoreboard players set @s rc_ctx 2
scoreboard players set @s rc_ttl 600
scoreboard players enable @s rc_choice
tellraw @s {"text":"로즈 | 황혼의 술집","color":"gold"}
tellraw @s {"text":"여기선 보안관보다 철도가 더 오래 살아남을 거야. 사람들은 그걸 두려워하지.","color":"white"}
execute if score @s rc_side matches 0 run tellraw @s {"text":"  [ 도울 일이 있나요? — 잃어버린 장부 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 71"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_side matches 1 run tellraw @s {"text":"동북쪽 폐광 입구의 나무 상자 근처야. 장부를 찾아오면 10달러를 줄게.","color":"aqua"}
execute if score @s rc_side matches 2 run tellraw @s {"text":"  [ 찾은 장부를 건네준다 — $10 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 72"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_side matches 3 run tellraw @s {"text":"장부는 잘 받았어. 네 형제도 이 술집에서 북행 열차를 기다렸었지.","color":"gray"}
