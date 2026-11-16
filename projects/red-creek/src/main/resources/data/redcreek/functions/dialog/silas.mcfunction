scoreboard players set @s rc_ok 1
scoreboard players set @s rc_ctx 5
scoreboard players set @s rc_ttl 600
scoreboard players enable @s rc_choice
tellraw @s {"text":"사일러스 | 철도 회사 창고","color":"gold"}
execute unless score @s rc_stage matches 5 run tellraw @s {"text":"철도가 오면 여기도 도시가 됩니다. 물론 땅 주인이 누구냐가 중요하죠.","color":"white"}
execute if score @s rc_stage matches 5 run tellraw @s {"text":"예비 약품은 있습니다. 특별 가격으로 12달러에 드리지요.","color":"white"}
execute if score @s rc_stage matches 5 run tellraw @s {"text":"  [ $12를 지불하고 추가 의약품을 산다 ]","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger rc_choice set 51"},"hoverEvent":{"action":"show_text","contents":"클릭해서 선택"}}
execute if score @s rc_stage matches 5 run tellraw @s {"text":"돈이 모자라면 술집의 로즈를 찾아보세요. 잃어버린 장부에 현상금을 걸었더군요.","color":"gray"}
execute if score @s rc_stage matches 12 run tellraw @s {"text":"훌륭한 거래였습니다. 당신 같은 고객이라면 언제나 환영이지요.","color":"yellow"}
