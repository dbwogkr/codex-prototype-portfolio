"""Rebuild original story data and add the combat integration. Python 3.10+, stdlib only."""
from pathlib import Path
import json
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / 'legacy'))
import build

def dump(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

def main():
    # The legacy generator removes only its own generated src/. Refuse redirected targets.
    if build.SRC.resolve() != ROOT / 'legacy' / 'src' or build.SRC.is_symlink():
        raise RuntimeError('Unexpected legacy output path')
    build.initialize(); build.systems(); build.dialogue(); build.quests(); build.world(); build.package()
    resources = ROOT / 'src/main/resources'
    shutil.copytree(build.SRC, resources, dirs_exist_ok=True)
    shutil.copy2(ROOT / 'legacy/LICENSE', ROOT / 'LICENSE')
    meta = json.loads((resources / 'fabric.mod.json').read_text(encoding='utf-8'))
    meta.update(version='0.3.0-alpha', description='Western frontier: distant mining towns, river crossings, farmlands, canyons and combat.',
        entrypoints={'main': ['kr.redcreek.RedCreek'], 'client': ['kr.redcreek.RedCreekClient']})
    meta['depends'] = {'fabricloader': '>=0.15.11', 'minecraft': '1.20.1', 'java': '>=17', 'fabric-api': '>=0.92.2+1.20.1'}
    dump(resources / 'fabric.mod.json', meta)
    dump(resources / 'data/redcreek/dimension/frontier.json', {'type':'redcreek:frontier','generator':{
        'type':'redcreek:western','biome_source':{'type':'minecraft:fixed','biome':'redcreek:frontier'}}})
    dump(resources / 'pack.mcmeta', {'pack': {'pack_format': 15, 'description': '레드 크릭 0.3 · 서부 여행 지도'}})
    functions = resources / 'data/redcreek/functions'
    # The attached 0.1 generator used "add -2", which Brigadier rejects.
    # Keep the attachment untouched and normalize the final generated commands.
    for path in functions.rglob('*.mcfunction'):
        text = path.read_text(encoding='utf-8')
        text = re.sub(r'scoreboard players add (\S+) (\S+) -(\d+)', r'scoreboard players remove \1 \2 \3', text)
        path.write_text(text, encoding='utf-8')
    def append(name, lines):
        path = functions / (name + '.mcfunction')
        with path.open('a', encoding='utf-8') as file:
            file.write('\n' + '\n'.join(lines) + '\n')
    button = 'tellraw @s ' + json.dumps({'text':'  [ 현상수배 게시판 · 총기와 탄약 ]', 'color':'yellow',
        'clickEvent': {'action':'run_command', 'value':'/redcreek board'}}, ensure_ascii=False)
    append('dialog/hale', [button])
    append('ui/journal', ['tellraw @s {"text":"총격전: /redcreek status · 헤일 앞에서 /redcreek board","color":"yellow"}'])
    append('ui/journal', ['tellraw @s {"text":"서부 여행 지도: /redcreek map · 마구간에서 말을 타고 먼 지역으로 여행하세요.","color":"green"}'])
    # Remove the old perimeter walls so the small story town opens into the frontier.
    phase0 = functions / 'world/phase0.mcfunction'
    text = phase0.read_text(encoding='utf-8')
    begin = text.index('fill -47 64 -47')
    end = text.index('fill -5 63 -30')
    phase0.write_text(text[:begin]+text[end:], encoding='utf-8')
    # Suppress the legacy objective actionbar while the gun HUD is displayed.
    hud = functions / 'ui/pulse.mcfunction'
    text = hud.read_text(encoding='utf-8').replace('if dimension redcreek:frontier run function redcreek:ui/hud',
        'if dimension redcreek:frontier unless entity @s[nbt={SelectedItem:{id:"redcreek:revolver"}}] run function redcreek:ui/hud')
    hud.write_text(text, encoding='utf-8')
    # Integrate a small cover-based encounter in the already constructed southern desert.
    camp = [
        'fill -48 64 9 -31 68 15 minecraft:air',
        'fill -48 63 9 -31 63 15 minecraft:coarse_dirt',
        'fill 110 64 9 127 68 15 minecraft:air',
        'fill 110 63 9 127 63 15 minecraft:coarse_dirt',
        'fill -17 64 74 4 67 94 minecraft:air',
        'fill -17 63 74 4 63 94 minecraft:coarse_dirt',
        'fill 1 63 44 3 63 74 minecraft:coarse_dirt',
        'fill -17 64 91 -9 65 91 minecraft:spruce_planks',
        'fill -17 64 85 -17 65 91 minecraft:spruce_planks',
        'fill -5 64 77 -3 65 78 minecraft:barrel',
        'fill -3 64 85 -2 65 86 minecraft:barrel',
        'fill -12 64 81 -11 64 82 minecraft:hay_block',
        'fill 1 64 69 3 64 69 minecraft:hay_block',
        'setblock -7 64 88 minecraft:campfire',
        'summon minecraft:text_display 1 67 73 {Tags:["rc_world"],text:\'{"text":"현상수배 · 무법자 야영지","color":"red"}\',billboard:"center",line_width:200}',
    ]
    path = functions / 'world/phase4.mcfunction'
    text = path.read_text(encoding='utf-8')
    text = text.replace('schedule function redcreek:world/finish', '\n'.join(camp) + '\nschedule function redcreek:world/finish')
    path.write_text(text, encoding='utf-8')
    dump(resources / 'assets/redcreek/lang/ko_kr.json', {
        'item.redcreek.revolver':'레드 크릭 리볼버', 'item.redcreek.cartridge':'리볼버 탄약', 'entity.redcreek.gunman':'서부 총잡이',
        'death.attack.redcreek.bullet':'%1$s이(가) %2$s의 총에 맞았습니다',
        'death.attack.redcreek.bullet.player':'%1$s이(가) %2$s의 총에 맞았습니다'})
    dump(resources / 'assets/redcreek/lang/en_us.json', {
        'item.redcreek.revolver':'Red Creek Revolver', 'item.redcreek.cartridge':'Revolver Cartridge', 'entity.redcreek.gunman':'Frontier Gunman',
        'death.attack.redcreek.bullet':'%1$s was shot by %2$s', 'death.attack.redcreek.bullet.player':'%1$s was shot by %2$s'})
    dump(resources / 'data/redcreek/damage_type/bullet.json', {'message_id':'redcreek.bullet','scaling':'when_caused_by_living_non_player','exhaustion':.1})
    dump(resources / 'data/minecraft/tags/damage_type/is_projectile.json', {'replace':False,'values':['redcreek:bullet']})
    dump(resources / 'data/minecraft/tags/damage_type/bypasses_cooldown.json', {'replace':False,'values':['redcreek:bullet']})
    def cube(a, b, texture):
        return {'from': a, 'to': b, 'faces': {side:{'texture':'#'+texture} for side in ('north','south','east','west','up','down')}}
    # Original block model, using Minecraft's installed textures. No external art assets.
    model = {
        'textures': {'steel':'minecraft:block/iron_block', 'dark':'minecraft:block/polished_blackstone',
                     'wood':'minecraft:block/dark_oak_planks', 'particle':'minecraft:block/iron_block'},
        'elements': [cube([6,7,3],[10,11,8],'dark'), cube([6.5,8.5,8],[9.5,10.5,16],'steel'),
                     cube([6.7,3,3],[9.3,8,6],'wood'), cube([6,7.5,4],[10,10.5,7],'steel'),
                     cube([7,6,6],[9,7,9],'dark'), cube([7.5,10.5,14],[8.5,11.5,15],'dark')],
        'display': {
            'gui': {'rotation':[25,135,0], 'translation':[0,0,0], 'scale':[1,1,1]},
            'firstperson_righthand': {'rotation':[0,180,0], 'translation':[1,1,-2], 'scale':[.8,.8,.8]},
            'firstperson_lefthand': {'rotation':[0,180,0], 'translation':[1,1,-2], 'scale':[.8,.8,.8]},
            'thirdperson_righthand': {'rotation':[0,180,0], 'translation':[0,2,1], 'scale':[.8,.8,.8]},
            'thirdperson_lefthand': {'rotation':[0,180,0], 'translation':[0,2,1], 'scale':[.8,.8,.8]},
            'ground': {'translation':[0,3,0], 'scale':[.5,.5,.5]}
        }
    }
    dump(resources / 'assets/redcreek/models/item/revolver.json', model)
    dump(resources / 'assets/redcreek/models/item/cartridge.json', {'parent':'minecraft:item/generated','textures':{'layer0':'minecraft:item/gold_nugget'}})
    dump(resources / 'data/redcreek/loot_tables/entities/gunman.json', {'type':'minecraft:entity','pools':[]})
    arena = ROOT / 'src/gametest/resources/data/redcreek_tests/gametest/structures/arena.snbt'
    arena.parent.mkdir(parents=True, exist_ok=True)
    blocks = ','.join('{pos:[%d,0,%d],state:0}' % (x,z) for x in range(12) for z in range(12))
    arena.write_text('{size:[12,8,12],entities:[],palette:[{Name:"minecraft:stone"}],blocks:[' + blocks + ']}', encoding='utf-8')
    # Vanilla 1.20.1 TestServer discards the datapack dimension registry and uses
    # WorldPresets.FLAT with an empty registry. Test-only preset retains our exact dimension.
    test_preset = {'dimensions': {
        'minecraft:overworld': {'type':'minecraft:overworld','generator':{'type':'minecraft:flat','settings':{
            'biome':'minecraft:plains','lakes':False,'features':False,'structure_overrides':[],
            'layers':[{'block':'minecraft:bedrock','height':1},{'block':'minecraft:dirt','height':2},{'block':'minecraft:grass_block','height':1}]}}},
        'redcreek:frontier': json.loads((resources/'data/redcreek/dimension/frontier.json').read_text(encoding='utf-8'))}}
    dump(ROOT/'src/gametest/resources/data/minecraft/worldgen/world_preset/flat.json', test_preset)
    print('Generated story, combat camp, menus, language files and revolver model.')

if __name__ == '__main__': main()
