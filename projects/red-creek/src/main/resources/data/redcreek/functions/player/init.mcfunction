tag @s add rc_known
scoreboard players set @s rc_start 0
scoreboard players set @s rc_talk 0
scoreboard players set @s rc_choice 0
scoreboard players set @s rc_journal 0
scoreboard players set @s rc_home 0
scoreboard players set @s rc_exit 0
scoreboard players set @s rc_stage 0
scoreboard players set @s rc_law 0
scoreboard players set @s rc_folk 0
scoreboard players set @s rc_money 0
scoreboard players set @s rc_ctx 0
scoreboard players set @s rc_ttl 0
scoreboard players set @s rc_ok 0
scoreboard players set @s rc_side 0
tellraw @s {"text":"《마지막 철길》 서부 이야기 알파 · Java 1.20.1","color":"gold"}
tellraw @s {"text":"새 싱글플레이 월드에서 체험하세요. T를 눌러 아래 시작 버튼을 클릭하세요.","color":"gray"}
tellraw @s {"text":"  [ 레드 크릭으로 출발 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_start set 1"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
