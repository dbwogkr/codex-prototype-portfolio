scoreboard players set @s rc_ok 1
execute if score @s rc_money matches ..11 run tellraw @s {"text":"$12가 필요합니다. 로즈의 장부를 찾아주면 $10를 벌 수 있습니다.","color":"red"}
execute if score @s rc_money matches 12.. run function redcreek:quest/buy_do
