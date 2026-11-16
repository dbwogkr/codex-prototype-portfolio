tag @s add rc_equipped
scoreboard players set @s rc_money 8
give @s minecraft:bread 16
give @s minecraft:crossbow{Unbreakable:1b,display:{Name:'{"text":"여행자의 석궁","color":"gold","italic":false}'}} 1
give @s minecraft:arrow 32
give @s minecraft:leather_boots{Unbreakable:1b,display:{Name:'{"text":"먼지 묻은 장화","color":"gold","italic":false}',color:7950390}} 1
tellraw @s {"text":"여비 $8 · 빵 · 석궁 · 화살을 받았다. 마구간의 말을 타고 이동할 수 있다.","color":"green"}
