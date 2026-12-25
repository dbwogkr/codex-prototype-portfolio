"""GPT 그림 한 장을 칸대로 잘라 투명 PNG 로 저장하고 크기와 먹선 두께를 알려 줍니다.
사용: python cut.py <그림> <칸 수> <줄 수> <이름,이름,...> (지금 폴더에 저장)"""
import sys; from PIL import Image; import numpy as np; from scipy import ndimage as nd
im=Image.open(sys.argv[1]).convert('RGBA'); a=np.asarray(im).copy(); cols,rows=int(sys.argv[2]),int(sys.argv[3]); names=sys.argv[4].split(',')
al=a[...,3].astype(int); al[al<24]=0; lab,n=nd.label(nd.binary_dilation(al>60,iterations=3)); size=nd.sum(al>60,lab,range(1,n+1))
junk=int((size<120).sum())
for i,s in enumerate(size,1):
    if s<120: al[lab==i]=0
al=np.clip(al*255/254,0,255); al[nd.binary_dilation(al>0,iterations=1)==False]=0; a[...,3]=al
W,H=im.width/cols,im.height/rows
for k,nm in enumerate(names):
    c,r=k%cols,k//cols; box=(int(c*W),int(r*H),int((c+1)*W),int((r+1)*H)); cell=Image.fromarray(a).crop(box); b=cell.getchannel('A').getbbox(); g=cell.crop(b); g.save(f'{nm}.png')
    # 바깥 먹선 두께: 가장자리에서 안쪽으로 어두운 화소가 이어지는 길이의 중앙값
    q=np.asarray(g).astype(int); dark=(q[...,:3].max(-1)<95)&(q[...,3]>120); runs=[]
    for y in range(0,g.height,3):
        x=np.argmax(q[y,:,3]>120); 
        if q[y,x,3]>120:
            n2=0
            while x+n2<g.width and dark[y,x+n2]: n2+=1
            runs.append(n2)
    print(nm, g.size, f'칸 대비 {max(g.width/W,g.height/H):.0%}', '먹선', np.median([r for r in runs if r>0]), '채도', round(float(np.mean((q[...,:3].max(-1)-q[...,:3].min(-1))[q[...,3]>200])),0))
print('찌꺼기 점', junk)
