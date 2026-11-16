scoreboard players set @s rc_journal 0
tellraw @s {"text":"━━ 마지막 철길 · 여행 일지 ━━","color":"gold"}
execute if score @s rc_stage matches 0 run tellraw @s {"text":"보안관 헤일을 만나기 · 사무소 (-20, 0)","color":"white"}
execute if score @s rc_stage matches 1 run tellraw @s {"text":"동남쪽 노동자 야영지 조사 · (94, 80)","color":"white"}
execute if score @s rc_stage matches 2 run tellraw @s {"text":"토마스와 대화해 의약품의 행방 결정","color":"white"}
execute if score @s rc_stage matches 3 run tellraw @s {"text":"의약품을 보안관에게 전달 · (-20, 0)","color":"white"}
execute if score @s rc_stage matches 4 run tellraw @s {"text":"보안관에게 선택을 보고 · (-20, 0)","color":"white"}
execute if score @s rc_stage matches 5 run tellraw @s {"text":"회사 대리인과 추가 의약품 협상 · (77, -18)","color":"white"}
execute if score @s rc_stage matches 6 run tellraw @s {"text":"의사 에이다에게 의약품 전달 · (22, 18)","color":"white"}
execute if score @s rc_stage matches 10 run tellraw @s {"text":"결말: 법의 편 · 인물들의 후일담 확인","color":"white"}
execute if score @s rc_stage matches 11 run tellraw @s {"text":"결말: 황야의 이웃 · 인물들의 후일담 확인","color":"white"}
execute if score @s rc_stage matches 12 run tellraw @s {"text":"결말: 대가 있는 타협 · 인물들의 후일담 확인","color":"white"}
tellraw @s [{"text":"법 집행부 평판: ","color":"gray"},{"score":{"name":"@s","objective":"rc_law"}},{"text":"  주민 평판: ","color":"gray"},{"score":{"name":"@s","objective":"rc_folk"}},{"text":"  소지금: $","color":"green"},{"score":{"name":"@s","objective":"rc_money"}}]
execute if score @s rc_side matches 1 run tellraw @s {"text":"부가 임무: 폐광 입구의 장부 찾기 · (106, -26)","color":"aqua"}
execute if score @s rc_side matches 2 run tellraw @s {"text":"부가 임무: 술집의 로즈에게 장부 전달 · (-20, 22)","color":"aqua"}
tellraw @s {"text":"NPC 가까이서 우클릭하거나 아래 대화 버튼을 누르세요. 선택지는 30초 동안 유효합니다.","color":"gray"}
tellraw @s {"text":"  [ 가까운 인물과 대화 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_talk set 1"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
tellraw @s {"text":"  [ 마을 입구로 돌아가기 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_home set 1"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
tellraw @s {"text":"  [ 오버월드로 돌아가기 ]","color":"gray","clickEvent":{"action":"run_command","value":"/trigger rc_exit set 1"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}

tellraw @s {"text":"총격전: /redcreek status · 헤일 앞에서 /redcreek board","color":"yellow"}

tellraw @s {"text":"서부 여행 지도: /redcreek map · 마구간에서 말을 타고 먼 지역으로 여행하세요.","color":"green"}
