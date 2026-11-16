scoreboard players set @s rc_ok 1
scoreboard players set @s rc_ctx 1
scoreboard players set @s rc_ttl 600
scoreboard players enable @s rc_choice
tellraw @s {"text":"헤일 | 보안관 사무소","color":"gold"}
execute if score @s rc_stage matches 0 run tellraw @s {"text":"열차가 오기도 전에 약품 수레가 털렸어. 동남쪽 야영지에서 흔적을 찾아줘.","color":"white"}
execute if score @s rc_stage matches 0 run tellraw @s {"text":"네 형제? 그 이름을 들어본 것 같군. 이 일을 끝내면 장부를 확인해 주지.","color":"gray"}
execute if score @s rc_stage matches 0 run tellraw @s {"text":"  [ 의약품 수레를 찾겠습니다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 11"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 1..2 run tellraw @s {"text":"야영지는 철길 너머 동남쪽이야. 총부터 들이밀지는 말고.","color":"white"}
execute if score @s rc_stage matches 3 run tellraw @s {"text":"가져왔나? 의사는 환자들 곁에서 기다리고 있어.","color":"white"}
execute if score @s rc_stage matches 3 run tellraw @s {"text":"  [ 회수한 의약품을 넘긴다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 31"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 4 run tellraw @s {"text":"수레 없이 돌아왔군. 무슨 일이 있었지?","color":"white"}
execute if score @s rc_stage matches 4 run tellraw @s {"text":"  [ 노동자 가족에게 약을 남겼다고 말한다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 41"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 5..6 run tellraw @s {"text":"회사 약품을 구한다고? 그들이 공짜로 내줄 리 없는데.","color":"white"}
execute if score @s rc_stage matches 10 run tellraw @s {"text":"약 덕분에 마을 환자들이 고비를 넘겼어. 널 믿어도 되겠군.","color":"green"}
execute if score @s rc_stage matches 11 run tellraw @s {"text":"사정은 알아. 하지만 이 마을의 환자들도 네 선택의 대가를 치렀어.","color":"red"}
execute if score @s rc_stage matches 12 run tellraw @s {"text":"양쪽을 살렸군. 다만 회사에 빚을 지면 이곳에 오래 묶이게 돼.","color":"green"}
execute if score @s rc_stage matches 10..12 run tellraw @s {"text":"네 형제의 이름은 북행 열차 명단에 있더군. 여기서부터는 다음 이야기야.","color":"gray"}

tellraw @s {"text": "  [ 현상수배 게시판 · 총기와 탄약 ]", "color": "yellow", "clickEvent": {"action": "run_command", "value": "/redcreek board"}}
