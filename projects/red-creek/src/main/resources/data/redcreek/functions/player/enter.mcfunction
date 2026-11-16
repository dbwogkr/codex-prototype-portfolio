execute in redcreek:frontier run tp @s 0.5 64 20.5 180 0
tag @s remove rc_pending
execute unless entity @s[tag=rc_equipped] run function redcreek:player/equip
title @s times 20 70 30
title @s subtitle {"text":"먼지 속에 남겨진 편지","color":"gray"}
title @s title {"text":"RED CREEK","color":"gold"}
tellraw @s {"text":"레드 크릭에 도착했다. 보안관 사무소에서 헤일을 만나자.","color":"gold"}
tellraw @s {"text":"NPC 앞에서 우클릭 → T를 열어 선택지 클릭. /trigger rc_talk 도 사용 가능.","color":"gray"}
tellraw @s {"text":"  [ 현재 목표 / 인물 / 조작 보기 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_journal set 1"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
