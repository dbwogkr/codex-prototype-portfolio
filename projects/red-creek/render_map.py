"""Draw the tested terrain sampler and actual structure boxes; requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import csv

ROOT=Path(__file__).resolve().parent
def main():
    terrain=Image.open(ROOT/'build/western-terrain.ppm').convert('RGB').resize((1200,975),Image.Resampling.NEAREST)
    canvas=Image.new('RGB',(1320,1190),'#e8ddbe');canvas.paste(terrain,(60,110));d=ImageDraw.Draw(canvas)
    font=Path('C:/Windows/Fonts/malgun.ttf')
    def f(n): return ImageFont.truetype(str(font),n) if font.exists() else ImageFont.load_default()
    d.text((60,25),'RED CREEK  /  WESTERN FRONTIER',font=f(30),fill='#342b20')
    d.text((62,69),'0.3 ALPHA   ·   실제 지형 생성식 기반 지도   ·   북쪽 ↑',font=f(17),fill='#65563d')
    def xy(x,z):return (60+(x+1500)*.375,110+(z+2200)*.375)
    for b in csv.DictReader((ROOT/'build/western-buildings.csv').open(encoding='utf-8')):
        if b['block'].endswith('air'):continue
        if int(b['y1'])<70 and not b['block'].endswith(('farmland','wheat')):continue
        a=xy(int(b['x1']),int(b['z1']));c=xy(int(b['x2'])+1,int(b['z2'])+1)
        d.rectangle((*a,*c),fill='#a28c43' if b['block'].endswith(('farmland','wheat')) else '#70482f')
    # Draw original story buildings from their real roof commands too.
    for p in (ROOT/'src/main/resources/data/redcreek/functions/world').glob('phase*.mcfunction'):
        for line in p.read_text(encoding='utf-8').splitlines():
            s=line.split()
            if len(s)>7 and s[0]=='fill' and ('slab' in s[7] or 'planks' in s[7]) and int(s[2])>=68:
                a=xy(int(s[1]),int(s[3]));b=xy(int(s[4])+1,int(s[6])+1);d.rectangle((*a,*b),fill='#754c33')
    for title,x,z,offset in [('ASH HOLLOW',-1000,-1600,(-105,30)),('IRON CROSSING',850,-1650,(-95,35)),
                             ('WILLOW BEND',950,-100,(-80,32)),('RED HAU',-1100,-100,(-62,28)),('RED CREEK',0,0,(-60,30))]:
        px,pz=xy(x,z);d.ellipse((px-4,pz-4,px+4,pz+4),fill='#f9ebc7',outline='#39291b',width=2)
        tx,tz=px+offset[0],pz+offset[1];w=d.textlength(title,font=f(19))+20
        d.rounded_rectangle((tx,tz,tx+w,tz+52),radius=3,fill='#3e3227')
        d.text((tx+10,tz+3),title,font=f(19),fill='#f8e6b8');d.text((tx+10,tz+29),f'X {x} / Z {z}',font=f(12),fill='#dbccb0')
    d.rectangle((60,110,1260,1085),outline='#6d5b3e',width=3)
    d.line((65,1121,252,1121),fill='#392f23',width=4);d.text((65,1131),'500 blocks',font=f(15),fill='#392f23')
    d.text((325,1110),'주요 지역 간 직선거리 약 955–2,570블록',font=f(18),fill='#392f23')
    d.text((325,1141),'갈색: 도로  ·  검정: 철도  ·  파랑: 강   |   건물·수목 일부 생략 / 게임 화면 아님',font=f(15),fill='#65563d')
    canvas.save(ROOT/'build/WESTERN_MAP.png')
    print(ROOT/'build/WESTERN_MAP.png')

if __name__=='__main__':main()
